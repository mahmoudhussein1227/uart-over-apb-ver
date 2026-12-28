//------------------------------------------------------------------------------
// Author      : Yousef Gamal
// Module Name : uart_transmitter
// Description :
//    - UART transmitter FSM (IDLE, START, TX_DATA, TX_PARITY, TX_STOP1, TX_STOP2).
//    - One 32-bit word read from the TX FIFO is sent as floor(32 / data bits)
//      consecutive frames; the FIFO is popped once per word.
//    - All state changes happen on tx_ce (one enable per bit time).
//    - Optional hardware flow control: CTS_n is synchronized, and in loopback
//      mode rts_n is used in place of CTS.
//------------------------------------------------------------------------------

module uart_transmitter import APB_UART_pkg::*;
(
	input  wire logic                      uart_clk       , // UART clock
	input  wire logic                      rst_u_n        , // Active low asynchronous reset
	input  wire logic [3:0]                frame_len      , // Number of data bits per frame (5, 6, 7, or 8)
	input  wire logic [1:0]                parity         , // Parity configuration
	input  wire logic                      stop           , // Stop-bit configuration (0 = one, 1 = two)
	input  wire logic                      tx_ce          , // TX clock enable; advances the transmitter by one bit period
	input  wire logic                      tx_enable_q    , // Enables UART transmission
	input  wire logic                      cfg_req_u      , // Prevents starting a new frame while configuration is pending
	input  wire logic                      flow_ctrl_en_q , // Enables hardware flow control
	input  wire logic                      CTS_n          , // External Clear-To-Send input (active LOW)
	input  wire logic                      rts_n          , // Internal RTS signal used as CTS during loopback
	input  wire logic                      loopback       , // Enables internal TX-to-RX loopback
	input  wire logic                      tx_empty       , // Indicates that the TX FIFO is empty
	input  wire logic [APB_DATA_WIDTH-1:0] tx_rdata       , // Data word read from the TX FIFO

	output      logic                      tx_pop         , // Requests a FIFO pop when a new word starts (once per word)
	output      logic                      TX             , // Serial transmit output; remains HIGH when idle
	output      logic                      tx_idle        , // Indicates that the transmitter FSM is in IDLE
	output      logic                      tx_active      , // Registered busy level (crosses to PCLK)
	output      logic                      tx_frame_start , // One-cycle pulse indicating the start of a new frame
	output      logic                      cts_active       // Registered: flow control lets the transmitter run (crosses to PCLK)
);

	//-----------------------------------------------------------------------------
	// internal signals
	//-----------------------------------------------------------------------------
	wire                  tx_start_en  ; // Indicates that the transmitter is permitted to start a new word
	wire                  tx_cts_ok    ; // Indicates that CTS permits starting a frame (or flow control is off)
	wire                  CTS_S        ; // Synchronized CTS_n input
	wire                  CTS_mux      ; // Muxed between CTS_n and rts_n depending on loopback mode
	wire                  word_done    ; // Indicates that the current frame is the last frame of the word
	TX_state              current_state; // Current FSM state (changes only when tx_ce is asserted)
	TX_state              next_state   ; // Next FSM state

	logic [2:0]           bit_count    ; // Index of the data bit being transmitted in the current frame
	logic [2:0]           bit_max_cnt  ; // Index of the last data bit of the frame (data bits - 1)
	logic [2:0]           frame_count  ; // Number of frames started in the current word (1 for the first frame)
	logic [2:0]           frame_max_cnt; // Number of frames in a word = floor(32 / data bits)
	logic [7:0]           tx_shift_reg ; // Shift register for transmitting data
	logic [31:0]          tx_data_word ; // Holds the current word read from the TX FIFO
	logic                 tx_next      ; // Serial bit of the current state, registered into TX
	logic                 Parity_bit   ; // Holds the computed parity bit for the current frame

	//-----------------------------------------------------------------------------
	// Synchronize CTS_n input
	//-----------------------------------------------------------------------------
	FF_sync #(.DATA_W(1), .SYNC_DEPTH(2), .LVL_PULSE(1)) U_CTS_FF
	(
		.clk        (uart_clk),
		.rst_n      (rst_u_n ),
		.ASYNC_DATA (CTS_n   ),
		.SYNC_DATA  (CTS_S   )
	);

	//-----------------------------------------------------------------------------
	// Assignments
	//-----------------------------------------------------------------------------
	// Start a new frame only when CTS permits transmission.
	// Ignore CTS when flow control is disabled.
	// Check CTS only when entering START; otherwise, remain in the waiting state.
	assign CTS_mux        = loopback ? rts_n : CTS_S;
	assign tx_cts_ok      = !flow_ctrl_en_q | !CTS_mux;

	assign word_done      = (frame_count == frame_max_cnt);

	assign tx_frame_start = tx_ce && (next_state == TX_START);          // Pulse on the tx_ce that enters START (every frame)

	assign tx_idle        = (current_state == TX_IDLE);

	// enter start from idle only when TX is enabled, CTS permits transmission, no configuration is pending, and the FIFO is not empty
	assign tx_start_en    = tx_enable_q & tx_cts_ok & !cfg_req_u & !tx_empty; 

	// Pop the TX FIFO once per word (first frame)
    assign tx_pop         = tx_frame_start && ((current_state == TX_IDLE) || word_done);

	//-----------------------------------------------------------------------------
	// Frame Count Logic & Bit Count Logic
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					frame_count <= 3'd0;
				end
			else if (tx_pop)
				begin
					frame_count <= 3'd1;
				end
			else if (tx_frame_start)
				begin
					frame_count <= frame_count + 3'd1;
				end
		end

	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					bit_count <= 3'd0;
				end
			else if (tx_ce && (current_state == TX_DATA) && (bit_count != bit_max_cnt))
				begin
					bit_count <= bit_count + 3'd1;
				end
			else if (tx_ce)
				begin
					bit_count <= 3'd0;
				end
		end

	always_comb
		begin
			case (frame_len)
                BITS_5    : begin frame_max_cnt = 6; bit_max_cnt = 4; end
                BITS_6    : begin frame_max_cnt = 5; bit_max_cnt = 5; end
                BITS_7    : begin frame_max_cnt = 4; bit_max_cnt = 6; end
                BITS_8    : begin frame_max_cnt = 4; bit_max_cnt = 7; end
                default   : begin frame_max_cnt = 0; bit_max_cnt = 0; end
            endcase
		end

	//-----------------------------------------------------------------------------
	// Transmitter State Memory
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					current_state <= TX_IDLE;
				end
			else if (tx_ce)
				begin
					current_state <= next_state;
				end
		end

	//-----------------------------------------------------------------------------
	// Status levels
	//   - registered because they feed synchronizers of another clock domain
	//   - tx_active rises with the FIFO pop, so tx_busy has no gap in PCLK
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					tx_active  <= 1'b0;
					cts_active <= 1'b0;
				end
			else
				begin
					tx_active  <= ((tx_ce ? next_state : current_state) != TX_IDLE);
					cts_active <= tx_cts_ok;                  // what the transmitter obeys: CTS_n, or RTS in loopback
				end
		end

	//-----------------------------------------------------------------------------
	// Transmitter State Machine
	//-----------------------------------------------------------------------------
	always_comb
		begin
			case (current_state)
				TX_IDLE   : next_state = tx_start_en ? TX_START : TX_IDLE;
				TX_START  : next_state = TX_DATA;
				TX_DATA   :
					begin
						if (bit_count == bit_max_cnt)
							begin
								next_state = parity[PAR_EN_BIT] ? TX_PARITY : TX_STOP1;
							end
						else
							begin
								next_state = TX_DATA;
							end
					end
				TX_PARITY : next_state = TX_STOP1;
				TX_STOP1  :
					begin
						if (stop == TWO_STOP)
							begin
								next_state = TX_STOP2;
							end
						else if ((frame_count != frame_max_cnt) && (tx_cts_ok))
							begin
								next_state = TX_START;
							end
						else if (frame_count == frame_max_cnt)
							begin
								next_state = tx_start_en ? TX_START : TX_IDLE;   // No extra bit time after the last stop bit
							end
						else
							begin
								next_state = TX_STOP1;
							end
					end
				TX_STOP2  :
					begin
						if ((frame_count != frame_max_cnt) && (tx_cts_ok))
							begin
								next_state = TX_START;
							end
						else if (frame_count == frame_max_cnt)
							begin
								next_state = tx_start_en ? TX_START : TX_IDLE;   // No extra bit time after the last stop bit
							end
						else
							begin
								next_state = TX_STOP2;
							end
					end
					
				default: next_state = TX_IDLE;
			endcase
		end

	//-----------------------------------------------------------------------------
	// Output Logic
	//-----------------------------------------------------------------------------
	always_comb
		begin
			case (current_state)
				TX_IDLE, TX_STOP1, TX_STOP2 : tx_next = STOP_BIT;
				TX_START                    : tx_next = START_BIT;
				TX_DATA                     : tx_next = tx_shift_reg[bit_count];
				TX_PARITY                   : tx_next = (parity[PAR_EVEN_BIT]) ? Parity_bit : ~Parity_bit;
				default                     : tx_next = STOP_BIT;
			endcase
		end

	// Registered serial output (no glitches on the pin), idle high
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					TX <= STOP_BIT;
				end
			else
				begin
					TX <= tx_next;
				end
		end

	//-----------------------------------------------------------------------------
	// Parity Bit Generation
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					Parity_bit <= 1'b0;
				end
			else if (parity[PAR_EN_BIT])
				begin
					case (frame_len)
						BITS_5  : Parity_bit <= ^tx_shift_reg[4:0];
						BITS_6  : Parity_bit <= ^tx_shift_reg[5:0];
						BITS_7  : Parity_bit <= ^tx_shift_reg[6:0];
						BITS_8  : Parity_bit <= ^tx_shift_reg[7:0];
						default : Parity_bit <= 1'b0;
					endcase
				end
		end

	//-----------------------------------------------------------------------------
	// TX Shift Register Logic
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					tx_data_word <= 32'd0;
				end
			else if (tx_pop)
				begin
					tx_data_word <= tx_rdata;
				end
			else if (tx_frame_start)
				begin
					tx_data_word <= tx_data_word >> frame_len;   // Shift the next frame into position
				end
		end

	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					tx_shift_reg <= 8'd0;
				end
			else if (current_state == TX_START)
				begin
					tx_shift_reg <= tx_data_word[7:0];           // Load the first frame into the shift register
				end
		end

endmodule