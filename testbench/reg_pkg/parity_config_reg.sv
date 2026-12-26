`ifndef PARITY_CONFIG_REG_SV
    `define PARITY_CONFIG_REG_SV

    class parity_config_reg extends uvm_reg;
        rand uvm_reg_field PARITY;

        `uvm_object_utils(parity_config_reg)
        function new(string name = "");
            super.new(.name(name),
                      .n_bits(32),
                      .has_coverage(UVM_NO_COVERAGE));
        endfunction

        virtual function void build();
            PARITY = uvm_reg_field::type_id::create(.name("PARITY"),
                                                    .parent(null),
                                                    .contxt(get_full_name()));
            PARITY.configure(.parent(this),
                             .size(2),
                             .lsb_pos(0),
                             .access("RW"),
                             .volatile(0),
                             .reset(0),
                             .has_reset(1),
                             .is_rand(1),
                             .individually_accessible(0));
        endfunction
    endclass

`endif
