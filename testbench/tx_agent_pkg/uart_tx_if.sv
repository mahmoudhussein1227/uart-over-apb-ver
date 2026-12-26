`ifndef UART_TX_IF_SV
    `define UART_TX_IF_SV

interface uart_tx_if (
    input logic uart_core_clk
);

    logic uart_rst_n;
    logic tx;
    logic cts_n;

endinterface : uart_tx_if

`endif
