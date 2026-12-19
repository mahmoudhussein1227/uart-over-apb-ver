`ifndef APB_SEQUENCER_SV
    `define APB_SEQUENCER_SV

    class apb_sequencer extends uart_sequencer #(apb_item_drv);

        `uvm_component_utils(apb_sequencer)

        function new(string name = "", uvm_component parent = null);
            super.new(name, parent);
        endfunction

    endclass

`endif
