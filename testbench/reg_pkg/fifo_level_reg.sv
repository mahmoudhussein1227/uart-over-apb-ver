`ifndef FIFO_LEVEL_REG_SV
    `define FIFO_LEVEL_REG_SV

    class fifo_level_reg extends uvm_reg;
        uvm_reg_field TX_LEVEL;
        uvm_reg_field RX_LEVEL;
        uvm_reg_field TX_FIFO_DEPTH;
        uvm_reg_field RX_FIFO_DEPTH;

        `uvm_object_utils(fifo_level_reg)
        function new(string name = "");
            super.new(.name(name),
                      .n_bits(32),
                      .has_coverage(UVM_NO_COVERAGE));
        endfunction

        virtual function void build();
            TX_LEVEL = uvm_reg_field::type_id::create(.name("TX_LEVEL"), .parent(null), .contxt(get_full_name()));
            RX_LEVEL = uvm_reg_field::type_id::create(.name("RX_LEVEL"), .parent(null), .contxt(get_full_name()));
            TX_FIFO_DEPTH = uvm_reg_field::type_id::create(.name("TX_FIFO_DEPTH"), .parent(null), .contxt(get_full_name()));
            RX_FIFO_DEPTH = uvm_reg_field::type_id::create(.name("RX_FIFO_DEPTH"), .parent(null), .contxt(get_full_name()));

            TX_LEVEL.configure(.parent(this), .size(8), .lsb_pos(0), .access("RO"), .volatile(1), .reset(0), .has_reset(1), .is_rand(0), .individually_accessible(0));
            RX_LEVEL.configure(.parent(this), .size(8), .lsb_pos(8), .access("RO"), .volatile(1), .reset(0), .has_reset(1), .is_rand(0), .individually_accessible(0));
            TX_FIFO_DEPTH.configure(.parent(this), .size(8), .lsb_pos(16), .access("RO"), .volatile(0), .reset(4), .has_reset(1), .is_rand(0), .individually_accessible(0));
            RX_FIFO_DEPTH.configure(.parent(this), .size(8), .lsb_pos(24), .access("RO"), .volatile(0), .reset(4), .has_reset(1), .is_rand(0), .individually_accessible(0));
        endfunction
    endclass

`endif
