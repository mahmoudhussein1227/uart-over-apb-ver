`include "test_pkg.sv"
`include "uvm_macros.svh"
module testbench;
    import uvm_pkg::*;
    import test_pkg::*;
    logic pclk = 1'b0;
    logic uart_core_clk = 1'b0;
    logic uart_core_rst_n = 1'b0;
    logic apb_presetn = 1'b0;

    apb_if apb_intf (
        .pclk(pclk)
    );

    uart_tx_if uart_tx_intf (
        .uart_core_clk(uart_core_clk)
    );

    uart_rx_if uart_rx_intf (
        .uart_core_clk(uart_core_clk)
    );

    apb_uart_top #(
        .UART_CLK_HZ(50_000_000)
    ) dut (
        .PCLK(pclk),
        .PRESETn(apb_presetn),
        .PSELx(apb_intf.psel),
        .PENABLE(apb_intf.penable),
        .PWRITE(apb_intf.pwrite),
        .PADDR(apb_intf.paddr),
        .PWDATA(apb_intf.pwdata),
        .PSTRB(apb_intf.pstrb),
        .PPROT(apb_intf.pprot),
        .PRDATA(apb_intf.prdata),
        .PREADY(apb_intf.pready),
        .PSLVERR(apb_intf.pslverr),
        .uart_clk(uart_core_clk),
        .uart_rst_n(uart_core_rst_n),
        .RX(uart_rx_intf.rx),
        .Tx(uart_tx_intf.tx),
        .RTS_n(uart_rx_intf.rts_n),
        .CTS_n(uart_tx_intf.cts_n),
        .irq()
    );

    assign apb_intf.presetn = apb_presetn;
    assign uart_tx_intf.uart_rst_n = uart_core_rst_n;
    assign uart_rx_intf.uart_rst_n = uart_core_rst_n;
    assign uart_rx_intf.rx = 1'b1;
    assign uart_tx_intf.cts_n = 1'b1;

    initial begin
        repeat (4) @(posedge pclk);
        apb_presetn = 1'b1;
        uart_core_rst_n = 1'b1;
        
    end

    initial begin
        forever #40ns pclk = ~pclk;
    end

    initial begin
        forever #10ns uart_core_clk = ~uart_core_clk;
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