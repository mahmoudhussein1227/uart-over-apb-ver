`ifndef UART_TX_AGENT_SV
    `define UART_TX_AGENT_SV

    class uart_tx_agent extends uart_agent#(.INTF_TYPE(virtual uart_tx_if) , .ITEM_DRV(uart_tx_item_drv) , .ITEM_MON(uart_tx_item_mon));

        `uvm_component_utils(uart_tx_agent)

        function new(string name = "" , uvm_component parent = null);
            super.new(name , parent);
            uart_agent_config#(virtual uart_tx_if)::type_id::set_inst_override(
                uart_tx_agent_config::get_type(),
                "agent_config",
                this
            );
            uart_driver#(uart_tx_item_drv, virtual uart_tx_if)::type_id::set_inst_override(
                uart_tx_driver::get_type(),
                "driver",
                this
            );
            uart_sequencer #(uart_tx_item_drv)::type_id::set_inst_override(
                uart_tx_sequencer::get_type(),
                "sequencer",
                this
            );
            uart_monitor#(uart_tx_item_mon, virtual uart_tx_if)::type_id::set_inst_override(
                uart_tx_monitor::get_type(),
                "monitor",
                this
            );
        endfunction

    endclass

`endif