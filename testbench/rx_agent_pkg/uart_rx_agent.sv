`ifndef UART_RX_AGENT_SV
    `define UART_RX_AGENT_SV

    class uart_rx_agent extends uart_agent#(.INTF_TYPE(virtual uart_rx_if), .ITEM_DRV(uart_rx_item_drv));

        `uvm_component_utils(uart_rx_agent)

        function new(string name = "", uvm_component parent = null);
            super.new(name, parent);
            uart_agent_config#(virtual uart_rx_if)::type_id::set_inst_override(
                uart_rx_agent_config::get_type(),
                "agent_config",
                this
            );
            uart_driver#(uart_rx_item_drv, virtual uart_rx_if)::type_id::set_inst_override(
                uart_rx_driver::get_type(),
                "driver",
                this
            );
            uart_sequencer #(uart_rx_item_drv)::type_id::set_inst_override(
                uart_rx_sequencer::get_type(),
                "sequencer",
                this
            );
        endfunction

    endclass

`endif
