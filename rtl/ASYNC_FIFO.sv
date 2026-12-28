//------------------------------------------------------------------------------
// Author      : Yousef Gamal
// Module Name : ASYNC_FIFO
// Description :
//    - Dual-clock FIFO, gray-coded pointers crossing through FF_sync
//        TX instance : IS_RX = 0, DATA_W = WORD_W
//        RX instance : IS_RX = 1, DATA_W = WORD_W + 2 ({frame_err, parity_err, word}); 
//    - Gray pointers are combinational (used by full / empty), 
//    => registered copy of each one is what goes through the synchronizer
//------------------------------------------------------------------------------

module ASYNC_FIFO
#(
	parameter int unsigned DATA_W      = 32 , // TX fifo -> WORD_W && RX fifo -> WORD_W + 2
	parameter int unsigned DEPTH       = 4  , // power of 2, 1 to 128
	parameter bit          IS_RX       = 1  , // 1: RX fifo (arrival pulse enabled)
	parameter int unsigned SYNC_STAGES = 2    // >= 2
)
(
	input  wire logic              wclk          , // Write clock
	input  wire logic              wrst_n        , // Write domain active low asynchronous reset
	input  wire logic [DATA_W-1:0] wr_data       , // Write data bus

	input  wire logic              rclk          , // Read clock
	input  wire logic              rrst_n        , // Read domain active low asynchronous reset
	output wire logic [DATA_W-1:0] rd_data       , // Read data bus (word at the read pointer)

	input  wire logic              push          , // Write request
	input  wire logic              pop           , // Read request

	output wire logic              full          , // Asserted when the FIFO is full (write domain)
	output wire logic              empty         , // Asserted when the FIFO is empty (read domain)
	output wire logic              wempty        , // Empty as seen from the write side
	output wire logic              rfull         , // Full as seen from the read side
	output wire logic [7:0]        wlevel        , // Number of entries seen from the write side
	output wire logic [7:0]        rlevel        , // Number of entries seen from the read side

	output wire logic              arrival       , // RX only: pulse when a new entry becomes visible in fifo
	output wire logic [DATA_W-1:0] arrival_data    // RX only: the entry that just arrived, valid with arrival
);

	//-----------------------------------------------------------------------------
	// local parameters
	//-----------------------------------------------------------------------------
	localparam int unsigned PTR_W  = $clog2(DEPTH) + 1;                 // address bits + wrap bit
	localparam int unsigned ADDR_W = (DEPTH > 1) ? $clog2(DEPTH) : 1;   // DEPTH = 1 -> single dummy address bit

	//-----------------------------------------------------------------------------
	// internal signals
	//-----------------------------------------------------------------------------
	logic [DATA_W-1 : 0] fifo_mem [0 : DEPTH-1];        // memory array

	logic [PTR_W-1  : 0] wptr_b       , rptr_b;         // binary pointers
	logic [PTR_W-1  : 0] wptr_G       , rptr_G;         // gray pointers (combinational)
	logic [PTR_W-1  : 0] wptr_G_reg   , rptr_G_reg;     // gray pointers (registered, sent to the synchronizers)
	logic [PTR_W-1  : 0] wptr_sync    , rptr_sync;      // synchronised gray pointers
	logic [PTR_W-1  : 0] wptr_sync_b  , rptr_sync_b;    // synchronised pointers converted back to binary

	logic [PTR_W-1  : 0] wcount       , rcount;         // entries seen from each side (modulo 2^PTR_W)

	logic [ADDR_W-1 : 0] waddr        , raddr;
	logic                wr_en        , rd_en;

	//-----------------------------------------------------------------------------
	// Pointer Synchronization
	//-----------------------------------------------------------------------------
	FF_sync #(.DATA_W(PTR_W), .SYNC_DEPTH(SYNC_STAGES), .LVL_PULSE(1'b1)) wr2rd_sync
	(
		.clk        (rclk),
		.rst_n      (rrst_n),
		.ASYNC_DATA (wptr_G_reg),
		.SYNC_DATA  (wptr_sync)
	);

	FF_sync #(.DATA_W(PTR_W), .SYNC_DEPTH(SYNC_STAGES), .LVL_PULSE(1'b1)) rd2wr_sync
	(
		.clk        (wclk),
		.rst_n      (wrst_n),
		.ASYNC_DATA (rptr_G_reg),
		.SYNC_DATA  (rptr_sync)
	);

    //-----------------------------------------------------------------------------
    // Gray to Binary (synchronised pointers)
    //-----------------------------------------------------------------------------
    generate
        for (genvar i = 0; i < PTR_W; i++) 
            begin : GEN_GRAY_TO_BIN
                assign wptr_sync_b[i] = ^(wptr_sync >> i);
                assign rptr_sync_b[i] = ^(rptr_sync >> i);
            end
    endgenerate

	//-----------------------------------------------------------------------------
	// Write Domain Logic
	//-----------------------------------------------------------------------------
	assign wptr_G = wptr_b ^ (wptr_b >> 1);
	assign wr_en  = push && !full;
	assign waddr  = wptr_b[ADDR_W-1 : 0];

	generate
		if (DEPTH == 1)
			begin : g_full_d1
				assign full = (wptr_G != rptr_sync);
			end
		else if (DEPTH == 2)
			begin : g_full_d2
				assign full = (wptr_G == ~rptr_sync);
			end
		else
			begin : g_full
				assign full = (wptr_G == {~rptr_sync[PTR_W-1 : PTR_W-2], rptr_sync[PTR_W-3 : 0]});
			end
	endgenerate


	always_ff @(posedge wclk or negedge wrst_n)
		begin
			if (!wrst_n)
				begin
					wptr_b     <= '0;
					wptr_G_reg <= '0;
				end
			else
				begin
					if (wr_en)
						begin
							fifo_mem[waddr] <= wr_data;
                            wptr_b          <= wptr_b + 1'b1;
						end
					wptr_G_reg <= wptr_G;
				end
		end

	// Calculate write-side FIFO occupancy and empty status.	
	// Subtract at PTR_W first so it wraps correctly
	assign wcount   = wptr_b - rptr_sync_b;  // Number of words currently in the FIFO
	assign wlevel   = 8'(wcount);            // Write-side FIFO occupancy
	assign wempty   = (wcount == '0);        // FIFO empty flag

	//-----------------------------------------------------------------------------
	// Read Domain Logic
	//-----------------------------------------------------------------------------
	assign rptr_G  = rptr_b ^ (rptr_b >> 1);
	assign empty   = (rptr_G == wptr_sync);

	assign rd_en   = pop && !empty;
	assign raddr   = rptr_b[ADDR_W-1 : 0];
	assign rd_data = fifo_mem[raddr];

	always_ff @(posedge rclk or negedge rrst_n)
		begin
			if (!rrst_n)
				begin
					rptr_b     <= '0;
					rptr_G_reg <= '0;
				end
			else
				begin
					if (rd_en)
						begin
							rptr_b <= rptr_b + 1'b1;
						end
					rptr_G_reg <= rptr_G;
				end
		end

	// read side level: synchronised write pointer (older) minus local binary pointer
	// Subtract at PTR_W first so it wraps correctly
	assign rcount   = wptr_sync_b - rptr_b;
	assign rlevel   = 8'(rcount);
	assign rfull    = (rcount == PTR_W'(DEPTH));

	//-----------------------------------------------------------------------------
	// RX arrival port: one pulse when the synchronised write pointer changes,
	// with the whole newest entry (arrival_data) that just became visible
	//-----------------------------------------------------------------------------
	generate
        if (IS_RX)
            begin : g_arrival
                logic [PTR_W-1  : 0] wptr_sync_d;
                logic [ADDR_W-1 : 0] new_addr;

                always_ff @(posedge rclk or negedge rrst_n)
                    begin
                        if (!rrst_n)
                            begin
                                wptr_sync_d <= '0;
                            end
                        else
                            begin
                                wptr_sync_d <= wptr_sync;
                            end
                    end

                // the new entry is the one written just before the pointer changed
                assign arrival       = (wptr_sync != wptr_sync_d);
                assign new_addr      = ADDR_W'(wptr_sync_b - 1'b1);
                assign arrival_data  = fifo_mem[new_addr];
            end
        else
            begin : g_no_arrival
                assign arrival       = 1'b0;
                assign arrival_data  = '0;
            end
    endgenerate

endmodule
