`ifndef UART_RX_DRIVER_SV
    `define UART_RX_DRIVER_SV

    class uart_rx_driver extends uart_driver#(.INTF_TYPE(virtual uart_rx_if), .ITEM_DRV(uart_rx_item_drv));
        virtual uart_rx_if vif;
        int unsigned frame_cycles;
        int unsigned baud_rate;

        `uvm_component_utils(uart_rx_driver)

        function new(string name = "", uvm_component parent = null);
            super.new(name, parent);
        endfunction

        virtual task drive_transaction(uart_rx_item_drv item);
            vif = agent_config.get_vif();
            baud_rate = reg_block.BAUD_CONFIG.get_mirrored_value();
            frame_cycles = int'($ceil(50000000 / baud_rate));

            `uvm_info("DEBUG", $sformatf("uart_rx_driver::drive_transaction -> item = %0s", item.convert2string()), UVM_LOW)
            `uvm_info("DEBUG", $sformatf("frame cycles = %0d", frame_cycles), UVM_LOW)
            `uvm_info("DEBUG", $sformatf("data bits = %0d", item.data_bits.size()), UVM_LOW)
           
            /////


            
        endtask

    endclass

`endif
