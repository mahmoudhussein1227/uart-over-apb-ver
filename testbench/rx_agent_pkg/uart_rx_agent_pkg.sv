`ifndef UART_RX_AGENT_PKG_SV
    `define UART_RX_AGENT_PKG_SV

    `include "uvm_macros.svh"
    `include "uart_base_agent_pkg.sv"
    `include "uart_rx_if.sv"
    `include "uart_reg_pkg.sv"

    package uart_rx_agent_pkg;
        import uvm_pkg::*;
        import uart_base_agent_pkg::*;
        import uart_reg_pkg::*;

        `include "uart_rx_item_base.sv"
        `include "uart_rx_item_drv.sv"
        `include "uart_rx_agent_config.sv"
        `include "uart_rx_driver.sv"
        `include "uart_rx_sequencer.sv"
        `include "uart_rx_simple_sequence.sv"
        `include "uart_rx_agent.sv"
    endpackage

`endif
