//------------------------------------------------------------------------------
// Author      : Yousef Gamal
// Module Name : uart_baud_gen
// Description :
//    - Phase-accumulator (NCO) baud generator.
//    - ce16  : OVERSAMPLE clock enables per bit time (to rx unit).
//    - tx_ce : one clock enable per bit time, same cycle as the last ce16 of
//              the bit (to tx unit).
//    - inc = round(baud * OVERSAMPLE * 2^ACC_W / UART_CLK_HZ), computed at
//      elaboration.
//    - For the defaults (50 MHz, 16x, 24 bit) all baud-rate errors are below
//      0.01%. The 1% bit-time accuracy requirement is satisfied.
//------------------------------------------------------------------------------

module uart_baud_gen import APB_UART_pkg::*;
#(
	parameter int unsigned UART_CLK_HZ = 50_000_000,
	parameter int unsigned ACC_W       = 24
)
(
	input  wire logic                         uart_clk , // UART clock
	input  wire logic                         rst_u_n  , // Active low asynchronous reset
	input  wire logic                         apply    , // Restart accumulator and counter
	input  wire logic [$clog2(NUM_BAUD)-1:0]  baud_idx , // Selected baud rate index
	output      logic                         tx_ce    , // For tx unit (one enable per bit)
	output      logic                         ce16       // For rx unit (OVERSAMPLE enables per bit)
);

	//-----------------------------------------------------------------------------
	// Elaboration check : uart_clk >= 8 x OVERSAMPLE x highest baud
	//-----------------------------------------------------------------------------
	generate
		if (UART_CLK_HZ < 8 * OVERSAMPLE * 128000)
			begin : g_clk_check
				$error("uart_clk too slow for OVERSAMPLE x 128000 baud");
			end
	endgenerate

	//-----------------------------------------------------------------------------
	// inc constants (elaboration only, no hardware)
	// inc = round(baud * OVERSAMPLE * 2^ACC_W / UART_CLK_HZ)
	//-----------------------------------------------------------------------------
	localparam longint unsigned K    = longint'(OVERSAMPLE) << ACC_W; // OVERSAMPLE * 2^ACC_W
	localparam longint unsigned HALF = UART_CLK_HZ / 2;               // for rounding

	localparam logic [ACC_W-1:0] INC_4800   = ACC_W'((4800   * K + HALF) / UART_CLK_HZ);
	localparam logic [ACC_W-1:0] INC_9600   = ACC_W'((9600   * K + HALF) / UART_CLK_HZ);
	localparam logic [ACC_W-1:0] INC_14400  = ACC_W'((14400  * K + HALF) / UART_CLK_HZ);
	localparam logic [ACC_W-1:0] INC_19200  = ACC_W'((19200  * K + HALF) / UART_CLK_HZ);
	localparam logic [ACC_W-1:0] INC_38400  = ACC_W'((38400  * K + HALF) / UART_CLK_HZ);
	localparam logic [ACC_W-1:0] INC_57600  = ACC_W'((57600  * K + HALF) / UART_CLK_HZ);
	localparam logic [ACC_W-1:0] INC_115200 = ACC_W'((115200 * K + HALF) / UART_CLK_HZ);
	localparam logic [ACC_W-1:0] INC_128000 = ACC_W'((128000 * K + HALF) / UART_CLK_HZ);

	localparam logic [$clog2(OVERSAMPLE)-1:0] LAST_CNT = OVERSAMPLE - 1;

	//-----------------------------------------------------------------------------
	// internal signals
	//-----------------------------------------------------------------------------
	logic [ACC_W-1:0]              inc;      // Increment added every cycle, selected by baud_idx
	logic [ACC_W-1:0]              NCO;      // The accumulator
	logic [ACC_W  :0]              nco_sum;  // {carry, sum}
	logic [$clog2(OVERSAMPLE)-1:0] ce16_cnt; // Counts ce16 to assert tx_ce at the last one of each bit

	//-----------------------------------------------------------------------------
	// inc mux
	//-----------------------------------------------------------------------------
	always_comb
		begin
			case (baud_idx)
				B_4800   : inc = INC_4800;
				B_9600   : inc = INC_9600;
				B_14400  : inc = INC_14400;
				B_19200  : inc = INC_19200;
				B_38400  : inc = INC_38400;
				B_57600  : inc = INC_57600;
				B_115200 : inc = INC_115200;
				B_128000 : inc = INC_128000;
				default  : inc = INC_9600;   // Unknown index uses 9600 timing
			endcase
		end

	//-----------------------------------------------------------------------------
	// Accumulator (carry out = ce16) and tx_ce counter
	//-----------------------------------------------------------------------------
	assign nco_sum = {1'b0, NCO} + {1'b0, inc};
	assign tx_ce   = ce16 && (ce16_cnt == LAST_CNT);

	always_ff @(posedge uart_clk or negedge rst_u_n)
		begin
			if (!rst_u_n)
				begin
					NCO      <= '0;
					ce16_cnt <= '0;
					ce16     <= 1'b0;
				end
            else if (apply) 
                begin        
					NCO      <= '0;
					ce16_cnt <= '0;
					ce16     <= 1'b0;
                end    
			else
				begin
					NCO  <= nco_sum[ACC_W-1:0];
					ce16 <= nco_sum[ACC_W];

					if (nco_sum[ACC_W])
						begin
							if (ce16_cnt == LAST_CNT)
								begin
									ce16_cnt <= '0;
								end
							else
								begin
									ce16_cnt <= ce16_cnt + 1'b1;
								end
						end
				end
		end
endmodule