`ifndef UART_AGENT_SV
    `define UART_AGENT_SV

    class uart_agent#(type ITEM_DRV = uvm_sequence_item , type ITEM_MON = uvm_sequence_item , type INTF_TYPE = int) extends uvm_agent;
        // agent_config handle
        uart_agent_config#(INTF_TYPE) agent_config;
        `uvm_component_param_utils(uart_agent#(ITEM_DRV , ITEM_MON , INTF_TYPE))
        function new (string name = "" , uvm_component parent = null);
            super.new(name , parent);
        endfunction

        virtual function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            agent_config = uart_agent_config#(INTF_TYPE)::type_id::create("agent_config" , this);
        endfunction

        virtual function void connect_phase(uvm_phase phase);
            INTF_TYPE vif;
            super.connect_phase(phase);
            // get the vif from the resource db
            if(uvm_resource_db#(INTF_TYPE)::read_by_type("ANY::*" , vif , this))begin
                // set it in the agent_config
                agent_config.set_vif(vif);
            end
            else begin
                `uvm_fatal("ALG_ISSUE" , "the vif can't retrived from the resource_db")
            end


        endfunction
    endclass

`endif 