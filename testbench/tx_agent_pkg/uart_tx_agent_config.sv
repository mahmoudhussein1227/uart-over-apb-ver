`ifndef UART_TX_AGENT_CONFIG_SV
    `define UART_TX_AGENT_CONFIG_SV

    class uart_tx_agent_config extends uart_agent_config#(.INTF_TYPE(virtual uart_tx_if));
        `uvm_component_utils(uart_tx_agent_config)
        function new(string name = "" , uvm_component parent = null);
            super.new(name , parent);
        endfunction

        virtual function void start_of_simulation_phase(uvm_phase phase);
            super.start_of_simulation_phase(phase);
            if(vif == null)begin
                `uvm_fatal("ALG_ISSUE" , "uart_tx vif is not set at the start of simulation run !!")
            end
            `uvm_info("DEBUG" , "uart_tx vif is set successfully !" , UVM_LOW)
        endfunction

    endclass

`endif