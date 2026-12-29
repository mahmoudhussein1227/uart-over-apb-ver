`ifndef APB_ADAPTER_SV
    `define APB_ADAPTER_SV

    class apb_adapter extends uvm_reg_adapter;

        `uvm_object_utils(apb_adapter)
        function new(string name = "");
            super.new(name);
        endfunction

        virtual function void bus2reg (uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
            apb_item_mon item_mon;
            if($cast(item_mon , bus_item))begin
                rw.addr   = item_mon.addr;
                rw.kind   = item_mon.dir == APB_WRITE ? UVM_WRITE : UVM_READ;
                rw.data   = item_mon.data;
                rw.status = item_mon.response == APB_OK ? UVM_IS_OK : UVM_NOT_OK;
            end
        endfunction

        virtual function uvm_sequence_item reg2bus (const ref uvm_reg_bus_op rw);
            apb_item_drv item;
            item = apb_item_drv::type_id::create("item");
            item.addr = rw.addr;
            item.dir  = rw.kind == UVM_WRITE ? APB_WRITE : APB_READ;
            item.data = rw.data;

            if(item.dir == APB_WRITE)begin
                item.strobe = 4'b1111;
            end
            else begin
                item.strobe = 4'b0000;
            end
            item.pre_drv_delay = $urandom_range(0, 5);
            item.post_drv_delay = $urandom_range(0, 5);

            return item;

        endfunction

    endclass

`endif