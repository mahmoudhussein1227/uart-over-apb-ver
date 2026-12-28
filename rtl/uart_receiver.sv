//------------------------------------------------------------------------------
// Author      : Yousef Gamal
// Module Name : uart_receiver
// Description :
//    - This module receives UART frames on RX_IN (or tx_line in loopback).
//    - It samples each bit 3 times (majority vote) and assembles WORD_W-bit
//      words, first received frame in the least significant bits.
//    - It also drives the RX FIFO push interface and RTS flow control.
//    - Timing: ce16 is a one-uart_clk-wide tick that occurs OVERSAMPLE times per
//      bit. One bit time = OVERSAMPLE ce16 ticks (oversample_count 0..OVERSAMPLE-1).
//------------------------------------------------------------------------------
module uart_receiver import APB_UART_pkg::*;
(
	input  wire logic                       uart_clk       , // UART clock
	input  wire logic                       rst_u_n        , // Active-low asynchronous reset
	input  wire logic                       ce16           , // OVERSAMPLE enables per bit
	input  wire logic                       RX_IN          , // Serial data input
	input  wire logic                       tx_line        , // TX line (for loopback mode)
	input  wire logic                       loopback       , // Loopback mode (RX_IN ignored, tx_line used)
	input  wire FRAME_LEN_t                 frame_len      , // Number of data bits (5, 6, 7, or 8)
	input  wire PARITY_t                    parity_sel     , // Parity selection (none, odd, even)
	input  wire STOP_t                      stop_sel       , // Number of stop bits (1 or 2)
	input  wire logic                       rx_enable_q    , // Receiver enable (from control register)
	input  wire logic                       flow_ctrl_en_q , // Applied flow-control enable
	input  wire logic                       rx_full        , // RX FIFO full (from RX FIFO)
	input  wire logic       [7:0]           rx_wlevel      , // RX FIFO write-side level (from RX FIFO)

	// RX FIFO Outputs
	output logic                            rx_push        , // Push data to RX FIFO (one uart_clk pulse)
	output logic            [RX_FIFO_W-1:0] rx_wdata       , // {frame_err, parity_err, word}

	// Status Outputs
	output logic                            overrun_t      , // Toggles when a completed word is dropped
	output logic                            timeout_t      , // Toggles when a partial word is dropped on idle timeout
	output logic                            rx_idle        , // FSM is in IDLE

	// Flow Control Outputs
	output logic                            RTS_n          , // Registered active-low request-to-send
	output logic                            rts_active       // RTS status level (1 = peer may send)
);

	//-----------------------------------------------------------------------------
	// localparameters
	//-----------------------------------------------------------------------------
	localparam int unsigned SMP_1_CNT    = OVERSAMPLE / 2 - 2                                ;  // count 6 -> first  vote sample
	localparam int unsigned SMP_2_CNT    = OVERSAMPLE / 2 - 1                                ;  // count 7 -> second vote sample (mid-bit)
	localparam int unsigned SMP_3_CNT    = OVERSAMPLE / 2                                    ;  // count 8 -> third  vote sample
	localparam int unsigned BIT_END      = OVERSAMPLE - 1                                    ;  // 15 -> last tick of a bit

	localparam int unsigned FRAME_CNT_W  = $clog2((WORD_W / MIN_DATA_BITS) + 1)              ;  // Width of the frame counter
	
    localparam int unsigned OFFSET_W     = $clog2(WORD_W)                                    ;  // Width of the frame position inside the word
	
    localparam int unsigned TIMEOUT_W    = (RX_IDLE_TIMEOUT > 1) ? $clog2(RX_IDLE_TIMEOUT + 1) : 1;  // Width of the timeout counter

	//-----------------------------------------------------------------------------
	// Elaboration checks
	//-----------------------------------------------------------------------------
	generate
		if ((OVERSAMPLE < 8) || (OVERSAMPLE % 2 != 0))
			begin : g_chk_oversample
				$error("[uart_receiver] OVERSAMPLE (%0d) must be even and >= 8", OVERSAMPLE);
			end
		if (RX_IDLE_TIMEOUT == 1)
			begin : g_chk_timeout
				$error("[uart_receiver] RX_IDLE_TIMEOUT (%0d) must be 0 or >= 2", RX_IDLE_TIMEOUT);
			end
		if ((RTS_LEVEL < 1) || (RTS_LEVEL > RX_FIFO_D))
			begin : g_chk_rts_level
				$error("[uart_receiver] RTS_LEVEL (%0d) must be in [1:%0d]", RTS_LEVEL, RX_FIFO_D);
			end
	endgenerate

	//-----------------------------------------------------------------------------
	// internal signals
	//-----------------------------------------------------------------------------
	RX_state                          current_state, next_state ;  // Current and next state of the receiver FSM
	logic                             state_en                  ;  // FSM advance enable

	logic    [$clog2(OVERSAMPLE):0]   oversample_count          ;  // ce16 ticks inside the current bit (0 .. OVERSAMPLE-1)
	logic                             bit_end                   ;  // Last ce16 tick of the current bit
	logic                             smp_done                  ;  // 1-clock pulse: voted_smp of the current bit is valid

	logic    [TIMEOUT_W-1:0]          time_out_count            ;  // Counts bit times spent waiting for the next start bit
	logic                             time_out_fire             ;  // Receiver timed out waiting for the next start bit
	logic                             start_seen                ;  // Falling edge of the start bit has been seen

	wire                              RX_IN_SYNC                ;  // Synchronized RX_IN signal
	wire                              serial_in                 ;  // Serial input to the receiver FSM (RX_IN or tx_line in loopback mode)

	logic    [3:0]                    bit_count                 ;  // Data bits captured so far in the current frame
	logic    [3:0]                    bit_count_max             ;  // Maximum number of bits to receive (data)

	logic    [FRAME_CNT_W-1:0]        frame_count               ;  // Frames completed so far in the current word
	logic    [FRAME_CNT_W-1:0]        frame_count_max           ;  // Frames per word

	logic    [7:0]                    rx_shift_reg              ;  // Received data bits of the current frame (LSB first)
	logic    [WORD_W-1:0]             rx_data_word              ;  // Assembled word from received frames

	logic                             parity_error, parity_bit  ;  // Word parity-error flag / expected parity bit
	logic                             frame_error               ;  // Word framing-error flag (a stop bit wasn't 1)
	logic                             last_frame                ;  // Current frame is the last frame of the word
	logic                             data_done                 ;  // Last data bit of a frame is complete

	logic                             smp_1, smp_2              ;  // Sampled values of serial_in at counts 6 & 7 of the bit
	logic                             voted_smp                 ;  // Majority-voted sample of the three sampled values

	wire                              start_cond                ;  // Frame start condition detected

	wire     [2*OFFSET_W-1:0]         bit_product               ;  // Full-width frame_count x bit_count_max
	wire     [OFFSET_W-1:0]           bit_offset                ;  // Position of this frame inside the word
	wire     [WORD_W-1:0]             frame_mask                ;  // Keeps only the frame's data bits

	//-----------------------------------------------------------------------------
	// Synchronize RX_IN to uart_clk domain (idle level of a UART line is 1)
	//-----------------------------------------------------------------------------
	FF_sync #(.DATA_W(1), .SYNC_DEPTH(2), .LVL_PULSE(1), .RST_VAL(1'b1)) rx_sync
	(
		.clk        (uart_clk   ),
		.rst_n      (rst_u_n    ),
		.ASYNC_DATA (RX_IN      ),
		.SYNC_DATA  (RX_IN_SYNC )
	);

	//-----------------------------------------------------------------------------
	// Assignments
	//-----------------------------------------------------------------------------
	assign serial_in  = loopback ? tx_line : RX_IN_SYNC;            // Select external RX or internal TX for loopback.
	assign start_cond = rx_enable_q && (serial_in == START_BIT);    // Detect start bit when receiver is enabled.
	assign rx_idle    = (current_state == RX_IDLE);                 // Indicates receiver FSM is idle.
	assign rx_wdata   = {frame_error, parity_error, rx_data_word};  // Pack error flags and received word for RX FIFO.

	assign bit_product = OFFSET_W'(frame_count) * OFFSET_W'(bit_count_max);
	assign bit_offset  = bit_product[OFFSET_W-1:0];                // Calculate starting bit position of the current frame.
	assign frame_mask = ~({WORD_W{1'b1}} << bit_count_max);        // Generate mask for the configured frame data width.

	assign bit_end    = ce16 && (oversample_count == BIT_END);      // Bit-time boundary
	
    assign last_frame = (frame_count == frame_count_max);
	
    assign data_done  = (current_state == RX_DATA) && bit_end && (bit_count == bit_count_max);

	//-----------------------------------------------------------------------------
	// Sampling Logic : 3 samples around the bit centre, majority vote
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					smp_1     <= 1'b0;
					smp_2     <= 1'b0;
					voted_smp <= 1'b0;
					smp_done  <= 1'b0;
				end
			else
				begin
					smp_done <= 1'b0;
					// no sampling while waiting for the next start bit (a stale vote would abort it)
					if (ce16 && ((current_state != RX_START) || start_seen))
						begin
							if (oversample_count == SMP_1_CNT)
								begin
									smp_1 <= serial_in;
								end
							else if (oversample_count == SMP_2_CNT)
								begin
									smp_2 <= serial_in;
								end
							else if (oversample_count == SMP_3_CNT)
								begin
									voted_smp <= (smp_1 && smp_2) || (smp_1 && serial_in) || (smp_2 && serial_in);
									smp_done  <= 1'b1;
								end
						end
				end
		end

	//-----------------------------------------------------------------------------
	// RTS Logic : registered, active low (RTS_n = 0 -> peer may send)
	//   - high during reset
	//   - low when flow control is off (or not implemented)
	//   - high when flow control is on but the receiver is disabled
	//   - otherwise high when rx_wlevel >= RTS_LEVEL, low when below
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					RTS_n      <= 1'b1;
					rts_active <= 1'b0;
				end
			else if (!flow_ctrl_en_q)
				begin
					RTS_n      <= 1'b0;
                    rts_active <= 1'b1;
				end
			else if (!rx_enable_q)
				begin
					RTS_n      <= 1'b1;
                    rts_active <= 1'b0;
				end
			else
				begin
					RTS_n      <= (rx_wlevel >= RTS_LEVEL);
                    rts_active <= (rx_wlevel < RTS_LEVEL);
				end
		end

	//-----------------------------------------------------------------------------
	// Frame-size decode (frames per word = floor(WORD_W / data bits))
	//-----------------------------------------------------------------------------
	always_comb
		begin
			case (frame_len)
				BITS_5   : begin frame_count_max = 6 ;  bit_count_max   = 5;    end
				BITS_6   : begin frame_count_max = 5 ;  bit_count_max   = 6;    end
				BITS_7   : begin frame_count_max = 4 ;  bit_count_max   = 7;    end
				BITS_8   : begin frame_count_max = 4 ;  bit_count_max   = 8;    end
				default  : begin frame_count_max = '0;  bit_count_max   = 4'd0; end
			endcase
		end

	//-----------------------------------------------------------------------------
	// OVERSAMPLE Counter : 0 .. OVERSAMPLE-1, advances only on ce16.
	//   - held at 0 in IDLE
	//   - free-runs while the FSM waits for the next start bit (timeout time base)
	//   - re-aligned to 0 when that start bit is found
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					oversample_count <= '0;
				end
			else if (current_state == RX_IDLE) // 1st frame go from idle to start (oversample_count = 0)
				begin
					oversample_count <= '0;
				end
			else if ((current_state == RX_START) && !start_seen && (serial_in == START_BIT)) // later frames go from stop to start (oversample_count = 0)
				begin
					oversample_count <= '0;
				end
			else if (ce16)
				begin
					if (oversample_count == BIT_END)
						begin
							oversample_count <= '0;
						end
					else
						begin
							oversample_count <= oversample_count + 1'b1;
						end
				end
		end

	//-----------------------------------------------------------------------------
	// Bit Counter : data bits captured in the current frame
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					bit_count <= '0;
				end
			else if (current_state == RX_IDLE || current_state == RX_START) // 1st frame go from idle to start (bit_count = 0 or  later frames go from stop to start (bit_count = 0)
				begin
					bit_count <= '0;
				end
			else if ((current_state == RX_DATA) && smp_done && (bit_count != bit_count_max))
				begin
					bit_count <= bit_count + 1'b1;
				end
		end

	//-----------------------------------------------------------------------------
	// Frame Counter : frames completed in the current word
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					frame_count <= '0;
				end
			else if (current_state == RX_IDLE)
				begin
					frame_count <= '0;
				end
			else if (data_done)
				begin
					frame_count <= frame_count + 1'b1;
				end
		end

	//-----------------------------------------------------------------------------
	// Start Seen
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					start_seen <= 1'b0;
				end
			else if (current_state == RX_IDLE) // first frame: edge already seen when leaving IDLE
				begin
					start_seen <= start_cond;  
				end
			else if (current_state == RX_START) // // later frames: edge found while waiting
				begin
					if (serial_in == START_BIT)
						start_seen <= 1'b1;    
				end
			else
				begin
					start_seen <= 1'b0;
				end
		end

	//-----------------------------------------------------------------------------
	// Idle Timeout : bit times spent waiting for the next start bit inside a word
	//   - RX_IDLE_TIMEOUT = 0  : disabled
	//   - RX_IDLE_TIMEOUT >= 2 : on expiry the partial word is dropped, the FSM
	//                            returns to IDLE and timeout_t toggles
	//-----------------------------------------------------------------------------
	generate
		if (RX_IDLE_TIMEOUT >= 2)
			begin : g_timeout
				assign time_out_fire = (time_out_count == TIMEOUT_W'(RX_IDLE_TIMEOUT));

				always_ff @(posedge uart_clk or negedge rst_u_n)
					begin
						if (!rst_u_n)
							begin
								time_out_count <= '0;
							end
						else if ((current_state != RX_START) || start_seen)
							begin
								time_out_count <= '0;
							end
						else if (bit_end)
							begin
								time_out_count <= time_out_count + 1'b1;
							end
					end
			end
		else
			begin : g_no_timeout
				assign time_out_fire  = 1'b0;
				assign time_out_count = '0;
			end
	endgenerate

	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					timeout_t <= 1'b0;
				end
			else if ((current_state == RX_START) && time_out_fire)
				begin
					timeout_t <= ~timeout_t;  // partial word dropped (same cycle the FSM returns to IDLE)
				end
		end

	//-----------------------------------------------------------------------------
	// state memory
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					current_state <= RX_IDLE;
				end
			else if (state_en)
				begin
					current_state <= next_state;
				end
		end

	//-----------------------------------------------------------------------------
	// Next State Logic (+ advance enable)
	//-----------------------------------------------------------------------------
	always_comb
		begin
			case (current_state)
				RX_IDLE   :
					begin
						state_en   = 1'b1;
						next_state = start_cond ? RX_START : RX_IDLE;
					end
				RX_START  :
					begin
						if (!start_seen)                                          // waiting for the next start bit
							begin
								state_en   = 1'b1;
								next_state = time_out_fire ? RX_IDLE : RX_START;  // timeout: partial word dropped
							end
						else                                                      // start bit in progress
							begin
								state_en   = (smp_done && voted_smp) || bit_end;  // return immediately to IDLE on a false start (voted_smp = 1)
								next_state = voted_smp ? RX_IDLE : RX_DATA;       // 1: false start, 0: valid start
							end
					end
				RX_DATA   :
					begin
						state_en   = data_done;
						next_state = parity_sel[PAR_EN_BIT] ? RX_PARITY : RX_STOP1;
					end
				RX_PARITY :
					begin
						state_en   = bit_end;
						next_state = RX_STOP1;
					end
				RX_STOP1  :
					begin
						if (stop_sel == TWO_STOP)
							begin
								state_en   = bit_end;
								next_state = RX_STOP2;
							end
						else
							begin
								state_en   = (smp_done && voted_smp) || bit_end;  // good last stop: leave at the vote
								next_state = last_frame ? RX_DONE : RX_START;
							end
					end
				RX_STOP2  :
					begin
						state_en   = (smp_done && voted_smp) || bit_end;  // good last stop: leave at the vote
						next_state = last_frame ? RX_DONE : RX_START;
					end
				RX_DONE   :
					begin
						state_en   = 1'b1;
						next_state = RX_IDLE;
					end
				default   :
					begin
						state_en   = 1'b1;
						next_state = RX_IDLE;
					end
			endcase
		end

	//-----------------------------------------------------------------------------
	// frame error detection (sticky over the whole word)
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					frame_error <= 1'b0;
				end
			else if (current_state == RX_IDLE)
				begin
					frame_error <= 1'b0;
				end
			else if ((current_state == RX_STOP1 || current_state == RX_STOP2) && smp_done)
				begin
					frame_error <= frame_error || (voted_smp != STOP_BIT);
				end
		end

	//-----------------------------------------------------------------------------
	// expected parity bit
	// parity error detection (sticky over the whole word)
	//-----------------------------------------------------------------------------
	always_comb
		begin
            // this way of frame mask is immune to variable indexing using a non-constant expression
			case (parity_sel)
				ODD_PARITY  : parity_bit = ~^(rx_shift_reg & frame_mask[7:0]);  // odd parity
				EVEN_PARITY : parity_bit =  ^(rx_shift_reg & frame_mask[7:0]);  // even parity
				default     : parity_bit = 1'b0;
			endcase
		end

	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					parity_error <= 1'b0;
				end
			else if (current_state == RX_IDLE)
				begin
					parity_error <= 1'b0;
				end
			else if ((current_state == RX_PARITY) && smp_done)
				begin
					parity_error <= parity_error || (voted_smp != parity_bit);
				end
		end

	//-----------------------------------------------------------------------------
	// RX FIFO push (one-clock pulse) & overrun
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					rx_push   <= 1'b0;
					overrun_t <= 1'b0;
				end
			else
				begin
					rx_push <= 1'b0; // default value to make push a one-clock pulse

					if (current_state == RX_DONE)
						begin
							if (rx_full)
								overrun_t <= ~overrun_t;  // FIFO full: drop the word and toggle overrun_t
							else
								rx_push <= 1'b1;
						end
				end
		end

	//-----------------------------------------------------------------------------
	// RX Shift register (LSB first)
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					rx_shift_reg <= 8'b0;
				end
			else if (current_state == RX_IDLE || current_state == RX_START)
				begin
					rx_shift_reg <= 8'b0;
				end
			else if ((current_state == RX_DATA) && smp_done && (bit_count != bit_count_max))
				begin
					rx_shift_reg[bit_count[2:0]] <= voted_smp;
				end
		end

	//-----------------------------------------------------------------------------
	// Word Assembly Logic
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					rx_data_word <= '0;
				end
			else if (current_state == RX_IDLE)
				begin
					rx_data_word <= '0;
				end
			else if (data_done)
				begin
					rx_data_word <= rx_data_word | ((WORD_W'(rx_shift_reg) & frame_mask) << bit_offset);
				end
		end

endmodule
