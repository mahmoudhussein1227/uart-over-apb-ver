`ifndef CONTROL_REG_SV
    `define CONTROL_REG_SV

    class control_reg extends uvm_reg;
        rand uvm_reg_field TX_ENABLE;
        rand uvm_reg_field RX_ENABLE;
        rand uvm_reg_field LOOPBACK;
        rand uvm_reg_field FLOW_CTRL_EN;

        `uvm_object_utils(control_reg)
        function new(string name = "");
            super.new(.name(name),
                      .n_bits(32),
                      .has_coverage(UVM_NO_COVERAGE));
        endfunction

        virtual function void build();
            TX_ENABLE = uvm_reg_field::type_id::create(.name("TX_ENABLE"), .parent(null), .contxt(get_full_name()));
            RX_ENABLE = uvm_reg_field::type_id::create(.name("RX_ENABLE"), .parent(null), .contxt(get_full_name()));
            LOOPBACK = uvm_reg_field::type_id::create(.name("LOOPBACK"), .parent(null), .contxt(get_full_name()));
            FLOW_CTRL_EN = uvm_reg_field::type_id::create(.name("FLOW_CTRL_EN"), .parent(null), .contxt(get_full_name()));

            TX_ENABLE.configure(.parent(this), .size(1), .lsb_pos(0), .access("RW"), .volatile(0), .reset(1), .has_reset(1), .is_rand(1), .individually_accessible(0));
            RX_ENABLE.configure(.parent(this), .size(1), .lsb_pos(1), .access("RW"), .volatile(0), .reset(1), .has_reset(1), .is_rand(1), .individually_accessible(0));
            LOOPBACK.configure(.parent(this), .size(1), .lsb_pos(2), .access("RW"), .volatile(0), .reset(0), .has_reset(1), .is_rand(1), .individually_accessible(0));
            FLOW_CTRL_EN.configure(.parent(this), .size(1), .lsb_pos(3), .access("RW"), .volatile(0), .reset(0), .has_reset(1), .is_rand(1), .individually_accessible(0));
        endfunction
    endclass

`endif
