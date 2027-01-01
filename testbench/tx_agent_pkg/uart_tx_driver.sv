`ifndef UART_TX_DRIVER_SV
    `define UART_TX_DRIVER_SV

    class uart_tx_driver extends uart_driver#(.INTF_TYPE(virtual uart_tx_if) , .ITEM_DRV(uart_tx_item_drv));
        //vif handle
        virtual uart_tx_if vif;
        // number of uart_clks per frame
        int unsigned bit_cycles;
        int unsigned baud_rate;
        

        `uvm_component_utils(uart_tx_driver)

        function new(string name = "" , uvm_component parent = null);
            super.new(name , parent);
        endfunction

        virtual task drive_transaction(uart_tx_item_drv item);
            vif = agent_config.get_vif();
            baud_rate = reg_block.BAUD_CONFIG.get_mirrored_value();
            // frame cycles = uart_clk_freq / baud_rate
            bit_cycles = int'($ceil(50000000 / baud_rate));

            `uvm_info("DEBUG" , $sformatf("uart_tx_driver::drive_transaction -> item = %0s" , item.convert2string()) , UVM_LOW)
            `uvm_info("DEBUG" , $sformatf("frame cycles = %0d" , bit_cycles) , UVM_LOW)

            if(!reg_block.CONTROL.FLOW_CTRL_EN.get_mirrored_value())begin
                @(posedge vif.uart_core_clk);
                vif.cts_n <= 1'b1;
            end
            else begin
                @(posedge vif.uart_core_clk);
                vif.cts_n <= 1'b0;
                for(int i = 0 ; i < item.free_period * bit_cycles ; i++)begin
                    @(posedge vif.uart_core_clk);
                end
                vif.cts_n <= 1'b1;
                for (int i=0; i<item.busy_period * bit_cycles; i++) begin
                    @(posedge vif.uart_core_clk);
                end
            end
        endtask
    endclass

`endif