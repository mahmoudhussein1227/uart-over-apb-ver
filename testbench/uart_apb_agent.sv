`ifndef UART_APB_AGENT_SV
    `define UART_APB_AGENT_SV

    class uart_apb_agent extends uart_agent#(.INTF_TYPE(virtual apb_if));
        `uvm_component_utils(uart_apb_agent)
        function new (string name = "" , uvm_component parent = null);
            super.new(name , parent);
            // override the agent components to the target apb types
            uart_agent_config#(virtual apb_if)::type_id::set_inst_override(apb_agent_config::get_type() ,"agent_config" , this);
        endfunction
    endclass

`endif