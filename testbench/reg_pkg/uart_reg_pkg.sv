`ifndef UART_REG_PKG_SV
    `define UART_REG_PKG_SV

    `include "uvm_macros.svh"
    package uart_reg_pkg;
        import uvm_pkg::*;

        `include "baud_config_reg.sv"
        `include "frame_config_reg.sv"
        `include "parity_config_reg.sv"
        `include "stop_bits_config_reg.sv"
        `include "trans_data_reg.sv"
        `include "recv_data_reg.sv"
        `include "status_reg.sv"
        `include "control_reg.sv"
        `include "irq_enable_reg.sv"
        `include "irq_status_reg.sv"
        `include "fifo_level_reg.sv"
        `include "feature_config_reg.sv"

        `include "uart_reg_block.sv"

    endpackage

`endif