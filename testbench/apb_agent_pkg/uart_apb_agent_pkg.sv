`ifndef UART_APB_AGENT_PKG_SV
    `define UART_APB_AGENT_PKG_SV

    `include "uvm_macros.svh"
    `include "uart_base_agent_pkg.sv"

    package uart_apb_agent_pkg;
        import uvm_pkg::*;
        import uart_base_agent_pkg::*;

        `include "apb_item_base.sv"
        `include "apb_item_drv.sv"
        `include "apb_item_mon.sv"
        `include "apb_agent_config.sv"
        `include "apb_driver.sv"
        `include "apb_sequencer.sv"
        `include "apb_monitor.sv"
        `include "apb_simple_sequence.sv"
        `include "uart_config_sequence.sv"
        `include "uart_apb_agent.sv"

        `include "apb_adapter.sv"
    endpackage

`endif
