`ifndef ENV_PKG_SV
    `define ENV_PKG_SV

    `include "uvm_macros.svh"
    `include "uart_base_agent_pkg.sv"
    `include "uart_apb_agent_pkg.sv"
    `include "uart_tx_agent_pkg.sv"
    `include "uart_rx_agent_pkg.sv"
    `include "uart_reg_pkg.sv"
    package env_pkg;
        import uvm_pkg::*;
        import uart_base_agent_pkg::*;
        import uart_apb_agent_pkg::*;
        import uart_tx_agent_pkg::*;
        import uart_rx_agent_pkg::*;
        import uart_reg_pkg::*;
        `include "uart_model.sv"
        `include "uart_reg_predictor.sv"
        `include "uart_env.sv"

    endpackage


`endif 