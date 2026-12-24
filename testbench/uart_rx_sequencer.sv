`ifndef UART_RX_SEQUENCER_SV
    `define UART_RX_SEQUENCER_SV

    class uart_rx_sequencer extends uart_sequencer #(uart_rx_item_drv);
        uart_reg_block reg_block ;
        `uvm_component_utils(uart_rx_sequencer)

        function new(string name = "", uvm_component parent = null);
            super.new(name, parent);
        endfunction

        virtual function int unsigned get_configured_data_bits();
            return reg_block.FRAME_CONFIG.DATA_BITS.get_mirrored_value();
        endfunction
    endclass

`endif
