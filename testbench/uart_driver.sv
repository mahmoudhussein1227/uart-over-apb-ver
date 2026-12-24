`ifndef UART_DRIVER_SV
    `define UART_DRIVER_SV

    class uart_driver#(type ITEM_DRV = uvm_sequence_item , type INTF_TYPE = int) extends uvm_driver#(.REQ(ITEM_DRV));
        // drive_transaction process handle
        protected process process_drive_transactions;
        // agent_config handle
        uart_agent_config#(INTF_TYPE) agent_config;
        // reg_block handle
        uart_reg_block reg_block;
        
        `uvm_component_param_utils(uart_driver#(ITEM_DRV , INTF_TYPE))
        function new(string name = "" , uvm_component parent = null);
            super.new(name , parent);
        endfunction

        virtual task drive_transaction(ITEM_DRV item);
            `uvm_fatal("ALG_ISSUE" , "drive transaction method must be implemented by each agent driver")
        endtask

        virtual task drive_trasnactions();
            ITEM_DRV item;
            fork
                begin
                    process_drive_transactions = process::self();
                    forever begin
                        seq_item_port.get_next_item(item);
                        drive_transaction(item);
                        seq_item_port.item_done();      
                    end
                end
            join
        endtask

        virtual task run_phase(uvm_phase phase);
            super.run_phase(phase);
            forever begin
                drive_trasnactions();
            end
        endtask
    endclass

`endif