`ifndef UART_TX_AGENT_PKG_SV
    `define UART_TX_AGENT_PKG_SV

    `include "uvm_macros.svh"
    `include "uart_base_agent_pkg.sv"
    `include "uart_tx_if.sv"
    `include "uart_reg_pkg.sv"

    package uart_tx_agent_pkg;
        import uvm_pkg::*;
        import uart_base_agent_pkg::*;
        import uart_reg_pkg::*;

        `include "uart_tx_item_base.sv"
        `include "uart_tx_item_drv.sv"
        `include "uart_tx_item_mon.sv"
        `include "uart_tx_agent_config.sv"
        `include "uart_tx_driver.sv"
        `include "uart_tx_sequencer.sv"
        `include "uart_tx_monitor.sv"
        `include "uart_tx_simple_sequence.sv"
        `include "uart_tx_agent.sv"
    endpackage

`endif
