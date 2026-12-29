`ifndef UART_BASE_AGENT_PKG_SV
    `define UART_BASE_AGENT_PKG_SV

    `include "uvm_macros.svh"
    `include "apb_if.sv"
    `include "uart_reg_pkg.sv"

    package uart_base_agent_pkg;
        import uvm_pkg::*;
        import uart_reg_pkg::*;

        `include "uart_types.sv"
        `include "uart_config_object.sv"
        `include "uart_agent_config.sv"
        `include "uart_sequencer.sv"
        `include "uart_driver.sv"
        `include "uart_monitor.sv"
        `include "uart_agent.sv"
    endpackage

`endif
