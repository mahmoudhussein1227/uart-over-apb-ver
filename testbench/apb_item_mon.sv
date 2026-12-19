`ifndef APB_ITEM_MON_SV
    `define APB_ITEM_MON_SV

    class apb_item_mon extends apb_item_base;
        // prev_item_delay field (0 means back2back apb tr)
        int unsigned prev_item_delay;
        // reposnse field
        apb_response_e response;
        // length field (3 means 1 reg_wait)
        int unsigned length;

        `uvm_object_utils(apb_item_mon)
        function new(string name = "");
            super.new(name);
        endfunction

        virtual function string convert2string();
            string result;
            result = $sformatf(
                "%s prev_item_delay=%0d response=%s length=%0d",
                super.convert2string(),
                prev_item_delay,
                response.name(),
                length
            );
            return result;
        endfunction

    endclass

`endif