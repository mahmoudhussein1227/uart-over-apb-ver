//------------------------------------------------------------------------------
// Author      : Yousef Gamal
// Module Name : apb_uart_top
// Description :
//    - Top level of the UART over APB peripheral. Wiring only.
//    - PCLK domain     : apb_slave, uart_reg_file, uart_irq
//    - uart_clk domain : uart_baud_gen, uart_transmitter, uart_receiver
//    - Crossings       : cdc_cfg_sync (config), ASYNC_FIFO x2 (data),
//                        FF_sync (status), reset_sync x2 (reset)
//------------------------------------------------------------------------------

module apb_uart_top import APB_UART_pkg::*;
#(
	parameter int unsigned UART_CLK_HZ     = 50_000_000     , // Nominal uart_clk frequency
	parameter int unsigned ACC_W           = 24             , // NCO accumulator width
	parameter int unsigned SYNC_STAGES     = 2              , // Stages of the FIFO, config and status synchronizers
	parameter int unsigned RST_SYNC_STAGES = RST_SYNC_DEPTH , // Reset synchronizer depth (>= 2)
	parameter bit          TX_FULL_ERR     = 1'b0             // 1: error instead of waiting on a full TX FIFO
)
(
	// APB4 interface (PCLK domain)
	input  wire logic                    PCLK       , // APB clock
	input  wire logic                    PRESETn    , // APB reset (active low, asynchronous)
	input  wire logic                    PSELx      , // Slave select
	input  wire logic                    PENABLE    , // ACCESS phase indicator
	input  wire logic                    PWRITE     , // 1 = write, 0 = read
	input  wire logic [APB_ADDR_W-1:0]   PADDR      , // Byte address
	input  wire logic [APB_DATA_W-1:0]   PWDATA     , // Write data
	input  wire logic [APB_DATA_W/8-1:0] PSTRB      , // Write byte-lane strobes
	input  wire logic [2:0]              PPROT      , // Protection type (accepted and ignored)
	output wire logic [APB_DATA_W-1:0]   PRDATA     , // Read data
	output wire logic                    PREADY     , // Transfer ready
	output wire logic                    PSLVERR    , // Transfer error

	// UART interface
	input  wire logic                    uart_clk   , // UART core clock
	input  wire logic                    uart_rst_n , // UART reset (active low, asynchronous)
	input  wire logic                    RX         , // Serial input, idle high
	output wire logic                    Tx         , // Serial output, idle high
	output wire logic                    RTS_n      , // Request to send (active low)
	input  wire logic                    CTS_n      , // Clear to send (active low)

	// Interrupt
	output wire logic                    irq          // Active-high level, PCLK domain
);

	//-----------------------------------------------------------------------------
	// internal signals
	//-----------------------------------------------------------------------------
	// Resets
	wire                          rst_p_n          ; // PCLK domain reset
	wire                          rst_u_n          ; // uart_clk domain reset

	// apb_slave <-> uart_reg_file
	wire                          reg_commit       ;
	wire                          reg_we           ;
	wire [APB_ADDR_W-1:0]         reg_addr         ;
	wire [APB_DATA_W-1:0]         reg_wdata        ;
	wire [APB_DATA_W/8-1:0]       reg_strb         ;
	wire [APB_DATA_W-1:0]         reg_rdata        ;
	wire                          reg_err          ;
	wire                          tx_enable_q      ; // PCLK shadow of tx_enable (stall rule)
	wire [3:0]                    reg_wait         ; // From feature_config

	// uart_reg_file <-> uart_irq
	wire [2:0]                    irq_set          ;
	wire [2:0]                    irq_clr          ;
	wire [2:0]                    irq_enable_q     ;
	wire [2:0]                    irq_status_q     ;

	// Configuration crossing
	wire                          cfg_load         ;
	wire                          cfg_pending_q    ;
	wire                          cfg_req_u        ;
	wire                          apply            ;
	wire [3:0]                    control_q        ;
	wire [13:0]                   bundle_p         ; // Shadow (PCLK)
	wire [13:0]                   bundle_u         ; // Applied (uart_clk)

	// Fields of the applied bundle
	wire [$clog2(NUM_BAUD)-1:0]   baud_idx         ;
	wire FRAME_LEN_t              frame_len        ;
	wire PARITY_t                 parity           ;
	wire STOP_t                   stop             ;
	wire                          tx_enable_u      ;
	wire                          rx_enable_u      ;
	wire                          loopback         ;
	wire                          flow_ctrl_en     ;

	// TX FIFO
	wire                          tx_push          ; // PCLK
	wire [TX_FIFO_W-1:0]          tx_wdata         ; // PCLK
	wire                          tx_full          ; // PCLK
	wire                          tx_empty_p       ; // PCLK
	wire [7:0]                    tx_level         ; // PCLK
	wire                          tx_pop           ; // uart_clk
	wire [TX_FIFO_W-1:0]          tx_rdata         ; // uart_clk
	wire                          tx_empty         ; // uart_clk

	// RX FIFO
	wire                          rx_push          ; // uart_clk
	wire [RX_FIFO_W-1:0]          rx_wdata         ; // uart_clk
	wire                          rx_full          ; // uart_clk
	wire [7:0]                    rx_wlevel        ; // uart_clk
	wire                          rx_pop           ; // PCLK
	wire [RX_FIFO_W-1:0]          rx_rdata         ; // PCLK
	wire                          rx_empty         ; // PCLK
	wire                          rx_full_p        ; // PCLK
	wire [7:0]                    rx_level         ; // PCLK
	wire                          rx_arrival       ; // PCLK
	wire [RX_FIFO_W-1:0]          rx_arrival_data  ; // PCLK, whole arriving entry

	// Engines
	wire                          ce16             ;
	wire                          tx_ce            ;
	wire                          tx_line          ; // Transmitter output (pin and loopback)
	wire                          rts_n            ; // Receiver RTS (pin and loopback)
	wire                          tx_idle          ;
	wire                          rx_idle          ;
	wire                          tx_frame_start   ; // Assertion tap

	// Status crossing (uart_clk -> PCLK)
	wire                          tx_active        ;
	wire                          cts_active       ;
	wire                          rts_active       ;
	wire                          overrun_t        ;
	wire                          timeout_t        ;
	wire                          tx_active_s      ;
	wire                          cts_active_s     ;
	wire                          rts_active_s     ;
	wire                          overrun_p        ;
	wire                          timeout_p        ;

	//-----------------------------------------------------------------------------
	// Assignments (renaming only)
	//-----------------------------------------------------------------------------
	assign baud_idx     = bundle_u[BDL_BAUD_LSB +: $clog2(NUM_BAUD)];
	assign frame_len    = FRAME_LEN_t'(bundle_u[BDL_FRAME_LSB +: 4]);
	assign parity       = PARITY_t'(bundle_u[BDL_PARITY_LSB +: 2]);
	assign stop         = STOP_t'(bundle_u[BDL_STOP]);
	assign tx_enable_u  = bundle_u[BDL_TX_EN];
	assign rx_enable_u  = bundle_u[BDL_RX_EN];
	assign loopback     = bundle_u[BDL_LOOPBACK];
	assign flow_ctrl_en = bundle_u[BDL_FLOW_CTRL];

	assign Tx           = tx_line;
	assign RTS_n        = rts_n;

	//-----------------------------------------------------------------------------
	// Reset synchronizers
	//-----------------------------------------------------------------------------
	reset_sync #(.SYNC_DEPTH(RST_SYNC_STAGES)) u_reset_sync_p
	(
		.clk        (PCLK       ),
		.PRESETn    (PRESETn    ),
		.uart_rst_n (uart_rst_n ),
		.rst_n_sync (rst_p_n    )
	);

	reset_sync #(.SYNC_DEPTH(RST_SYNC_STAGES)) u_reset_sync_u
	(
		.clk        (uart_clk   ),
		.PRESETn    (PRESETn    ),
		.uart_rst_n (uart_rst_n ),
		.rst_n_sync (rst_u_n    )
	);

	//-----------------------------------------------------------------------------
	// APB front end (PCLK)
	//-----------------------------------------------------------------------------
	apb_slave #(.TX_FULL_ERR(TX_FULL_ERR)) u_apb_slave
	(
		.PCLK        (PCLK        ),
		.rst_p_n     (rst_p_n     ),
		.PSELx       (PSELx       ),
		.PENABLE     (PENABLE     ),
		.PWRITE      (PWRITE      ),
		.PADDR       (PADDR       ),
		.PWDATA      (PWDATA      ),
		.PSTRB       (PSTRB       ),
		.PPROT       (PPROT       ),
		.reg_rdata   (reg_rdata   ),
		.reg_err     (reg_err     ),
		.tx_enable_q (tx_enable_q ),
		.tx_full     (tx_full     ),
		.cts_active  (cts_active_s),
		.reg_wait    (reg_wait    ),
		.PRDATA      (PRDATA      ),
		.PREADY      (PREADY      ),
		.PSLVERR     (PSLVERR     ),
		.reg_commit  (reg_commit  ),
		.reg_we      (reg_we      ),
		.reg_addr    (reg_addr    ),
		.reg_wdata   (reg_wdata   ),
		.reg_strb    (reg_strb    )
	);

	//-----------------------------------------------------------------------------
	// Register file (PCLK)
	//-----------------------------------------------------------------------------
	uart_reg_file u_reg_file
	(
		.PCLK             (PCLK             ),
		.rst_p_n          (rst_p_n          ),
		.reg_commit       (reg_commit       ),
		.reg_we           (reg_we           ),
		.reg_addr         (reg_addr         ),
		.reg_wdata        (reg_wdata        ),
		.reg_strb         (reg_strb         ),
		.tx_full          (tx_full          ),
		.tx_empty         (tx_empty_p       ),
		.tx_level         (tx_level         ),
		.rx_rdata         (rx_rdata         ),
		.rx_level         (rx_level         ),
		.rx_empty         (rx_empty         ),
		.rx_full          (rx_full_p        ),
		.rx_arrival       (rx_arrival       ),
		.rx_arrival_data  (rx_arrival_data  ),
		.tx_active_s      (tx_active_s      ),
		.overrun_p        (overrun_p        ),
		.timeout_p        (timeout_p        ),
		.cts_active       (cts_active_s     ),
		.rts_active       (rts_active_s     ),
		.cfg_pending_q    (cfg_pending_q    ),
		.irq_status_q     (irq_status_q     ),
		.reg_rdata        (reg_rdata        ),
		.reg_err          (reg_err          ),
		.tx_enable_q      (tx_enable_q      ),
		.reg_wait         (reg_wait         ),
		.tx_push          (tx_push          ),
		.tx_wdata         (tx_wdata         ),
		.rx_pop           (rx_pop           ),
		.cfg_load         (cfg_load         ),
		.irq_enable_q     (irq_enable_q     ),
		.bundle_p         (bundle_p         ),
		.control_q        (control_q        ),
		.irq_set          (irq_set          ),
		.irq_clr          (irq_clr          )
	);

	//-----------------------------------------------------------------------------
	// Interrupt (PCLK)
	//-----------------------------------------------------------------------------
	uart_irq u_irq
	(
		.PCLK         (PCLK         ),
		.rst_p_n      (rst_p_n      ),
		.irq_set      (irq_set      ),
		.irq_clr      (irq_clr      ),
		.irq_enable_q (irq_enable_q ),
		.irq_status_q (irq_status_q ),
		.irq          (irq          )
	);

	//-----------------------------------------------------------------------------
	// Configuration crossing (PCLK -> uart_clk)
	//-----------------------------------------------------------------------------
	cdc_cfg_sync #(.SYNC_STAGES(SYNC_STAGES)) u_cdc_cfg_sync
	(
		.PCLK          (PCLK          ),
		.uart_clk      (uart_clk      ),
		.rst_p_n       (rst_p_n       ),
		.rst_u_n       (rst_u_n       ),
		.tx_idle       (tx_idle       ),
		.rx_idle       (rx_idle       ),
		.cfg_load      (cfg_load      ),
		.bundle_p      (bundle_p      ),
		.apply         (apply         ),
		.cfg_req_u     (cfg_req_u     ),
		.bundle_u      (bundle_u      ),
		.cfg_pending_q (cfg_pending_q )
	);

	//-----------------------------------------------------------------------------
	// TX FIFO (PCLK -> uart_clk)
	//-----------------------------------------------------------------------------
	ASYNC_FIFO #(.DATA_W(TX_FIFO_W), .DEPTH(TX_FIFO_D), .IS_RX(1'b0), .SYNC_STAGES(SYNC_STAGES)) u_tx_fifo
	(
		.wclk          (PCLK       ),
		.wrst_n        (rst_p_n    ),
		.wr_data       (tx_wdata   ),
		.rclk          (uart_clk   ),
		.rrst_n        (rst_u_n    ),
		.rd_data       (tx_rdata   ),
		.push          (tx_push    ),
		.pop           (tx_pop     ),
		.full          (tx_full    ),
		.empty         (tx_empty   ),
		.wempty        (tx_empty_p ),
		.rfull         (           ),
		.wlevel        (tx_level   ),
		.rlevel        (           ),
		.arrival       (           ),
		.arrival_data  (           )
	);

	//-----------------------------------------------------------------------------
	// RX FIFO (uart_clk -> PCLK)
	//-----------------------------------------------------------------------------
	ASYNC_FIFO #(.DATA_W(RX_FIFO_W), .DEPTH(RX_FIFO_D), .IS_RX(1'b1), .SYNC_STAGES(SYNC_STAGES)) u_rx_fifo
	(
		.wclk          (uart_clk         ),
		.wrst_n        (rst_u_n          ),
		.wr_data       (rx_wdata         ),
		.rclk          (PCLK             ),
		.rrst_n        (rst_p_n          ),
		.rd_data       (rx_rdata         ),
		.push          (rx_push          ),
		.pop           (rx_pop           ),
		.full          (rx_full          ),
		.empty         (rx_empty         ),
		.wempty        (                 ),
		.rfull         (rx_full_p        ),
		.wlevel        (rx_wlevel        ),
		.rlevel        (rx_level         ),
		.arrival       (rx_arrival       ),
		.arrival_data  (rx_arrival_data  )
	);

	//-----------------------------------------------------------------------------
	// Status synchronizers (uart_clk -> PCLK)
	//-----------------------------------------------------------------------------
	// Levels : three independent bits, one chain each
	FF_sync #(.DATA_W(3), .SYNC_DEPTH(SYNC_STAGES), .LVL_PULSE(1)) u_level_sync
	(
		.clk        (PCLK                                       ),
		.rst_n      (rst_p_n                                    ),
		.ASYNC_DATA ({rts_active  , cts_active  , tx_active  }  ),
		.SYNC_DATA  ({rts_active_s, cts_active_s, tx_active_s}  )
	);

	// Events : toggle in, one PCLK pulse out
	FF_sync #(.DATA_W(1), .SYNC_DEPTH(SYNC_STAGES), .LVL_PULSE(0)) u_overrun_sync
	(
		.clk        (PCLK      ),
		.rst_n      (rst_p_n   ),
		.ASYNC_DATA (overrun_t ),
		.SYNC_DATA  (overrun_p )
	);

	FF_sync #(.DATA_W(1), .SYNC_DEPTH(SYNC_STAGES), .LVL_PULSE(0)) u_timeout_sync
	(
		.clk        (PCLK      ),
		.rst_n      (rst_p_n   ),
		.ASYNC_DATA (timeout_t ),
		.SYNC_DATA  (timeout_p )
	);

	//-----------------------------------------------------------------------------
	// Baud generator (uart_clk)
	//-----------------------------------------------------------------------------
	uart_baud_gen #(.UART_CLK_HZ(UART_CLK_HZ), .ACC_W(ACC_W)) u_baud_gen
	(
		.uart_clk (uart_clk ),
		.rst_u_n  (rst_u_n  ),
		.apply    (apply    ),
		.baud_idx (baud_idx ),
		.tx_ce    (tx_ce    ),
		.ce16     (ce16     )
	);

	//-----------------------------------------------------------------------------
	// Transmitter (uart_clk)
	//-----------------------------------------------------------------------------
	uart_transmitter u_transmitter
	(
		.uart_clk       (uart_clk       ),
		.rst_u_n        (rst_u_n        ),
		.frame_len      (frame_len      ),
		.parity         (parity         ),
		.stop           (stop           ),
		.tx_ce          (tx_ce          ),
		.tx_enable_q    (tx_enable_u    ),
		.cfg_req_u      (cfg_req_u      ),
		.flow_ctrl_en_q (flow_ctrl_en   ),
		.CTS_n          (CTS_n          ),
		.rts_n          (rts_n          ),
		.loopback       (loopback       ),
		.tx_empty       (tx_empty       ),
		.tx_rdata       (tx_rdata       ),
		.tx_pop         (tx_pop         ),
		.TX             (tx_line        ),
		.tx_idle        (tx_idle        ),
		.tx_active      (tx_active      ),
		.tx_frame_start (tx_frame_start ),
		.cts_active     (cts_active     )
	);

	//-----------------------------------------------------------------------------
	// Receiver (uart_clk)
	//-----------------------------------------------------------------------------
	uart_receiver u_receiver
	(
		.uart_clk       (uart_clk     ),
		.rst_u_n        (rst_u_n      ),
		.ce16           (ce16         ),
		.RX_IN          (RX           ),
		.tx_line        (tx_line      ),
		.loopback       (loopback     ),
		.frame_len      (frame_len    ),
		.parity_sel     (parity       ),
		.stop_sel       (stop         ),
		.rx_enable_q    (rx_enable_u  ),
		.flow_ctrl_en_q (flow_ctrl_en ),
		.rx_full        (rx_full      ),
		.rx_wlevel      (rx_wlevel    ),
		.rx_push        (rx_push      ),
		.rx_wdata       (rx_wdata     ),
		.overrun_t      (overrun_t    ),
		.timeout_t      (timeout_t    ),
		.rx_idle        (rx_idle      ),
		.RTS_n          (rts_n        ),
		.rts_active     (rts_active   )
	);

endmodule : apb_uart_top
