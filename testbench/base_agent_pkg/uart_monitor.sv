`ifndef UART_MONITOR_SV
    `define UART_MONITOR_SV

    class uart_monitor#(type ITEM_MON = uvm_sequence_item , type INTF_TYPE = int) extends uvm_monitor;
        // process handle for collect_transactions task
        protected process  proccess_collect_transactions;
        // virtual interface handle
        INTF_TYPE vif;
        // agent config handle
        uart_agent_config#(INTF_TYPE) agent_config;
        // analysis port for the monitor
        uvm_analysis_port#(ITEM_MON) output_port;
        uart_reg_block reg_block;

        `uvm_component_param_utils(uart_monitor#(ITEM_MON, INTF_TYPE))
        function new(string name = "" , uvm_component parent = null);
            super.new(name , parent);
            output_port = new("output_port" , this);
        endfunction

        virtual task collect_transaction(ITEM_MON item);
            
        endtask

        virtual task collect_transactions();
            ITEM_MON item;
            fork
                begin
                    proccess_collect_transactions = process::self();
                    forever begin
                        item = ITEM_MON::type_id::create("item");
                        collect_transaction(item);
                    end
                end
            join
        endtask

        virtual task run_phase(uvm_phase phase);
            forever begin
                collect_transactions();    
            end
            
        endtask
    endclass

`endif