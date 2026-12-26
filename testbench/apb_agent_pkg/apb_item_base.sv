`ifndef APB_ITEM_BASE_SV
    `define APB_ITEM_BASE_SV

    class apb_item_base extends uvm_sequence_item;
        // data field
        rand apb_data_t data;
        // address field
        rand apb_addr_t addr;
        // direction field
        rand apb_access_dir_e dir;
        // strobe field
        rand apb_strobe_t strobe;
        // protection field
        rand logic [2:0] pprot;

        constraint pprot_d{
            soft pprot == 3'b000;
        }

        constraint strobe_d{
            soft strobe =='1;
        }

        `uvm_object_utils(apb_item_base)
        function new(string name = "");
            super.new(name);
        endfunction

        virtual function string convert2string();
            string result;
            result = $sformatf(
                "addr=0x%0h data=0x%0h dir=%s strobe=0x%0h pprot=0x%0h",
                addr,
                data,
                dir.name(),
                strobe,
                pprot
            );
            return result;
        endfunction

    endclass

`endif