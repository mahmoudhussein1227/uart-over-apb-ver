//------------------------------------------------------------------------------
// Author      : Yousef Gamal
// Module Name : apb_slave
// Description :
//    - APB slave front end of the UART register block.
//    - Registers the request in the ACCESS phase and answers in a RESP phase
//      after reg_wait wait states (1 to 15, from uart_reg_file).
//    - A push to trans_data (0x10) with the TX FIFO full is answered with an
//      error, or held in WAIT_SPACE until the FIFO has room.
//    - reg_commit is a one-cycle strobe, suppressed when the push is refused.
//------------------------------------------------------------------------------
module apb_slave import APB_UART_pkg::*;
#(	
	parameter logic       TX_FULL_ERR = 0               // Return error instead of waiting when the TX FIFO is full
)
(
	// Clock and reset
	input  wire logic                    PCLK        , // APB clock
	input  wire logic                    rst_p_n     , // Active-low synchronized reset

	// From APB master
	input  wire logic                    PSELx       , // Slave select
	input  wire logic                    PENABLE     , // APB ACCESS phase indicator
	input  wire logic                    PWRITE      , // Transfer direction: 1 = write, 0 = read
	input  wire logic [APB_ADDR_W-1:0]   PADDR       , // APB byte address
	input  wire logic [APB_DATA_W-1:0]   PWDATA      , // APB write data
	input  wire logic [APB_DATA_W/8-1:0] PSTRB       , // Write byte-lane strobes
	input  wire logic [2:0]              PPROT       , // Protection attributes (accepted but ignored)

	// From uart_reg_file
	input  wire logic [APB_DATA_W-1:0]   reg_rdata   , // Read data from register file
	input  wire logic                    reg_err     , // Register access error
	input  wire logic                    tx_enable_q , // TX enable status (PCLK domain)
	input  wire logic                    tx_full     , // TX FIFO full status
	input  wire logic                    cts_active  , // Flow control lets the transmitter run
	input  wire logic [3:0]              reg_wait    , // Register-access wait states (1 to 15)

	// To APB master (zero outside response phase & will asserted for one cycle during response phase)
	output wire logic [APB_DATA_W-1:0]   PRDATA      , // APB read data
	output wire logic                    PREADY      , // Transfer ready indicator
	output wire logic                    PSLVERR     , // Transfer error indicator

	// To uart_reg_file
	output wire logic                    reg_commit  , // One-cycle strobe to commit register action
	output      logic                    reg_we      , // Registered write enable/direction
	output      logic [APB_ADDR_W-1:0]   reg_addr    , // Registered APB address
	output      logic [APB_DATA_W-1:0]   reg_wdata   , // Registered write data
	output      logic [APB_DATA_W/8-1:0] reg_strb      // Registered byte strobes (all ones for reads)
);

	//-----------------------------------------------------------------------------
	// Local parameters
	//-----------------------------------------------------------------------------
	// Byte lanes that carry one TX word; all of them must be strobed for a push
	localparam int unsigned             WORD_LANES = (WORD_W + 7) / 8;
	localparam logic [APB_DATA_W/8-1:0] WORD_STRB  = (APB_DATA_W/8)'((1 << WORD_LANES) - 1);

	//-----------------------------------------------------------------------------
	// internal signals
	//-----------------------------------------------------------------------------
	wire              access_phase              ; // Access phase: PSELx and PENABLE are both high
	APB_state         current_state, next_state ; // APB slave FSM state

	logic [3:0]       wait_cnt                  ; // Wait states left in WAIT_CNT
	logic [3:0]       wait_load                 ; // WAIT_CNT start value
	logic             full_err_q                ; // TX push answered with an error because the FIFO is full

	wire              word_lanes_ok             ; // Every byte lane of the TX word is strobed
	wire              tx_push_req               ; // Bus request is a legal push to trans_data (0x10)
	wire              tx_blocked                ; // Flow control holds the transmitter
	wire              tx_full_hit               ; // Push request found the TX FIFO full
	wire              full_err_now              ; // Full FIFO answered with an error (no wait)
	wire              stall_now                 ; // Full FIFO answered with a wait (WAIT_SPACE)
	wire              wait_done                 ; // Last WAIT_CNT cycle

	//-----------------------------------------------------------------------------
	// Assignments
	//-----------------------------------------------------------------------------
	assign access_phase  = PSELx & PENABLE;

	// Decode of the bus request during ACCESS (the registered copy is not valid yet)
	assign word_lanes_ok = ((PSTRB & WORD_STRB) == WORD_STRB);
	assign tx_push_req   = PWRITE & (PADDR == ADDR_TRANS_DATA) & word_lanes_ok; // write to trans_data with all word lanes strobed
	assign tx_full_hit   = tx_push_req & tx_full;
    assign tx_blocked    = ~cts_active;
    assign full_err_now  = tx_full_hit & ((TX_FULL_ERR != 0) || ~tx_enable_q || tx_blocked);
    assign stall_now     = tx_full_hit & (TX_FULL_ERR == 0) & tx_enable_q & ~tx_blocked;

	// WAIT_CNT lasts (reg_wait - 1) cycles: the ACCESS cycle in IDLE is the first wait state
	always_comb
		begin
			if (reg_wait > 4'd2)
				begin
					wait_load = reg_wait - 4'd2;
				end
			else
				begin
					wait_load = 4'd0;
				end
		end

	assign wait_done     = (wait_cnt == '0);

	assign PREADY        = (current_state == APB_RESP);         // Ready is asserted for one cycle during the response phase
	assign PSLVERR       = PREADY & (reg_err || full_err_q);    // Error is asserted for one cycle during the response phase
	assign PRDATA        = (PREADY & !reg_we) ? reg_rdata : '0; // Read data is valid for one cycle during the response phase
	assign reg_commit    = PREADY & ~full_err_q;                // Commit pulse; suppressed when the push is refused (FIFO full)

	//-----------------------------------------------------------------------------
	// register request signals
	//-----------------------------------------------------------------------------
	always_ff @(posedge PCLK or negedge rst_p_n)
		begin
			if (!rst_p_n)
				begin
					reg_we    <= 1'b0;
					reg_addr  <= '0;
					reg_wdata <= '0;
					reg_strb  <= '0;
				end
			else if ((current_state == APB_IDLE) && access_phase)
				begin
					reg_we    <= PWRITE;
					reg_addr  <= PADDR;
					reg_wdata <= PWDATA;
					reg_strb  <= PWRITE ? PSTRB : {(APB_DATA_W/8){1'b1}}; // All byte lanes enabled for reads
				end
		end

	//-----------------------------------------------------------------------------
	// TX FIFO full error flag (decided in ACCESS, used in RESP)
	//-----------------------------------------------------------------------------
	always_ff @(posedge PCLK or negedge rst_p_n)
		begin
			if (!rst_p_n)
				begin
					full_err_q <= 1'b0;
				end
			else if ((current_state == APB_IDLE) && access_phase)
				begin
					full_err_q <= full_err_now;
				end
			else if ((current_state == APB_WAIT_SPACE) && tx_full && tx_blocked)
				begin
					full_err_q <= 1'b1;                       // blocked while waiting: give up with an error
				end
		end

	//-----------------------------------------------------------------------------
	// Wait-state counter
	//-----------------------------------------------------------------------------
	always_ff @(posedge PCLK or negedge rst_p_n)
		begin
			if (!rst_p_n)
				begin
					wait_cnt <= '0;
				end
			else if (current_state == APB_IDLE)
				begin
					wait_cnt <= wait_load;
				end
			else if ((current_state == APB_WAIT_CNT) && !wait_done)
				begin
					wait_cnt <= wait_cnt - 1'b1;
				end
		end

	//-----------------------------------------------------------------------------
	// APB slave state memory
	//-----------------------------------------------------------------------------
	always_ff @(posedge PCLK or negedge rst_p_n)
		begin
			if (!rst_p_n)
				begin
					current_state <= APB_IDLE;
				end
			else
				begin
					current_state <= next_state;
				end
		end

	//-----------------------------------------------------------------------------
	// APB slave next state logic
	//-----------------------------------------------------------------------------
	always_comb
		begin
			case (current_state)
				APB_IDLE       :
					begin
						if (access_phase)
							begin
								if (full_err_now)
                                    begin    
									    next_state = APB_RESP; // TX full error answers at once
                                    end
								else if (stall_now)
                                    begin    
									    next_state = APB_WAIT_SPACE; // Backpressure until the FIFO has space
                                    end
								else // here the request is not related to tx fifo (ADDR != 0x10) or push to tx fifo with space available
                                    begin    
                                        next_state = (reg_wait > 4'd1)? APB_WAIT_CNT : APB_RESP;
                                    end
							end
                        else 
                            begin
                                next_state = APB_IDLE;        
                            end    
					end

				APB_WAIT_CNT   : next_state = (wait_done)? APB_RESP : APB_WAIT_CNT;
				APB_WAIT_SPACE : next_state = (!tx_full || tx_blocked) ? APB_RESP : APB_WAIT_SPACE; 
				APB_RESP       : next_state = APB_IDLE;
				default        : next_state = APB_IDLE;
			endcase
		end

endmodule