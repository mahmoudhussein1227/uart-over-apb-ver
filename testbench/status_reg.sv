`ifndef STATUS_REG_SV
    `define STATUS_REG_SV

    class status_reg extends uvm_reg;
        uvm_reg_field TX_BUSY;
        uvm_reg_field TX_FULL;
        uvm_reg_field RX_VALID;
        uvm_reg_field RX_FULL;
        uvm_reg_field OVERRUN;
        uvm_reg_field FRAMING_ERROR;
        uvm_reg_field PARITY_ERROR;
        uvm_reg_field CFG_PENDING;
        uvm_reg_field CTS_ACTIVE;
        uvm_reg_field RTS_ACTIVE;

        `uvm_object_utils(status_reg)
        function new(string name = "");
            super.new(.name(name),
                      .n_bits(32),
                      .has_coverage(UVM_NO_COVERAGE));
        endfunction

        virtual function void build();
            TX_BUSY = uvm_reg_field::type_id::create(.name("TX_BUSY"), .parent(null), .contxt(get_full_name()));
            TX_FULL = uvm_reg_field::type_id::create(.name("TX_FULL"), .parent(null), .contxt(get_full_name()));
            RX_VALID = uvm_reg_field::type_id::create(.name("RX_VALID"), .parent(null), .contxt(get_full_name()));
            RX_FULL = uvm_reg_field::type_id::create(.name("RX_FULL"), .parent(null), .contxt(get_full_name()));
            OVERRUN = uvm_reg_field::type_id::create(.name("OVERRUN"), .parent(null), .contxt(get_full_name()));
            FRAMING_ERROR = uvm_reg_field::type_id::create(.name("FRAMING_ERROR"), .parent(null), .contxt(get_full_name()));
            PARITY_ERROR = uvm_reg_field::type_id::create(.name("PARITY_ERROR"), .parent(null), .contxt(get_full_name()));
            CFG_PENDING = uvm_reg_field::type_id::create(.name("CFG_PENDING"), .parent(null), .contxt(get_full_name()));
            CTS_ACTIVE = uvm_reg_field::type_id::create(.name("CTS_ACTIVE"), .parent(null), .contxt(get_full_name()));
            RTS_ACTIVE = uvm_reg_field::type_id::create(.name("RTS_ACTIVE"), .parent(null), .contxt(get_full_name()));

            TX_BUSY.configure(.parent(this), .size(1), .lsb_pos(0), .access("RO"), .volatile(1), .reset(0), .has_reset(1), .is_rand(0), .individually_accessible(0));
            TX_FULL.configure(.parent(this), .size(1), .lsb_pos(1), .access("RO"), .volatile(1), .reset(0), .has_reset(1), .is_rand(0), .individually_accessible(0));
            RX_VALID.configure(.parent(this), .size(1), .lsb_pos(2), .access("RO"), .volatile(1), .reset(0), .has_reset(1), .is_rand(0), .individually_accessible(0));
            RX_FULL.configure(.parent(this), .size(1), .lsb_pos(3), .access("RO"), .volatile(1), .reset(0), .has_reset(1), .is_rand(0), .individually_accessible(0));
            OVERRUN.configure(.parent(this), .size(1), .lsb_pos(4), .access("W1C"), .volatile(1), .reset(0), .has_reset(1), .is_rand(0), .individually_accessible(0));
            FRAMING_ERROR.configure(.parent(this), .size(1), .lsb_pos(5), .access("W1C"), .volatile(1), .reset(0), .has_reset(1), .is_rand(0), .individually_accessible(0));
            PARITY_ERROR.configure(.parent(this), .size(1), .lsb_pos(6), .access("W1C"), .volatile(1), .reset(0), .has_reset(1), .is_rand(0), .individually_accessible(0));
            CFG_PENDING.configure(.parent(this), .size(1), .lsb_pos(7), .access("RO"), .volatile(1), .reset(0), .has_reset(1), .is_rand(0), .individually_accessible(0));
            CTS_ACTIVE.configure(.parent(this), .size(1), .lsb_pos(8), .access("RO"), .volatile(1), .reset(0), .has_reset(1), .is_rand(0), .individually_accessible(0));
            RTS_ACTIVE.configure(.parent(this), .size(1), .lsb_pos(9), .access("RO"), .volatile(1), .reset(0), .has_reset(1), .is_rand(0), .individually_accessible(0));
        endfunction
    endclass

`endif
