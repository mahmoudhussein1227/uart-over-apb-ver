`ifndef UART_RX_AGENT_CONFIG_SV
    `define UART_RX_AGENT_CONFIG_SV

    class uart_rx_agent_config extends uart_agent_config#(.INTF_TYPE(virtual uart_rx_if));
        `uvm_component_utils(uart_rx_agent_config)

        function new(string name = "", uvm_component parent = null);
            super.new(name, parent);
        endfunction

        virtual function void start_of_simulation_phase(uvm_phase phase);
            super.start_of_simulation_phase(phase);
            if(vif == null) begin
                `uvm_fatal("ALG_ISSUE", "uart_rx vif is not set at the start of simulation run !!")
            end
            `uvm_info("DEBUG", "uart_rx vif is set successfully !", UVM_LOW)
        endfunction

    endclass

`endif
