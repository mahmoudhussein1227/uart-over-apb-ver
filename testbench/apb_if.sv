interface apb_if #(
    parameter int apb_addr_w = 32,
    parameter int apb_data_w = 32
) (
    input logic pclk
);

    logic                         presetn;
    logic                         pselx;
    logic                         penable;
    logic                         pwrite;
    logic [apb_addr_w-1:0]        paddr;
    logic [apb_data_w-1:0]        pwdata;
    logic [(apb_data_w/8)-1:0]    pstrb;
    logic [2:0]                   pprot;
    logic [apb_data_w-1:0]        prdata;
    logic                         pready;
    logic                         pslverr;

    modport master (
        input  pclk,
        output presetn,
        output pselx,
        output penable,
        output pwrite,
        output paddr,
        output pwdata,
        output pstrb,
        output pprot,
        input  prdata,
        input  pready,
        input  pslverr
    );

    modport slave (
        input  pclk,
        input  presetn,
        input  pselx,
        input  penable,
        input  pwrite,
        input  paddr,
        input  pwdata,
        input  pstrb,
        input  pprot,
        output prdata,
        output pready,
        output pslverr
    );

endinterface : apb_if