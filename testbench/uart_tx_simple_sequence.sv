`ifndef UART_TX_SIMPLE_SEQUENCE_SV
    `define UART_TX_SIMPLE_SEQUENCE_SV

    class uart_tx_simple_sequence extends uvm_sequence #(uart_tx_item_drv);

        `uvm_object_utils(uart_tx_simple_sequence)

        function new(string name = "uart_tx_simple_sequence");
            super.new(name);
        endfunction

        virtual task body();
            uart_tx_item_drv item;

            forever begin
                item = uart_tx_item_drv::type_id::create("item");
                start_item(item);
                if (!item.randomize()) begin
                    `uvm_fatal("UART_TX_SIMPLE_SEQUENCE", "Failed to randomize uart_tx_item_drv")
                end
                finish_item(item);
            end
        endtask

    endclass

`endif
