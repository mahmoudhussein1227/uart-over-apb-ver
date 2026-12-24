`include "test_pkg.sv"
`include "uvm_macros.svh"
module testbench;
    import uvm_pkg::*;
    import test_pkg::*;
    logic pclk = 1'b0;
    logic uart_core_clk = 1'b0;
    logic uart_core_rst_n = 1'b0;

    apb_if apb_intf (
        .pclk(pclk)
    );

    uart_tx_if uart_tx_intf (
        .uart_core_clk(uart_core_clk)
    );

    uart_rx_if uart_rx_intf (
        .uart_core_clk(uart_core_clk)
    );

    assign uart_tx_intf.uart_rst_n = uart_core_rst_n;
    assign uart_rx_intf.uart_rst_n = uart_core_rst_n;

    initial begin
        forever #500ns pclk = ~pclk;
    end

    initial begin
        forever #125ns uart_core_clk = ~uart_core_clk;
    end

    
    initial begin
        uvm_resource_db#(virtual apb_if)::set(
            "ANY::*",
            "apb_vif",
            apb_intf
        );

        uvm_resource_db#(virtual uart_tx_if)::set(
            "ANY::*",
            "uart_tx_vif",
            uart_tx_intf
        );

        uvm_resource_db#(virtual uart_rx_if)::set(
            "ANY::*",
            "uart_rx_vif",
            uart_rx_intf
        );

        run_test();
    end
endmodule