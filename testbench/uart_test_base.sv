`ifndef UART_TEST_BASE_SV
    `define UART_TEST_BASE_SV

    class uart_test_base extends uvm_test;
        uart_env env;
        `uvm_component_utils(uart_test_base)
        function new(string name = "" , uvm_component parent = null);
            super.new(name , parent);
        endfunction

        virtual function void build_phase(uvm_phase phase);
            env = uart_env::type_id::create("uart_env" , this);
        endfunction

        virtual task run_phase(uvm_phase phase);
            uart_config_sequence    seq;
            uart_config_object      config_obj;
            uart_tx_simple_sequence tx_seq;
            uart_rx_simple_sequence rx_seq;
            uvm_reg_data_t          data;
            uvm_status_e            status;

            super.run_phase(phase);
            phase.raise_objection(this);

            env.model.reg_block.reset();
            # 20;
            
            //#1ns;
            // slave thread
            /*
            tx_seq = uart_tx_simple_sequence::type_id::create("uart_tx_simple_sequence");
            fork
                begin
                    tx_seq.start(env.tx_agent.sequencer);
                end
            join_none
            */
            // #1ns;
            // configuration thread
            config_obj = uart_config_object::type_id::create("config_obj");
            if (!config_obj.randomize() with { baud_rate == 9600; }) begin
                `uvm_fatal("TEST_ISSUE", "Failed to randomize uart_config_object")
            end
            seq = uart_config_sequence::type_id::create("uart_config_sequence");
            seq.config_obj = config_obj;
            seq.dir = APB_WRITE;
            seq.start(env.apb_agent.sequencer);

            #100;

            // rx thread
            /*
            rx_seq = uart_rx_simple_sequence::type_id::create("uart_rx_simple_sequence");
            rx_seq.start(env.rx_agent.sequencer);
            */
            
            //env.model.reg_block.BAUD_CONFIG.read(status , data);
            /*
            seq.dir = APB_READ;
            seq.start(env.apb_agent.sequencer);
            */
            env.model.reg_block.TRANS_DATA.write(status , 32'hA5A5A5A5);


        
            phase.drop_objection(this);
        endtask
    endclass

`endif