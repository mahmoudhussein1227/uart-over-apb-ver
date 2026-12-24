`ifndef UART_AGENT_PKG_SV
    `define UART_AGENT_PKG_SV

    `include "uvm_macros.svh"
    `include "apb_if.sv"
    `include "uart_tx_if.sv"
    `include "uart_rx_if.sv"
    `include "uart_reg_pkg.sv"
    package uart_agent_pkg;
        import uvm_pkg::*;
        import uart_reg_pkg::*;
        // types file 
        `include "uart_types.sv"

        // uart_config_object
        `include "uart_config_object.sv"

        // items
            // apb 
            `include "apb_item_base.sv"
            `include "apb_item_drv.sv"
            `include "apb_item_mon.sv"
            // uart_core
            `include "uart_tx_item_base.sv"
            `include "uart_tx_item_drv.sv"
            `include "uart_rx_item_base.sv"
            `include "uart_rx_item_drv.sv"

        // agent_config components
        `include "uart_agent_config.sv"
            // apb 
            `include "apb_agent_config.sv"
            // uart core
            `include "uart_tx_agent_config.sv"
            `include "uart_rx_agent_config.sv"


        // drivers 
        `include "uart_driver.sv"
            //apb
            `include "apb_driver.sv"
            // uart_tx driver
            `include "uart_tx_driver.sv"
            // uart_rx driver
            `include "uart_rx_driver.sv"

        // sequencers
        `include "uart_sequencer.sv"
            // apb
            `include "apb_sequencer.sv"
            // uart tx
            `include "uart_tx_sequencer.sv"
            // uart rx
            `include "uart_rx_sequencer.sv"

        // sequences
            // apb
            `include "apb_simple_sequence.sv"
            `include "uart_config_sequence.sv"
            // uart tx
            `include "uart_tx_simple_sequence.sv"
            // uart rx
            `include "uart_rx_simple_sequence.sv"

        // agent base class
        `include "uart_agent.sv"
        // apb agent class
        `include "uart_apb_agent.sv"
        // uart tx agent class
        `include "uart_tx_agent.sv"
        // uart rx agent class
        `include "uart_rx_agent.sv"
    endpackage

`endif