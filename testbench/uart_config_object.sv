`ifndef UART_CONFIG_OBJECT_SV
    `define UART_CONFIG_OBJECT_SV

    class uart_config_object extends uvm_object;
        // configuration fields
        // baud_rate
        rand int unsigned baud_rate;
        //data_bits (size)
        rand int unsigned data_bits;
        // parity_config {en , even/odd}
        rand bit[1:0] parity;
        //stop_bits(0 -> 1 bit , 1 -> 2 bits)
        rand bit stop_bits;


        constraint uart_config_d {
            baud_rate inside {4800, 9600, 14400, 19200, 38400, 57600, 115200, 128000};
            data_bits inside {5, 6, 7, 8};
        }

        `uvm_object_utils(uart_config_object)
        function new(string name = "");
            super.new(name);
        endfunction
    endclass

`endif