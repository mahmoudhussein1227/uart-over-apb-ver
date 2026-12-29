`ifndef UART_APB_AGENT_SV
    `define UART_APB_AGENT_SV

    class uart_apb_agent extends uart_agent#(.ITEM_DRV(apb_item_drv),.ITEM_MON(apb_item_mon),.INTF_TYPE(virtual apb_if));
        `uvm_component_utils(uart_apb_agent)
        function new (string name = "" , uvm_component parent = null);
            super.new(name , parent);
            // override the agent components to the target apb types
            uart_agent_config#(virtual apb_if)::type_id::set_inst_override(apb_agent_config::get_type() ,"agent_config" , this);
            uart_driver#(apb_item_drv , virtual apb_if)::type_id::set_inst_override(apb_driver::get_type() ,"driver" , this);
            uart_sequencer #(apb_item_drv)::type_id::set_inst_override(apb_sequencer::get_type() ,"sequencer" , this);
            uart_monitor#(apb_item_mon , virtual apb_if)::type_id::set_inst_override(apb_monitor::get_type() ,"monitor" , this);
        endfunction
    endclass

`endif