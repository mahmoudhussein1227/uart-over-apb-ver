`ifndef UART_TX_SEQUENCER_SV
    `define UART_TX_SEQUENCER_SV

    class uart_tx_sequencer extends uart_sequencer #(uart_tx_item_drv);

        `uvm_component_utils(uart_tx_sequencer)

        function new(string name = "", uvm_component parent = null);
            super.new(name, parent);
        endfunction

    endclass

`endif
