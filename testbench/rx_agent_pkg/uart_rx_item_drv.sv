`ifndef UART_RX_ITEM_DRV_SV
    `define UART_RX_ITEM_DRV_SV

    class uart_rx_item_drv extends uart_rx_item_base;
        // pre_frame_delay
        rand int unsigned pre_frame_delay;
        // post_frame_delay
        rand int unsigned post_frame_delay;

        constraint frame_delay_c {
            soft pre_frame_delay inside {[0:5]};
            soft post_frame_delay inside {[0:5]};
        }

        `uvm_object_utils(uart_rx_item_drv)

        function new(string name = "");
            super.new(name);
        endfunction

        virtual function string convert2string();
            string result;
            result = $sformatf(
                "%0s pre_frame_delay=%0d post_frame_delay=%0d",
                super.convert2string(),
                pre_frame_delay,
                post_frame_delay
            );
            return result;
        endfunction

    endclass
`endif