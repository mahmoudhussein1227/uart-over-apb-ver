//------------------------------------------------------------------------------
// Author      : Yousef Gamal
// Module Name : APB_UART_pkg
// Description :
//    - Shared parameters, enumerations and logic levels of the APB UART.
//------------------------------------------------------------------------------
package APB_UART_pkg;

	//------------------------------------------------------------------------------
	// Parameters
	//------------------------------------------------------------------------------
	parameter int unsigned APB_DATA_WIDTH   = 32                  ;

	// Word assembled by the receiver (frames per word = floor(WORD_W / data bits))
	parameter int unsigned WORD_W           = APB_DATA_WIDTH      ;

	// TX FIFO configuration
	parameter int unsigned TX_FIFO_D        = 4                   ;
	parameter int unsigned TX_FIFO_W        = APB_DATA_WIDTH      ;

	// RX FIFO configuration
	parameter int unsigned RX_FIFO_D        = 4                   ;
	parameter int unsigned RX_FIFO_W        = WORD_W + 2          ;  // 2 extra bits for {frame_err, parity_err}

	// RX flow control / timeout
	parameter int unsigned RTS_LEVEL        = RX_FIFO_D - 1       ;  // FIFO level that deasserts RTS_n (1 .. RX_FIFO_D)
	parameter int unsigned RX_IDLE_TIMEOUT  = 0                   ;  // Bit times to wait for the next start inside a word (0 = off, else >= 2)

	// UART baud generation configuration
	parameter int unsigned OVERSAMPLE       = 16                  ;  // Ticks per bit (even and >= 8)
	parameter int unsigned NUM_BAUD         = 8                   ;

	// UART frame configuration
	parameter int unsigned MIN_DATA_BITS    = 5                   ;
	parameter int unsigned MAX_DATA_BITS    = 8                   ;

	// Reset values of feature_config (0x2C); software changes them at run time
	parameter logic       HAS_LOOPBACK_RST  = 1'b1        ;  // Allows internal TX to RX loopback (control bit 2)
	parameter logic       HAS_FLOW_CTRL_RST = 1'b1        ;  // Allows RTS_n / CTS_n flow control (control bit 3)
	parameter logic [3:0] REG_WAIT_RST      = 4'd1        ;  // Register-access wait states, 1 to 15

	// UART logic levels
	parameter bit          STOP_BIT         = 1'b1                ;
	parameter bit          START_BIT        = 1'b0                ;

	// Reset config: 9600 baud, 8 bits, no parity, 1 stop, TX and RX enabled
	// {flow_ctrl_en, loopback, rx_enable, tx_enable, stop, parity[1:0], frame_len[3:0], baud_idx}
	parameter logic [13:0] RESET_BUNDLE     = {1'b0, 1'b0, 1'b1, 1'b1, 1'b0, 2'b00, 4'd8, 3'd1};

	parameter int unsigned RST_SYNC_DEPTH   = 2                   ;  // Number of flip-flops to synchronize the reset signal

	parameter int unsigned APB_ADDR_W       = 32                  ;  // Address width of the APB interface
	parameter int unsigned APB_DATA_W       = APB_DATA_WIDTH      ;  // Data width of the APB interface (single source: APB_DATA_WIDTH)

	//------------------------------------------------------------------------------
	// Enumerations
	//------------------------------------------------------------------------------

	// Supported baud-rate indices
	typedef enum bit [$clog2(NUM_BAUD)-1:0]
	{
		B_4800   = 3'd0,
		B_9600   = 3'd1,
		B_14400  = 3'd2,
		B_19200  = 3'd3,
		B_38400  = 3'd4,
		B_57600  = 3'd5,
		B_115200 = 3'd6,
		B_128000 = 3'd7
	} BAUD_IDX;

	// Transmitter FSM states
	typedef enum logic [2:0]
	{
		TX_IDLE,
		TX_START,
		TX_DATA,
		TX_PARITY,
		TX_STOP1,
		TX_STOP2
	} TX_state;

	// Receiver FSM states
	typedef enum logic [2:0]
	{
		RX_IDLE,
		RX_START,
		RX_DATA,
		RX_PARITY,
		RX_STOP1,
		RX_STOP2,
		RX_DONE
	} RX_state;

	// UART data-frame length
	typedef enum logic [3:0]
	{
		BITS_8 = 4'b1000,
		BITS_7 = 4'b0111,
		BITS_6 = 4'b0110,
		BITS_5 = 4'b0101
	} FRAME_LEN_t;

	// Parity configuration
	typedef enum logic [1:0]
	{
		NO_PARITY   = 2'b00,
		PARITY_OFF  = 2'b01,
		ODD_PARITY  = 2'b10,
		EVEN_PARITY = 2'b11
	} PARITY_t;

	// Stop-bit configuration
	typedef enum logic
	{
		ONE_STOP = 1'b0,
		TWO_STOP = 1'b1
	} STOP_t;

	// Bit positions of irq_enable / irq_status (0x20, 0x24)
	typedef enum int unsigned
	{
		IRQ_TX_EMPTY = 0,     // TX becomes empty and the transmitter becomes idle (tx_busy falls)
		IRQ_RX_VALID = 1,     // A new word enters the RX FIFO
		IRQ_ERROR    = 2      // Frame error, parity error, or overrun occurs
	} IRQ_IDX_t;

	// APB slave FSM
	typedef enum logic [1:0]
	{
		APB_IDLE,
		APB_WAIT_CNT,
		APB_RESP,
		APB_WAIT_SPACE
	} APB_state;

	// Register addresses of uart_reg_file (full byte address is compared)
	typedef enum logic [APB_ADDR_W-1:0]
	{
		ADDR_BAUD_CONFIG      = 'h00,  // RW  [16:0]  | baud rate in bit/s
		ADDR_FRAME_CONFIG     = 'h04,  // RW  [3:0]   | data bits per frame
		ADDR_PARITY_CONFIG    = 'h08,  // RW  [1:0]   | 00 off, 10 odd, 11 even
		ADDR_STOP_BITS_CONFIG = 'h0C,  // RW  [0]     | 0 = one stop, 1 = two
		ADDR_TRANS_DATA       = 'h10,  // WO          | Write pushes TX FIFO
		ADDR_RECV_DATA        = 'h14,  // RO          | Read pops RX FIFO
		ADDR_STATUS           = 'h18,  // RO + W1C    | Status and error flags
		ADDR_CONTROL          = 'h1C,  // RW  [3:0]   | TX/RX enable, loopback, flow control
		ADDR_IRQ_ENABLE       = 'h20,  // RW  [2:0]   | TX empty, RX valid, error
		ADDR_IRQ_STATUS       = 'h24,  // RO + W1C    | Interrupt status
		ADDR_FIFO_LEVEL       = 'h28,  // RO  [31:0]  | TX / RX level and depth (configuration group)
		ADDR_FEATURE_CFG      = 'h2C   // RW  [7:0]   | reg_wait [7:4], flow [2], loopback [0]
	} reg_addr_e;

	// Bit positions of status (0x18)
	typedef enum int unsigned
	{
		ST_TX_BUSY     =  0,  // TX FIFO not empty or transmitter active
		ST_TX_FULL     =  1,  // TX FIFO full
		ST_RX_VALID    =  2,  // RX FIFO not empty
		ST_RX_FULL     =  3,  // RX FIFO full
		ST_OVERRUN     =  4,  // W1C
		ST_FRAME_ERR   =  5,  // W1C
		ST_PARITY_ERR  =  6,  // W1C
		ST_CFG_PENDING =  7,  // Configuration still crossing
		ST_CTS_ACTIVE  =  8,  // Clear to send
		ST_RTS_ACTIVE  =  9   // Request to send
	} status_bit_e;

	// Bit positions of control (0x1C)
	typedef enum int unsigned
	{
		CTRL_TX_EN     =  0,  // Transmitter enable
		CTRL_RX_EN     =  1,  // Receiver enable
		CTRL_LOOPBACK  =  2,  // Internal loopback
		CTRL_FLOW_CTRL =  3   // RTS_n / CTS_n flow control
	} control_bit_e;

	// Bit positions of feature_config (0x2C), bit 1 is reserved
	typedef enum int unsigned
	{
		FEAT_LOOPBACK     =  0,  // Loopback allowed
		FEAT_FLOW_CTRL    =  2,  // Flow control allowed
		FEAT_REG_WAIT_LSB =  4   // reg_wait [7:4]
	} feature_bit_e;

	// Bit positions of fifo_level (0x28)
	typedef enum int unsigned
	{
		LVL_TX_LSB =  0,  // TX level [7:0]
		LVL_RX_LSB =  8,  // RX level [15:8]
		LVL_TX_DEPTH_LSB = 16,  // TX_FIFO_DEPTH [23:16]
		LVL_RX_DEPTH_LSB = 24   // RX_FIFO_DEPTH [31:24]
	} fifo_level_bit_e;

	// Bit positions of the configuration bundle
	typedef enum int unsigned
	{
		BDL_BAUD_LSB   =  0,  // baud_idx [2:0]
		BDL_FRAME_LSB  =  3,  // frame_len [6:3]
		BDL_PARITY_LSB =  7,  // parity [8:7]
		BDL_STOP       =  9,  // stop bits
		BDL_TX_EN      = 10,  // tx_enable
		BDL_RX_EN      = 11,  // rx_enable
		BDL_LOOPBACK   = 12,  // loopback
		BDL_FLOW_CTRL  = 13   // flow_ctrl_en
	} bundle_bit_e;

	// Bit positions of parity_config (0x08)
	typedef enum int unsigned
	{
		PAR_EVEN_BIT =  0,  // 1 = even, 0 = odd
		PAR_EN_BIT   =  1   // Parity enabled
	} parity_bit_e;

	// Error flags stored above the word in an RX FIFO entry
	typedef enum int unsigned
	{
		FLAG_PARITY =  0,  // Parity error
		FLAG_FRAME  =  1   // Framing error
	} rx_flag_e;

endpackage : APB_UART_pkg