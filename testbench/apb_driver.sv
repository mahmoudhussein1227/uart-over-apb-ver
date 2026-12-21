`ifndef APB_DRIVER_SV
    `define APB_DRIVER_SV

    class apb_driver extends uart_driver#(.ITEM_DRV(apb_item_drv) , .INTF_TYPE(virtual apb_if));
        virtual apb_if vif;
        `uvm_component_utils(apb_driver)
        function new (string name = "" , uvm_component parent);
            super.new(name , parent);
        endfunction

        virtual task drive_transaction(apb_item_drv item);
            vif = agent_config.get_vif();
            `uvm_info("DEBUG" , $sformatf("apb_driver::drive_transaction -> item = %0s" , item.convert2string()) , UVM_LOW)
            /*
            // wait pre_drv_delay cycles
            for(int i = 0 ; i < item.pre_drv_delay ; i++)begin
                @(posedge vif.pclk);
            end
            // drive the psel,paddr,direction,strobe,pprot and data if write
            vif.psel  <= 1'b1;
            vif.paddr <= item.addr;
            vif.pwrite <= item.dir;
            if(item.dir == APB_WRITE)begin
                vif.pprot  <= item.pprot;
                vif.pstrb  <= item.strobe;
                vif.pwdata <= item.data;
            end
            // access phase
            @(posedge vif.pclk);
            vif.penable <= 1'b1;

            @(posedge vif.pclk);
            while (vif.pready !== 1'b1) begin
                @(posedge vif.pclk);
            end

            // end of the tr
            vif.psel   <= 1'b0;
            vif.paddr  <= 0;
            vif.pwrite <= 0;
            vif.pprot  <= 0;
            vif.pstrb  <= 0;
            vif.pwdata <= 0;

            // wait post_drv_delay
            for (int i=0; i<item.post_drv_delay; i++) begin
                @(posedge vif.pclk);
            end
            */
        endtask

    endclass

`endif