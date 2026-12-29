`ifndef APB_MONITOR_SV
    `define APB_MONITOR_SV

    class apb_monitor extends uart_monitor#(.ITEM_MON(apb_item_mon), .INTF_TYPE(virtual apb_if));
        `uvm_component_utils(apb_monitor)
        
        function new(string name = "" , uvm_component parent);
            super.new(name , parent);
        endfunction

        virtual task collect_transaction(apb_item_mon item);
            vif = agent_config.get_vif();
            @(posedge vif.pclk);
            item.prev_item_delay = 1;
            
            while(vif.psel !== 1'b1)begin
                @(posedge vif.pclk);
                item.prev_item_delay++;
            end
            item.length = 1;
            item.addr = vif.paddr;
            item.dir  = apb_access_dir_e'(vif.pwrite);
            item.pprot  = vif.pprot;
            if(item.dir == APB_WRITE)begin
                item.strobe = vif.pstrb;
                item.data   = vif.pwdata;
            end
            // wait for pready to be high
            @(posedge vif.pclk);
            while(vif.pready !== 1'b1)begin
                @(posedge vif.pclk);
                item.length++;
            end
            // collect the response and data if read
            item.response = apb_response_e'(vif.pslverr);
            if(item.dir == APB_READ)begin
                item.data = vif.prdata;
            end
            `uvm_info("DEBUG" , $sformatf("apb_monitor::collect_transaction -> item = %0s" , item.convert2string()) , UVM_LOW)
            output_port.write(item);
        endtask

    endclass

`endif