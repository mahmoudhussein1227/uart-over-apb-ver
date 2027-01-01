`ifndef UART_TX_ITEM_MON_SV
    `define UART_TX_ITEM_MON_SV

    class uart_tx_item_mon extends uart_tx_item_base;
        logic tx_frame[$];
        logic parity_bit;

        `uvm_object_utils(uart_tx_item_mon)
        function new(string name = "");
            super.new(name);
        endfunction

        virtual function string convert2string();
            string result = "";
            logic [3:0] nibble;
            int unsigned nibble_count;

            //result = super.convert2string();
            result = $sformatf("%0s, tx_frame: 0x", result);

            if (tx_frame.size() == 0) begin
                result = $sformatf("%0s0", result);
                return result;
            end

            nibble_count = (tx_frame.size() + 3) / 4;
            for (int unsigned nibble_index = nibble_count; nibble_index > 0; nibble_index--) begin
                nibble = '0;
                for (int unsigned bit_index = 0; bit_index < 4; bit_index++) begin
                    int unsigned frame_index;
                    frame_index = (nibble_index - 1) * 4 + bit_index;
                    if (frame_index < tx_frame.size()) begin
                        nibble[bit_index] = tx_frame[frame_index];
                    end
                end
                result = $sformatf("%0s%0h", result, nibble);
            end

            return $sformatf("%0s , parity_bit : %0b" , result , parity_bit);
        endfunction

    endclass

`endif