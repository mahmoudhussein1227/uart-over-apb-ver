`ifndef UART_CONFIG_SEQUENCE_SV
    `define UART_CONFIG_SEQUENCE_SV

    class uart_config_sequence extends uvm_sequence#(apb_item_drv);
        // configuration object handle
        uart_config_object config_obj;

        // apb_item_drv handle
        apb_item_drv item;

        // direction
        apb_access_dir_e dir;


        `uvm_object_utils(uart_config_sequence)
        function new(string name = "");
            super.new(name);
        endfunction

        virtual task body();
            for(int unsigned i = 0 ; i < 16 ; i+=4)begin
                item = apb_item_drv::type_id::create("item");
                start_item(item);
                case(i)
                    0:begin
                        if (!item.randomize() with {
                            addr == i;
                            data == config_obj.baud_rate;
                            dir == local::dir;
                            strobe == 4'b0011;
                        }) begin
                            `uvm_fatal("ALG_ISSUE", "can't randomize the apb_item_drv")
                        end
                    end
                    4:begin
                        if (!item.randomize() with {
                            addr == i;
                            data == config_obj.data_bits;
                            dir == local::dir;
                            strobe == 4'b0001;
                        }) begin
                            `uvm_fatal("ALG_ISSUE", "can't randomize the apb_item_drv")
                        end
                    end
                    8: begin
                        if (!item.randomize() with {
                            addr == i;
                            data == config_obj.parity;
                            dir == local::dir;
                            strobe == 4'b0001;
                        }) begin
                            `uvm_fatal("ALG_ISSUE", "can't randomize the apb_item_drv")
                        end
                    end
                    12: begin
                        if (!item.randomize() with {
                            addr == i;
                            data == config_obj.stop_bits;
                            dir == local::dir;
                            strobe == 4'b0001;
                        }) begin
                            `uvm_fatal("ALG_ISSUE", "can't randomize the apb_item_drv")
                        end
                    end
                endcase
                    
                finish_item(item);
                
            end
        endtask
    endclass
`endif