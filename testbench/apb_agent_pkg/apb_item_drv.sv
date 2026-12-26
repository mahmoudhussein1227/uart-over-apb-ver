`ifndef APB_ITEM_DRV_SV
    `define APB_ITEM_DRV_SV

    class apb_item_drv extends apb_item_base;
        // pre-drive delay field
        rand int unsigned pre_drv_delay;
        //post-drive delay field
        rand int unsigned post_drv_delay;

        constraint drv_delay_c { 
            soft pre_drv_delay inside {[0:5]};
            soft post_drv_delay inside {[0:5]};
        }   

        `uvm_object_utils(apb_item_drv)
        function new (string name = "");
            super.new(name);
        endfunction

        virtual function string convert2string();
            string result;
            result = $sformatf(
                "%s pre_drv_delay=%0d post_drv_delay=%0d",
                super.convert2string(),
                pre_drv_delay,
                post_drv_delay
            );
            return result;
        endfunction
    endclass

`endif