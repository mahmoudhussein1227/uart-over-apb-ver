`ifndef UART_MODEL_SV
    `define UART_MODEL_SV

    class uart_model extends uvm_component;
        uart_reg_block reg_block;
        `uvm_component_utils(uart_model)
        function new(string name = "" , uvm_component parent = null);
            super.new(name , parent);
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

    endclass

`endif