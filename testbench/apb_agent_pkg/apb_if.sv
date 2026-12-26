`ifndef APB_ADDR_W
    `define APB_ADDR_W 32
`endif

`ifndef APB_DATA_W
    `define APB_DATA_W 32
`endif

interface apb_if (
    input logic pclk
);

    logic                         presetn;
    logic                         psel;
    logic                         penable;
    logic                         pwrite;
    logic [`APB_ADDR_W-1:0]       paddr;
    logic [`APB_DATA_W-1:0]       pwdata;
    logic [(`APB_DATA_W/8)-1:0]   pstrb;
    logic [2:0]                   pprot;
    logic [`APB_DATA_W-1:0]       prdata;
    logic                         pready;
    logic                         pslverr;


endinterface : apb_if