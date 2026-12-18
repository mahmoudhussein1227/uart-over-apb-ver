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
    endclass

`endif