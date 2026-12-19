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
            apb_simple_sequence seq;

            super.run_phase(phase);
            phase.raise_objection(this);
            seq = apb_simple_sequence::type_id::create("apb_simple_sequence");
            seq.start(env.apb_agent.sequencer);
            phase.drop_objection(this);
        endtask
    endclass

`endif