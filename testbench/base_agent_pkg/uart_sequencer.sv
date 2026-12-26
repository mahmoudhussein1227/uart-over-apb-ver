`ifndef UART_SEQUENCER_SV
    `define UART_SEQUENCER_SV

    class uart_sequencer #(type ITEM_DRV = uvm_sequence_item)
        extends uvm_sequencer #(ITEM_DRV);

        `uvm_component_param_utils(uart_sequencer #(ITEM_DRV))

        function new(string name = "", uvm_component parent = null);
            super.new(name, parent);
        endfunction

    endclass

`endif
