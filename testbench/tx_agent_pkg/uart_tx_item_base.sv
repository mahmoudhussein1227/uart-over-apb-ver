`ifndef UART_TX_ITEM_BASE_SV
    `define UART_TX_ITEM_BASE_SV
    class uart_tx_item_base extends uvm_sequence_item;

        `uvm_object_utils(uart_tx_item_base)
        function new(string name = "");
            super.new(name);
        endfunction

        virtual function string convert2string();
            `uvm_fatal("ALG_ISSUE" , "convert2string function must be implemented !!")
            return "";
        endfunction

    endclass
`endif