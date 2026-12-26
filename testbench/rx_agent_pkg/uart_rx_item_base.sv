`ifndef UART_RX_ITEM_BASE_SV
    `define UART_RX_ITEM_BASE_SV

    class uart_rx_item_base extends uvm_sequence_item;
        // data bits to be transmitted through uart rx interface
        rand logic data_bits[$];

        `uvm_object_utils(uart_rx_item_base)
        function new(string name = "");
            super.new(name);
        endfunction

        virtual function string convert2string();
            string result;
            result = "data_bits=";
            foreach (data_bits[i]) begin
                result = $sformatf("%s%0b", result, data_bits[i]);
            end
            return result;
        endfunction
    endclass

`endif