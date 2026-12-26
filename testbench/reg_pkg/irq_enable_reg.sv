`ifndef IRQ_ENABLE_REG_SV
    `define IRQ_ENABLE_REG_SV

    class irq_enable_reg extends uvm_reg;
        rand uvm_reg_field TX_EMPTY;
        rand uvm_reg_field RX_VALID;
        rand uvm_reg_field ERROR;

        `uvm_object_utils(irq_enable_reg)
        function new(string name = "");
            super.new(.name(name),
                      .n_bits(32),
                      .has_coverage(UVM_NO_COVERAGE));
        endfunction

        virtual function void build();
            TX_EMPTY = uvm_reg_field::type_id::create(.name("TX_EMPTY"), .parent(null), .contxt(get_full_name()));
            RX_VALID = uvm_reg_field::type_id::create(.name("RX_VALID"), .parent(null), .contxt(get_full_name()));
            ERROR = uvm_reg_field::type_id::create(.name("ERROR"), .parent(null), .contxt(get_full_name()));

            TX_EMPTY.configure(.parent(this), .size(1), .lsb_pos(0), .access("RW"), .volatile(0), .reset(0), .has_reset(1), .is_rand(1), .individually_accessible(0));
            RX_VALID.configure(.parent(this), .size(1), .lsb_pos(1), .access("RW"), .volatile(0), .reset(0), .has_reset(1), .is_rand(1), .individually_accessible(0));
            ERROR.configure(.parent(this), .size(1), .lsb_pos(2), .access("RW"), .volatile(0), .reset(0), .has_reset(1), .is_rand(1), .individually_accessible(0));
        endfunction
    endclass

`endif
