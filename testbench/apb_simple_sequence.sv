`ifndef APB_SIMPLE_SEQUENCE_SV
    `define APB_SIMPLE_SEQUENCE_SV

    class apb_simple_sequence extends uvm_sequence #(apb_item_drv);

        `uvm_object_utils(apb_simple_sequence)

        function new(string name = "apb_simple_sequence");
            super.new(name);
        endfunction

        virtual task body();
            apb_item_drv item;

            item = apb_item_drv::type_id::create("item");
            start_item(item);
            if (!item.randomize()) begin
                `uvm_fatal("APB_SIMPLE_SEQUENCE", "Failed to randomize apb_item_drv")
            end
            finish_item(item);
        endtask

    endclass

`endif
