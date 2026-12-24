`ifndef UART_ENV_SV
    `define UART_ENV_SV

    class uart_env extends uvm_env;
        // apb_agent
        uart_apb_agent apb_agent;
        // model handle
        uart_model model;
        // uart_agent handle
        uart_tx_agent tx_agent;
        uart_rx_agent rx_agent;

        `uvm_component_utils(uart_env)
        function new(string name = "" , uvm_component parent = null);
            super.new(name , parent);
        endfunction

        virtual function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            apb_agent = uart_apb_agent::type_id::create("apb_agent" , this);
            tx_agent  = uart_tx_agent::type_id::create("tx_agent" , this);
            rx_agent  = uart_rx_agent::type_id::create("rx_agent" , this);
            model = uart_model::type_id::create("model" , this);
        endfunction

        virtual function void connect_phase(uvm_phase phase);
            super.connect_phase(phase);
            apb_agent.driver.reg_block = model.reg_block;
            tx_agent.driver.reg_block  = model.reg_block;
            rx_agent.driver.reg_block  = model.reg_block;
            begin
                uart_rx_sequencer child;
                if($cast(child , rx_agent.sequencer))begin
                    child.reg_block = model.reg_block;
                end
            end
            
        endfunction
    endclass

`endif