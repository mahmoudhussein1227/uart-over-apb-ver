//------------------------------------------------------------------------------
// Author      : Yousef Gamal
// Module Name : uart_reg_file
// Description :
//    - UART register bank in the PCLK domain.
//    - Bundle layout:
//      {flow_ctrl_en, loopback, rx_enable, tx_enable, stop, parity[1:0], frame_len[3:0], baud_idx}
//    - feature_config (0x2C) layout:
//      {reg_wait[3:0], reserved, has_flow_ctrl, reserved, has_loopback}
//------------------------------------------------------------------------------

module uart_reg_file import APB_UART_pkg::*;
(
	//------------------------------------------------------------------------------
	// Inputs
	//------------------------------------------------------------------------------
	// Clock and reset
	input  wire logic                      PCLK             , // APB clock
	input  wire logic                      rst_p_n          , // PCLK reset, active low

	// apb_slave interface
	input  wire logic                      reg_commit       , // One-cycle strobe in RESP; applies the side effect
	input  wire logic                      reg_we           , // Registered direction (1 = write)
	input  wire logic [APB_ADDR_W-1:0]     reg_addr         , // Registered address
	input  wire logic [APB_DATA_W-1:0]     reg_wdata        , // Registered data
	input  wire logic [(APB_DATA_W/8)-1:0] reg_strb         , // Registered write strobes; all ones for a read

	// TX FIFO (write side)
	input  wire logic                      tx_full          , // FIFO full
	input  wire logic                      tx_empty         , // FIFO empty
	input  wire logic [7:0]                tx_level         , // Fill level for fifo_level (saturates at 255)

	// RX FIFO (read side)
	input  wire logic                      rx_empty         , // FIFO empty
	input  wire logic                      rx_full          , // FIFO full
	input  wire logic [7:0]                rx_level         , // Fill level for fifo_level (saturates at 255)
	input  wire logic [RX_FIFO_W-1:0]      rx_rdata         , // {frame_err, parity_err, word}

	// Events and levels from the engines (already synchronized)
	input  wire logic                      rx_arrival       , // Pulse to indicate a new word has arrived in the RX FIFO
	input  wire logic [RX_FIFO_W-1:0]      rx_arrival_data  , // {frame_err, parity_err, word} of the arriving word
	input  wire logic                      tx_active_s      , // Transmitter active
	input  wire logic                      overrun_p        , // Overrun event pulse
	input  wire logic                      timeout_p        , // RX idle-timeout event pulse
	input  wire logic                      cts_active       , // CTS signal is active
	input  wire logic                      rts_active       , // RTS signal is active

	// Configuration and interrupts
	input  wire logic                      cfg_pending_q    , // Configuration load pending; don't allow new config writes
	input  wire logic [2:0]                irq_status_q     , // Pending bits {error, rx_valid, tx_empty}

	//------------------------------------------------------------------------------
	// Outputs
	//------------------------------------------------------------------------------
	// apb_slave interface
	output logic      [APB_DATA_W-1:0]     reg_rdata        , // Read data, combinational from reg_addr
	output logic                           reg_err          , // Access error
	output logic                           tx_enable_q      , // PCLK-side TX enable (control_q[0])
	output logic      [3:0]                reg_wait         , // Register-access wait states

	// TX FIFO (write side)
	output logic                           tx_push          , // Push request on commit of a 0x10 write
	output logic      [TX_FIFO_W-1:0]      tx_wdata         , // Word to push

	// RX FIFO (read side)
	output logic                           rx_pop           , // Pop request on commit of a 0x14 read

	// Configuration and interrupts
	output logic                           cfg_load         , // Pulse when the bundle changes
	output logic      [2:0]                irq_enable_q     , // Interrupt enable bits {error, rx_valid, tx_empty}
	output logic      [13:0]               bundle_p         , // Configuration shadow bundle
	output logic      [3:0]                control_q        , // Control register bits
	output logic      [2:0]                irq_set          , // One-cycle event pulses
	output logic      [2:0]                irq_clr            // W1C mask from a write to 0x24
);

	//------------------------------------------------------------------------------
	// Internal Signals and Register Constants
	//------------------------------------------------------------------------------

	// Reset value of feature_config
	localparam logic [7:0] FEATURE_RST =
		(8'(REG_WAIT_RST)      << FEAT_REG_WAIT_LSB) |
		(8'(HAS_FLOW_CTRL_RST) << FEAT_FLOW_CTRL)    |
		(8'(HAS_LOOPBACK_RST)  << FEAT_LOOPBACK);

	// Reset value of fifo_level:
	// - FIFOs are empty.
	// - FIFO depths are stored in the upper half.
	localparam logic [31:0] FIFO_LEVEL_RST =
		(32'(RX_FIFO_D) << LVL_RX_DEPTH_LSB) |
		(32'(TX_FIFO_D) << LVL_TX_DEPTH_LSB);

	// Writable bits of feature_config
	localparam logic [7:0] FEATURE_MASK =
		(8'hF << FEAT_REG_WAIT_LSB)  |
		(8'd1  << FEAT_FLOW_CTRL)    |
		(8'd1  << FEAT_LOOPBACK);

	// Write-one-to-clear bits of status
	localparam logic [9:0] STATUS_W1C =
		(10'd1 << ST_OVERRUN)   |
		(10'd1 << ST_FRAME_ERR) |
		(10'd1 << ST_PARITY_ERR);

	// Reset value of status:
	// - CTS active.
	// - RTS active.
	localparam logic [9:0] STATUS_RST =
		(10'd1 << ST_CTS_ACTIVE) |
		(10'd1 << ST_RTS_ACTIVE);


	// Feature signals, driven from feature_config
	logic                  has_loopback;
	logic                  has_flow_ctrl;
	logic [3:0]            ctrl_mask;           // Control bits that may be set
	logic                  illegal_reg_wait;    // reg_wait = 0 is never accepted

	logic [2:0]            baud_idx;
	logic                  aligned_addr;
	logic                  bad_addr;            // Unaligned or unmapped
	logic [APB_DATA_W-1:0] rdata;
	logic [APB_DATA_W-1:0] wmask;               // PSTRB expanded to bits
	logic [APB_DATA_W-1:0] wr_data;             // Strobed bytes only
	logic [APB_DATA_W-1:0] merged;              // Old value with the strobed bytes replaced
	logic                  wr_ok;               // Committed, error-free write

	logic                  W2RO_access;
	logic                  R2WO_access;
	logic                  W2tx_data_strobed;   // TX write with a missing byte lane
	logic                  W2tx_full_disabled;  // TX write while full and TX disabled
	logic                  illegal_config;
	logic                  update_cfg_while_pending;
	logic                  rx_word_err;         // Head word has a frame or parity flag
	logic [1:0]            rx_arrival_flags;    // {frame_err, parity_err} of the arriving word

	//------------------------------------------------------------------------------
	// Registers
	//------------------------------------------------------------------------------
	logic [16:0]           baud_config;         // [0x00] Baud rate in bit/s
	logic [3:0]            frame_config;        // [0x04] Data bits per frame
	logic [1:0]            parity_config;       // [0x08] Parity configuration
	logic                  stop_bits_config;    // [0x0C] 0 = one stop bit, 1 = two
	logic [13:0]           bundle_q;            // Bundle of the previous cycle
	logic [7:0]            feature_config;      // [0x2C] Run-time features and wait states
	logic [31:0]           fifo_level;          // [0x28] Read only: levels and depths

	logic [9:0]            status;              // [0x18] status[6:4] are W1C

	logic                  tx_busy;
	logic [2:0]            err_set;             // {parity, framing, overrun}
	logic [2:0]            err_clr;

	//------------------------------------------------------------------------------
	// Status and configuration bundle
	//------------------------------------------------------------------------------
	assign tx_busy       = !tx_empty || tx_active_s;
	assign has_loopback  = feature_config[FEAT_LOOPBACK];
	assign has_flow_ctrl = feature_config[FEAT_FLOW_CTRL];
	assign reg_wait      = feature_config[FEAT_REG_WAIT_LSB +: 4];

	assign ctrl_mask[CTRL_TX_EN]     = 1'b1;
	assign ctrl_mask[CTRL_RX_EN]     = 1'b1;
	assign ctrl_mask[CTRL_LOOPBACK]  = has_loopback;
	assign ctrl_mask[CTRL_FLOW_CTRL] = has_flow_ctrl;

	assign bundle_p    = {control_q, stop_bits_config, parity_config, frame_config, baud_idx};
	assign cfg_load    = (bundle_p != bundle_q);
	assign tx_enable_q = control_q[CTRL_TX_EN];

	assign rx_arrival_flags = rx_arrival_data[WORD_W +: 2];

	//------------------------------------------------------------------------------
	// Baud index and read mux
	//------------------------------------------------------------------------------
	always_comb
		begin
			unique case (baud_config)
				17'd4800   : baud_idx = 3'd0;
				17'd9600   : baud_idx = 3'd1;
				17'd14400  : baud_idx = 3'd2;
				17'd19200  : baud_idx = 3'd3;
				17'd38400  : baud_idx = 3'd4;
				17'd57600  : baud_idx = 3'd5;
				17'd115200 : baud_idx = 3'd6;
				17'd128000 : baud_idx = 3'd7;
				default    : baud_idx = 3'd1;
			endcase

			unique case (reg_addr)
				ADDR_BAUD_CONFIG      : rdata = APB_DATA_W'(baud_config);
				ADDR_FRAME_CONFIG     : rdata = APB_DATA_W'(frame_config);
				ADDR_PARITY_CONFIG    : rdata = APB_DATA_W'(parity_config);
				ADDR_STOP_BITS_CONFIG : rdata = APB_DATA_W'(stop_bits_config);
				ADDR_RECV_DATA        : rdata = rx_empty ? '0 : APB_DATA_W'(rx_rdata[WORD_W-1:0]);
				ADDR_STATUS           : rdata = APB_DATA_W'(status);
				ADDR_CONTROL          : rdata = APB_DATA_W'(control_q);
				ADDR_IRQ_ENABLE       : rdata = APB_DATA_W'(irq_enable_q);
				ADDR_IRQ_STATUS       : rdata = APB_DATA_W'(irq_status_q);
				ADDR_FIFO_LEVEL       : rdata = APB_DATA_W'(fifo_level);
				ADDR_FEATURE_CFG      : rdata = APB_DATA_W'(feature_config);
				default : rdata = '0;
			endcase
		end

	//------------------------------------------------------------------------------
	// Byte-lane merge
	//------------------------------------------------------------------------------
	always_comb
		begin
			for (int i = 0; i < APB_DATA_W/8; i++)
				begin
					wmask[8*i +: 8] = {8{reg_strb[i]}};
				end
		end

	assign wr_data = reg_wdata & wmask;
	assign merged  = (rdata & ~wmask) | wr_data;

	//------------------------------------------------------------------------------
	// Error decode
	//------------------------------------------------------------------------------
	assign aligned_addr        = (reg_addr[1:0] == 2'b00);
	assign bad_addr            = !aligned_addr || (reg_addr > ADDR_FEATURE_CFG);
	assign rx_word_err         = !rx_empty && (|rx_rdata[WORD_W+1:WORD_W]);

	// A flagged RX word is returned together with the error.
	assign reg_rdata           = !reg_we ? rdata : '0;

	assign reg_err = 	bad_addr || W2RO_access || R2WO_access || W2tx_data_strobed || W2tx_full_disabled || illegal_config || 
						illegal_reg_wait || update_cfg_while_pending || (!reg_we && (reg_addr == ADDR_RECV_DATA) && rx_word_err);

	always_comb
		begin
			W2RO_access              = 1'b0;
			R2WO_access              = 1'b0;
			W2tx_data_strobed        = 1'b0;
			W2tx_full_disabled       = 1'b0;
			illegal_config           = 1'b0;
			illegal_reg_wait         = 1'b0;
			update_cfg_while_pending = 1'b0;

			if (reg_we)
				begin
					unique case (reg_addr)
						ADDR_BAUD_CONFIG : illegal_config = !(merged[16:0] inside {4800, 9600, 14400, 19200, 38400, 57600, 115200, 128000});
						ADDR_FRAME_CONFIG: illegal_config = !(merged[3:0] inside {[MIN_DATA_BITS:MAX_DATA_BITS]});

						ADDR_TRANS_DATA  :
							begin
								W2tx_data_strobed  = !(&reg_strb);
								W2tx_full_disabled = tx_full && !tx_enable_q;
							end

						ADDR_STATUS      : W2RO_access = |(wr_data & ~APB_DATA_W'(STATUS_W1C));
						ADDR_IRQ_STATUS  : W2RO_access = |wr_data[APB_DATA_W-1:IRQ_ERROR+1];

						ADDR_RECV_DATA,
						ADDR_FIFO_LEVEL  : W2RO_access = 1'b1;

						ADDR_FEATURE_CFG : illegal_reg_wait = (merged[FEAT_REG_WAIT_LSB +: 4] == 4'd0);

						default:
							begin
								W2RO_access        = 1'b0;
								illegal_config     = 1'b0;
								illegal_reg_wait   = 1'b0;
								W2tx_data_strobed  = 1'b0;
								W2tx_full_disabled = 1'b0;
							end
					endcase

					if (reg_addr inside {ADDR_BAUD_CONFIG, ADDR_FRAME_CONFIG, ADDR_PARITY_CONFIG, ADDR_STOP_BITS_CONFIG, ADDR_CONTROL, ADDR_FEATURE_CFG})
						update_cfg_while_pending = cfg_pending_q && (|reg_strb);
					else
						update_cfg_while_pending = 1'b0;
				end
			else
				begin
					R2WO_access = (reg_addr == ADDR_TRANS_DATA);
				end
		end
	//------------------------------------------------------------------------------
	// Commit actions
	//------------------------------------------------------------------------------
	assign wr_ok    = reg_commit && reg_we && !reg_err;

	assign tx_push  = wr_ok && (reg_addr == ADDR_TRANS_DATA) && !tx_full;
	assign tx_wdata = reg_wdata[TX_FIFO_W-1:0];

	// Not gated by reg_err: a flagged word is still popped
	assign rx_pop   = reg_commit && !reg_we && (reg_addr == ADDR_RECV_DATA) && !rx_empty;

	assign irq_clr  = (wr_ok && (reg_addr == ADDR_IRQ_STATUS)) ? wr_data[2:0] : 3'b000;

	//------------------------------------------------------------------------------
	// Interrupt events: {error, rx_valid, tx_empty}
	//------------------------------------------------------------------------------
	assign irq_set[IRQ_TX_EMPTY] = status[ST_TX_BUSY] && !tx_busy; // falling edge of tx_busy
	assign irq_set[IRQ_RX_VALID] = rx_arrival;
	assign irq_set[IRQ_ERROR]    = overrun_p || timeout_p || (rx_arrival && (|rx_arrival_flags));

	//------------------------------------------------------------------------------
	// Register writes
	//------------------------------------------------------------------------------
	always_ff @(posedge PCLK or negedge rst_p_n)
		begin
			if (!rst_p_n)
				begin
					baud_config      <= 17'd9600;
					frame_config     <= RESET_BUNDLE[BDL_FRAME_LSB +: 4];
					parity_config    <= RESET_BUNDLE[BDL_PARITY_LSB +: 2];
					stop_bits_config <= RESET_BUNDLE[BDL_STOP];
					control_q        <= RESET_BUNDLE[BDL_FLOW_CTRL : BDL_TX_EN];
					irq_enable_q     <= '0;
					feature_config   <= FEATURE_RST;
					fifo_level       <= FIFO_LEVEL_RST;
				end
			else
				begin
					// read-only levels follow the FIFOs; the depth fields keep their reset value
					fifo_level[LVL_TX_LSB +: 8] <= tx_level;
					fifo_level[LVL_RX_LSB +: 8] <= rx_level;

					if (wr_ok)
						begin
						unique case (reg_addr)
							ADDR_BAUD_CONFIG      : baud_config      <= merged[16:0];
							ADDR_FRAME_CONFIG     : frame_config     <= merged[3:0];
							ADDR_PARITY_CONFIG    : parity_config    <= merged[1:0];
							ADDR_STOP_BITS_CONFIG : stop_bits_config <= merged[0];
							ADDR_CONTROL          : control_q        <= merged[3:0] & ctrl_mask;
							ADDR_IRQ_ENABLE       : irq_enable_q     <= merged[2:0];
							ADDR_FEATURE_CFG      :
								begin
									feature_config <= merged[7:0] & FEATURE_MASK;
									// control follows a feature: off clears the bit, 0 -> 1 sets it, unchanged keeps it
									if (!merged[FEAT_LOOPBACK])
										control_q[CTRL_LOOPBACK]  <= 1'b0;
									else if (!has_loopback)
										control_q[CTRL_LOOPBACK]  <= 1'b1;

									if (!merged[FEAT_FLOW_CTRL])
										control_q[CTRL_FLOW_CTRL] <= 1'b0;
									else if (!has_flow_ctrl)
										control_q[CTRL_FLOW_CTRL] <= 1'b1;
								end
							default :
								begin
									// no register to write here: hold every register of this case
									baud_config      <= baud_config;
									frame_config     <= frame_config;
									parity_config    <= parity_config;
									stop_bits_config <= stop_bits_config;
									control_q        <= control_q;
									irq_enable_q     <= irq_enable_q;
									feature_config   <= feature_config;
								end
						endcase
						end
				end
		end

	//------------------------------------------------------------------------------
	// Status and bundle history
	//------------------------------------------------------------------------------
	assign err_set[0] = overrun_p;                                                    // Overrun
	assign err_set[1] = (rx_arrival && rx_arrival_flags[FLAG_FRAME]) || timeout_p;    // Framing
	assign err_set[2] = rx_arrival && rx_arrival_flags[FLAG_PARITY];                  // Parity

	assign err_clr = (wr_ok && (reg_addr == ADDR_STATUS)) ? wr_data[ST_PARITY_ERR : ST_OVERRUN] : 3'b000;

	always_ff @(posedge PCLK or negedge rst_p_n)
		begin
			if (!rst_p_n)
				begin
					status   <= STATUS_RST;       // CTS / RTS read 1 while flow control is off
					bundle_q <= RESET_BUNDLE;
				end
			else
				begin
					status[ST_RTS_ACTIVE]  <= rts_active || !control_q[CTRL_FLOW_CTRL];
					status[ST_CTS_ACTIVE]  <= cts_active || !control_q[CTRL_FLOW_CTRL];
					status[ST_CFG_PENDING] <= cfg_pending_q || cfg_load;

					// Hardware set takes priority over software clear
					status[ST_PARITY_ERR : ST_OVERRUN] <= (status[ST_PARITY_ERR : ST_OVERRUN] & ~err_clr) | err_set;

					status[ST_RX_FULL]  <= rx_full;
					status[ST_RX_VALID] <= !rx_empty;
					status[ST_TX_FULL]  <= tx_full;
					status[ST_TX_BUSY]  <= tx_busy;

					bundle_q <= bundle_p;
				end
		end
endmodule