`ifndef UART_TX_MONITOR_SV
    `define UART_TX_MONITOR_SV
    class uart_tx_monitor extends uart_monitor#(.ITEM_MON(uart_tx_item_mon), .INTF_TYPE(virtual uart_tx_if));
        int unsigned bit_cycles;
        int unsigned baud_rate;
        int unsigned n_bits;
        int unsigned stop_bits;
        bit is_parity_en;

        `uvm_component_utils(uart_tx_monitor)
        function new(string name = "" , uvm_component parent = null);
            super.new(name , parent);
        endfunction

        virtual task collect_transaction(uart_tx_item_mon item);
            vif = agent_config.get_vif();

            wait(vif.tx === 1'b0);
            // start_bit detected

            // get the baud_rate
            baud_rate = reg_block.BAUD_CONFIG.get_mirrored_value();
            // bit cycles = uart_clk_freq / baud_rate
            bit_cycles = int'($ceil(50000000 / baud_rate));
            // get number of bit per frame
            n_bits = reg_block.FRAME_CONFIG.DATA_BITS.get_mirrored_value();
            // get the stop_bits
            stop_bits = reg_block.STOP_BITS_CONFIG.STOP_BITS.get_mirrored_value() == 0 ? 1 : 2;
           // get is parity enable
           is_parity_en = reg_block.PARITY_CONFIG.PARITY.get_mirrored_value()[1];
            repeat(bit_cycles)begin
                @(posedge vif.uart_core_clk);
            end
               
            // capture the data bits in the middle of the bit duration
            for(int i = 0; i < n_bits; i++)begin
                repeat(bit_cycles/2)begin
                    @(posedge vif.uart_core_clk);
                end

                item.tx_frame.push_back(vif.tx);
                `uvm_info("DEBUG" , "capture" , UVM_LOW)

                repeat(bit_cycles/2)begin
                    @(posedge vif.uart_core_clk);
                end
            end
            // capture the parity bit if enabled
            if(is_parity_en)begin
                repeat(bit_cycles/2)begin
                    @(posedge vif.uart_core_clk);
                end

                item.parity_bit = vif.tx;
                
                repeat(bit_cycles/2)begin
                    @(posedge vif.uart_core_clk);
                end
                    
            end
            // capture the stop bit(s)
            for(int i = 0 ; i < stop_bits ; i++)begin
                repeat(bit_cycles)begin
                    @(posedge vif.uart_core_clk);
                end
            end

            `uvm_info("DEBUG", $sformatf("tx_frame_monitored -> %0s", item.convert2string()), UVM_LOW)
            output_port.write(item);

        endtask
    endclass

`endif