//------------------------------------------------------------------------------
// Author      : Yousef Gamal
// Module Name : FF_sync
// Description :
//    - Multi-bit, per-bit N-stage flip-flop synchronizer.
//    - LVL_PULSE = 1 : level signal, output is the last stage.
//    - LVL_PULSE = 0 : toggle signal, output is a one-clock edge-detect pulse.
//    - RST_VAL: reset value of every stage (default 0).
//------------------------------------------------------------------------------
`timescale 1ns/1ps

module FF_sync
#(
	parameter int unsigned       DATA_W     = 8    , // Width of the synchronised bus
	parameter int unsigned       SYNC_DEPTH = 2    , // Number of synchronizer stages (>= 2)
	parameter int unsigned       LVL_PULSE  = 0    , // 0: pulse-signal, 1: level-signal
	parameter logic [DATA_W-1:0] RST_VAL    = '0     // Reset value of the synchronizer chain (per bit)
)
(
	input  wire logic              clk        , // Destination domain clock
	input  wire logic              rst_n      , // Destination domain active-low asynchronous reset
	input  wire logic [DATA_W-1:0] ASYNC_DATA , // Data coming from the source domain
	output wire logic [DATA_W-1:0] SYNC_DATA    // Data synchronised to clk
);

	//-----------------------------------------------------------------------------
	// internal signals
	//-----------------------------------------------------------------------------
	genvar             b                ;
	logic [DATA_W-1:0] final_output     ;  // Final output of the synchronizer chain

	/* One SYNC_DEPTH-bit shift register per data bit */
	(* ASYNC_REG = "TRUE" *) logic [SYNC_DEPTH-1 : 0] sync_reg [DATA_W-1 : 0];

	//-----------------------------------------------------------------------------
	// Elaboration checks
	//-----------------------------------------------------------------------------
	generate
		if (!LVL_PULSE && (DATA_W != 1))
			begin : g_chk_width
				$error("[FF_sync] Pulse signals must be of width 1");
			end
		if (SYNC_DEPTH < 2)
			begin : g_chk_depth
				$error("[FF_sync] SYNC_DEPTH (%0d) must be >= 2", SYNC_DEPTH);
			end
	endgenerate

	//-----------------------------------------------------------------------------
	// Synchronizer Chains
	//-----------------------------------------------------------------------------
	generate
		for (b = 0; b < DATA_W; b = b + 1)
			begin : g_sync
				always_ff @(posedge clk or negedge rst_n)
					begin
						if (!rst_n)
							begin
								sync_reg[b] <= {SYNC_DEPTH{RST_VAL[b]}};
							end
						else
							begin
								sync_reg[b] <= {sync_reg[b][SYNC_DEPTH-2 : 0], ASYNC_DATA[b]};
							end
					end

				assign final_output[b] = sync_reg[b][SYNC_DEPTH-1];
			end
	endgenerate

	//-----------------------------------------------------------------------------
	// Output Assignment
	//-----------------------------------------------------------------------------
	generate
		if (LVL_PULSE)
			begin : g_level
				assign SYNC_DATA = final_output;
			end
		else
			begin : g_pulse
				logic [DATA_W-1:0] final_output_reg;  // Previous value of the last stage (edge detect)

				always_ff @(posedge clk or negedge rst_n)
					begin
						if (!rst_n)
							begin
								final_output_reg <= RST_VAL;
							end
						else
							begin
								final_output_reg <= final_output;
							end
					end

				assign SYNC_DATA = final_output ^ final_output_reg;
			end
	endgenerate

endmodule
