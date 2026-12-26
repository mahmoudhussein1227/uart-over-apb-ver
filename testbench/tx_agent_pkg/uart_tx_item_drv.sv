`ifndef UART_TX_ITEM_DRV_SV
    `define UART_TX_ITEM_DRV_SV

    class uart_tx_item_drv extends uart_tx_item_base;
        // free period in terms in frame lenghts (3 means free for 3 frame length)
        rand int unsigned free_period;
        // busy period
        rand int unsigned busy_period;

        // default constraint
        constraint period_d{
            soft free_period inside {[1:3]};
            soft busy_period inside {[1:3]};
        }

        `uvm_object_utils(uart_tx_item_drv)
        function new(string name = "");
            super.new(name);
        endfunction

        virtual function string convert2string();
            string result;
            result = $sformatf(
                "free_period=%0d busy_period=%0d",
                free_period,
                busy_period
            );
            return result;
        endfunction
    endclass

`endif