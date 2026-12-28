//------------------------------------------------------------------------------
// Author      : Yousef Gamal
// Module Name : reset_sync
// Description :
//    - Reset synchronizer: combines PRESETn and uart_rst_n into one reset,
//      asserts rst_n_sync asynchronously, and releases it synchronously to
//      clk after SYNC_DEPTH clock cycles.
//------------------------------------------------------------------------------

module reset_sync #(parameter int unsigned SYNC_DEPTH = 2)
(
    input  wire logic clk        , // Destination clock
    input  wire logic PRESETn    , // APB reset (active low)
    input  wire logic uart_rst_n , // UART reset (active low)
    output wire logic rst_n_sync   // Synchronized reset (active low)
);

    //-----------------------------------------------------------------------------
    // internal signals
    //-----------------------------------------------------------------------------
    wire                 rst_all_n;
    reg [SYNC_DEPTH-1:0] rst_sync_reg;

    //-----------------------------------------------------------------------------
    // Reset Combination
    //-----------------------------------------------------------------------------
    assign rst_all_n = PRESETn & uart_rst_n;

    //-----------------------------------------------------------------------------
    // Synchronizer Chain
    //-----------------------------------------------------------------------------
    always_ff @(posedge clk or negedge rst_all_n)
        begin
            if (!rst_all_n)
                begin
                    rst_sync_reg <= '0;
                end
            else
                begin
                    rst_sync_reg <= {rst_sync_reg[SYNC_DEPTH-2:0], 1'b1};
                end
        end

    //-----------------------------------------------------------------------------
    // Output Assignment
    //-----------------------------------------------------------------------------
    assign rst_n_sync = rst_sync_reg[SYNC_DEPTH-1];

endmodule