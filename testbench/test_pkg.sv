`ifndef TEST_PKG_SV
    `define TEST_PKG_SV

    `include "uvm_macros.svh"
    `include "env_pkg.sv"
    `include "uart_base_agent_pkg.sv"
    `include "uart_apb_agent_pkg.sv"
    `include "uart_tx_agent_pkg.sv"
    `include "uart_rx_agent_pkg.sv"
    package test_pkg;
        import uvm_pkg::*;
        import env_pkg::*;
        import uart_base_agent_pkg::*;
        import uart_apb_agent_pkg::*;
        import uart_tx_agent_pkg::*;
        import uart_rx_agent_pkg::*;
        `include "uart_test_base.sv"    
    endpackage

`endif