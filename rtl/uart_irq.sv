//------------------------------------------------------------------------------
// Author      : Yousef Gamal
// Module Name : uart_irq
// Description :
//    - Pending-interrupt status register (PCLK domain) with W1C clear.
//    - An event pulse (irq_set) wins over a clear (irq_clr) in the same cycle.
//    - irq is the registered OR of the pending bits that are enabled.
//------------------------------------------------------------------------------
module uart_irq import APB_UART_pkg::*;
(
	input  wire logic        PCLK          , // PCLK domain clock
	input  wire logic        rst_p_n       , // Active-low PCLK reset
	input  wire logic [2:0]  irq_set       , // Interrupt event pulses
	input  wire logic [2:0]  irq_clr       , // W1C clear mask
	input  wire logic [2:0]  irq_enable_q  , // Interrupt enable mask

	output      logic [2:0]  irq_status_q  , // Pending interrupt bits
	output      logic        irq             // Registered interrupt output
);

	//-----------------------------------------------------------------------------
	// internal signals
	//-----------------------------------------------------------------------------
	logic [2:0] irq_status_next ;  // Next state of irq_status_q

	//-----------------------------------------------------------------------------
	// Interrupt status register
	//-----------------------------------------------------------------------------
	always_ff @(posedge PCLK or negedge rst_p_n)
		begin
			if (!rst_p_n)
				begin
					irq_status_q <= 3'b0;
				end
			else
				begin
					irq_status_q <= irq_status_next;
				end
		end

	//-----------------------------------------------------------------------------
	// Next state logic for irq_status_q
	//-----------------------------------------------------------------------------
	assign irq_status_next = (irq_status_q & ~irq_clr) | irq_set;  // W1C clear, set wins over clear for the same cycle

	//-----------------------------------------------------------------------------
	// Registered interrupt output
	//-----------------------------------------------------------------------------
	always_ff @(posedge PCLK or negedge rst_p_n)
		begin
			if (!rst_p_n)
				begin
					irq <= 1'b0;
				end
			else
				begin
					irq <= |(irq_status_next & irq_enable_q);
				end
		end

endmodule