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
            uart_config_sequence seq;
            uart_config_object config_obj;
            super.run_phase(phase);
            phase.raise_objection(this);

            // configuration thread
            config_obj = uart_config_object::type_id::create("config_obj");
            if (!config_obj.randomize() with { baud_rate == 9600; }) begin
                `uvm_fatal("TEST_ISSUE", "Failed to randomize uart_config_object")
            end
            seq = uart_config_sequence::type_id::create("uart_config_sequence");
            seq.config_obj = config_obj;
            seq.start(env.apb_agent.sequencer);
            
            phase.drop_objection(this);
        endtask
    endclass

`endif