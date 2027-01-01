`ifndef UART_MODEL_SV
    `define UART_MODEL_SV
    `uvm_analysis_imp_decl(_in_mon)
    class uart_model extends uvm_component;
        uart_reg_block reg_block;
        uvm_analysis_imp_in_mon #(uart_tx_item_mon, uart_model) port_in_tx_mon;
        uvm_tlm_fifo#(uart_tx_item_mon) act_tx_data_fifo;
        int unsigned no_frames;
        `uvm_component_utils(uart_model)
        function new(string name = "" , uvm_component parent = null);
            super.new(name , parent);
            port_in_tx_mon = new("port_in_tx_mon", this);
            act_tx_data_fifo = new("act_tx_data_fifo" , this , 1);
        endfunction

        virtual function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if(reg_block == null) begin
                reg_block = uart_reg_block::type_id::create("uart_reg_block");
                reg_block.build();
                reg_block.lock_model();
            end

            reg_block.default_map.set_check_on_read(1);
            reg_block.default_map.set_auto_predict(0);

        endfunction

        virtual function void write_in_mon(uart_tx_item_mon item);
            no_frames = calc_req_frames();
            if (!act_tx_data_fifo.try_put(item)) begin
                `uvm_warning("UART_MODEL", "act_tx_data_fifo is full")
            end
        endfunction

        virtual task run_phase(uvm_phase phase);
            uart_tx_item_mon item;
            super.run_phase(phase);
            phase.raise_objection(this);
            act_tx_data_fifo.get(item);
                `uvm_info("UART_MODEL", $sformatf("popped item -> %0s", item.convert2string()), UVM_LOW)
            repeat(no_frames - 1)begin
                act_tx_data_fifo.get(item);
                `uvm_info("UART_MODEL", $sformatf("popped item -> %0s", item.convert2string()), UVM_LOW)
            end
            phase.drop_objection(this);

        endtask

        virtual function int unsigned calc_req_frames();
            int unsigned n_bits = reg_block.FRAME_CONFIG.DATA_BITS.get_mirrored_value();

            no_frames =$floor(`APB_DATA_W/n_bits);
            

            return no_frames;

        endfunction

    endclass

`endif