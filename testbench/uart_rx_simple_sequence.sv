`ifndef UART_RX_SIMPLE_SEQUENCE_SV
    `define UART_RX_SIMPLE_SEQUENCE_SV

    class uart_rx_simple_sequence extends uvm_sequence #(uart_rx_item_drv);

        int unsigned data_bits;

        `uvm_declare_p_sequencer(uart_rx_sequencer)
        `uvm_object_utils(uart_rx_simple_sequence)

        function new(string name = "uart_rx_simple_sequence");
            super.new(name);
        endfunction

        virtual task body();
            uart_rx_item_drv item;
            int unsigned configured_data_bits;

            configured_data_bits = p_sequencer.get_configured_data_bits();
            item = uart_rx_item_drv::type_id::create("item");
            start_item(item);
            if (!item.randomize() with { data_bits.size() == configured_data_bits; }) begin
                `uvm_fatal("UART_RX_SIMPLE_SEQUENCE", "Failed to randomize uart_rx_item_drv")
            end
            finish_item(item);
        endtask

    endclass

`endif