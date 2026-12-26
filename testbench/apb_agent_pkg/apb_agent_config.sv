`ifndef APB_AGENT_CONFIG_SV
    `define APB_AGENT_CONFIG_SV

    class apb_agent_config extends uart_agent_config#(.INTF_TYPE(virtual apb_if));
        `uvm_component_utils(apb_agent_config)
        function new(string name = "" , uvm_component parent = null);
            super.new(name , parent);
        endfunction

        virtual function void start_of_simulation_phase(uvm_phase phase);
            super.start_of_simulation_phase(phase);
            if(vif == null)begin
                `uvm_fatal("ALG_ISSUE" , "apb vif is not set at the start of simulation run !!")
            end
            `uvm_info("DEBUG" , "apb vif is set successfully !" , UVM_LOW)
        endfunction

    endclass

`endif