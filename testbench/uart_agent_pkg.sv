`ifndef UART_AGENT_PKG_SV
    `define UART_AGENT_PKG_SV

    `include "uvm_macros.svh"
    `include "apb_if.sv"
    package uart_agent_pkg;
        import uvm_pkg::*;
        // types file 
        `include "uart_types.sv"

        // uart_config_object
        `include "uart_config_object.sv"

        // items
            // apb 
            `include "apb_item_base.sv"
            `include "apb_item_drv.sv"
            `include "apb_item_mon.sv"
        

        // agent_config components
        `include "uart_agent_config.sv"
            // apb 
            `include "apb_agent_config.sv"


        // drivers 
        `include "uart_driver.sv"
            //apb
            `include "apb_driver.sv"

        // sequencers
        `include "uart_sequencer.sv"
            // apb
            `include "apb_sequencer.sv"

        // sequences
            // apb
            `include "apb_simple_sequence.sv"
            `include "uart_config_sequence.sv"

        // agent base class
        `include "uart_agent.sv"
        // apb agent class
        `include "uart_apb_agent.sv"
    endpackage

`endif