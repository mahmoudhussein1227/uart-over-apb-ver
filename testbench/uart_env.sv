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
        // reg_predictor handle
        uart_reg_predictor predictor;

        `uvm_component_utils(uart_env)
        function new(string name = "" , uvm_component parent = null);
            super.new(name , parent);
        endfunction

        virtual function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            apb_agent = uart_apb_agent::type_id::create("apb_agent" , this);
            tx_agent  = uart_tx_agent::type_id::create("tx_agent" , this);
            //rx_agent  = uart_rx_agent::type_id::create("rx_agent" , this);
            model = uart_model::type_id::create("model" , this);
            predictor = uart_reg_predictor::type_id::create("predictor" , this);
        endfunction

        virtual function void connect_phase(uvm_phase phase);
            apb_adapter adapter;
            uart_rx_sequencer child;
            super.connect_phase(phase);
            adapter = apb_adapter::type_id::create("adapter" , this);
            apb_agent.driver.reg_block = model.reg_block;
            tx_agent.driver.reg_block  = model.reg_block;
            tx_agent.monitor.reg_block = model.reg_block;
            tx_agent.monitor.output_port.connect(model.port_in_tx_mon);
            //rx_agent.driver.reg_block  = model.reg_block;
            /*
            begin
                if($cast(child , rx_agent.sequencer))begin
                    child.reg_block = model.reg_block;
                end
            end
            */
            // integration with bus mointor connection
            apb_agent.monitor.output_port.connect(predictor.bus_in);
            predictor.map = model.reg_block.default_map;
            predictor.adapter = adapter;

            // integration with bus sequencer
            model.reg_block.default_map.set_sequencer(apb_agent.sequencer , adapter);
            
        endfunction
    endclass

`endif