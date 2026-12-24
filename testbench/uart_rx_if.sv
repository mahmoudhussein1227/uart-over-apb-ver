`ifndef UART_RX_IF_SV
    `define UART_RX_IF_SV

interface uart_rx_if (
    input logic uart_core_clk
);

    logic uart_rst_n;
    logic rx;
    logic rts_n;

endinterface : uart_rx_if

`endif
