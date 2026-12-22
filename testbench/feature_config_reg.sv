`ifndef FEATURE_CONFIG_REG_SV
    `define FEATURE_CONFIG_REG_SV

    class feature_config_reg extends uvm_reg;
        rand uvm_reg_field HAS_LOOPBACK;
        uvm_reg_field RESERVED_1;
        rand uvm_reg_field HAS_FLOW_CTRL;
        uvm_reg_field RESERVED_3;
        rand uvm_reg_field REG_WAIT;

        `uvm_object_utils(feature_config_reg)
        function new(string name = "");
            super.new(.name(name),
                      .n_bits(32),
                      .has_coverage(UVM_NO_COVERAGE));
        endfunction

        virtual function void build();
            HAS_LOOPBACK = uvm_reg_field::type_id::create(.name("HAS_LOOPBACK"), .parent(null), .contxt(get_full_name()));
            HAS_FLOW_CTRL = uvm_reg_field::type_id::create(.name("HAS_FLOW_CTRL"), .parent(null), .contxt(get_full_name()));
            REG_WAIT = uvm_reg_field::type_id::create(.name("REG_WAIT"), .parent(null), .contxt(get_full_name()));
            
            HAS_LOOPBACK.configure(.parent(this), .size(1), .lsb_pos(0), .access("RW"), .volatile(0), .reset(1), .has_reset(1), .is_rand(1), .individually_accessible(0));            
            HAS_FLOW_CTRL.configure(.parent(this), .size(1), .lsb_pos(2), .access("RW"), .volatile(0), .reset(1), .has_reset(1), .is_rand(1), .individually_accessible(0));
            REG_WAIT.configure(.parent(this), .size(4), .lsb_pos(4), .access("RW"), .volatile(0), .reset(1), .has_reset(1), .is_rand(1), .individually_accessible(0));
        endfunction
    endclass

`endif
