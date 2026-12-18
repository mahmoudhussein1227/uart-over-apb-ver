`ifndef UART_AGENT_PKG_SV
    `define UART_AGENT_PKG_SV

    `include "uvm_macros.svh"
    `include "apb_if.sv"
    package uart_agent_pkg;
        import uvm_pkg::*;
        // agent config component class
        `include "uart_agent_config.sv"
        // apb_agent_config component class
        `include "apb_agent_config.sv"
        // agent base class
        `include "uart_agent.sv"
        // apb agent class
        `include "uart_apb_agent.sv"
    endpackage

`endif