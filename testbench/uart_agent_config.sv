`ifndef UART_AGENT_CONFIG_SV
    `define UART_AGENT_CONFIG_SV

    class uart_agent_config#(type INTF_TYPE = int) extends uvm_component;
        // active passive field
        protected uvm_active_passive_enum is_active;
        // virtual interfaca handle
        protected INTF_TYPE vif;
        `uvm_component_param_utils(uart_agent_config#(INTF_TYPE))
        function new (string name = "" , uvm_component parent = null);
            super.new(name , parent);
            is_active = UVM_ACTIVE;
            vif = null;
        endfunction

        // is_active getter method
        virtual function uvm_active_passive_enum get_is_active ();
            return is_active;
        endfunction

        // is_active setter method
        virtual function void set_is_active(uvm_active_passive_enum value);
            is_active = value;
        endfunction

        // vif getter method
        virtual function INTF_TYPE get_vif();
            return vif;
        endfunction

        // vif setter method 
        virtual function void set_vif(INTF_TYPE value);
            if(vif != null)begin
                `uvm_fatal("ALG_ISSUE" , "vif can't be set twice during a single run")
            end
            vif = value;
        endfunction

    endclass

`endif