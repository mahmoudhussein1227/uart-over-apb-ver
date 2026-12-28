//-----------------------------------------------------------------------------------------------------------------
// Author      : Yousef Gamal
// Module Name : cdc_cfg_sync
// Description :
//    - Transfers the 14-bit UART configuration bundle from PCLK to uart_clk
//      with a toggle-based request/acknowledge handshake (no torn config).
//    - The new bundle is applied only when both tx_idle and rx_idle are 1.
//    - cfg_req_u blocks new TX starts while a request is waiting.
//    - apply is level-based: cfg_req_u && engines_idle. It is a one-cycle
//      pulse by construction, because ack_tgl clears cfg_req_u on the next
//      clock.
//    - Bundle layout:
//        {flow_ctrl_en, loopback, rx_enable, tx_enable, stop, parity[1:0], frame_len[3:0], baud_idx[2:0]}
//          [13]          [12]       [11]       [10]     [9]     [8:7]         [6:3]          [2:0]
//-----------------------------------------------------------------------------------------------------------------

module cdc_cfg_sync import APB_UART_pkg::*;
#(parameter int unsigned SYNC_STAGES = 2)
(
	input  wire logic        PCLK          , // PCLK domain clock
	input  wire logic        uart_clk      , // UART domain clock
	input  wire logic        rst_p_n       , // Active-low PCLK reset
	input  wire logic        rst_u_n       , // Active-low UART reset

	// UART engine status (uart_clk domain)
	input  wire logic        tx_idle       , // Transmitter is idle
	input  wire logic        rx_idle       , // Receiver is idle

	// Configuration request (PCLK domain)
	input  wire logic        cfg_load      , // One-cycle new configuration request pulse
	input  wire logic [13:0] bundle_p      , // Shadow configuration bundle (held stable until ack)

	// Configuration outputs (uart_clk domain)
	output wire logic        apply         , // One-cycle configuration apply pulse
	output wire logic        cfg_req_u     , // Request waiting to be applied (blocks new TX starts)
	output      logic [13:0] bundle_u      , // Applied configuration bundle

	// Status (PCLK domain)
	output wire logic        cfg_pending_q   // Request not yet acknowledged
);

	//-----------------------------------------------------------------------------
	// internal signals
	//-----------------------------------------------------------------------------
	logic req_tgl            ; // Request toggle (PCLK)
	wire  req_s              ; // Request toggle synchronized to uart_clk

	logic ack_tgl            ; // Acknowledge toggle (uart_clk)
	wire  ack_sync           ; // Acknowledge toggle synchronized to PCLK

	logic engines_idle       ; // Both engines are idle (uart_clk domain)

	//-----------------------------------------------------------------------------
	// Status / handshake conditions
	//-----------------------------------------------------------------------------
	assign cfg_req_u         = req_s   ^ ack_tgl;                    /* UART view : request waiting to be applied */
	assign cfg_pending_q     = req_tgl ^ ack_sync;                   /* PCLK view : request not acknowledged yet */

	assign engines_idle      = tx_idle && rx_idle;                   /* Both engines are idle (uart_clk domain) */
	assign apply             = cfg_req_u && engines_idle;            /* One cycle: the ack clears cfg_req_u */

	//-----------------------------------------------------------------------------
	// Synchronize request toggle to uart_clk domain
	//-----------------------------------------------------------------------------
	FF_sync #(.DATA_W(1), .SYNC_DEPTH(SYNC_STAGES), .LVL_PULSE(1)) req_FF_sync
	(
		.clk        (uart_clk ),
		.rst_n      (rst_u_n  ),
		.ASYNC_DATA (req_tgl  ),
		.SYNC_DATA  (req_s    )
	);

	//-----------------------------------------------------------------------------
	// Synchronize acknowledge toggle to PCLK domain
	//-----------------------------------------------------------------------------
	FF_sync #(.DATA_W(1), .SYNC_DEPTH(SYNC_STAGES), .LVL_PULSE(1)) ack_FF_sync
	(
		.clk        (PCLK     ),
		.rst_n      (rst_p_n  ),
		.ASYNC_DATA (ack_tgl  ),
		.SYNC_DATA  (ack_sync )
	);

	//-----------------------------------------------------------------------------
	// Request toggle generation (PCLK domain)
	// Only one outstanding request: a new cfg_load is ignored while pending.
	//-----------------------------------------------------------------------------
	always_ff @(posedge PCLK or negedge rst_p_n)
		begin
			if (!rst_p_n)
				begin
					req_tgl <= 1'b0;
				end
			else if (cfg_load && !cfg_pending_q)
				begin
					req_tgl <= ~req_tgl;
				end
		end

	//-----------------------------------------------------------------------------
	// Apply: load the bundle and acknowledge (uart_clk domain)
	//-----------------------------------------------------------------------------
	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					ack_tgl  <= 1'b0;
					bundle_u <= RESET_BUNDLE;
				end
			else if (apply)
				begin
					ack_tgl  <= req_s;                               /* ack matches the request that was applied */
					bundle_u <= bundle_p;                            /* stable: held until the ack returns */
				end
		end

endmodule