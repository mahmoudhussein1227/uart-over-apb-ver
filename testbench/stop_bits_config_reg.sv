`ifndef STOP_BITS_CONFIG_REG_SV
    `define STOP_BITS_CONFIG_REG_SV

    class stop_bits_config_reg extends uvm_reg;
        rand uvm_reg_field STOP_BITS;

        `uvm_object_utils(stop_bits_config_reg)
        function new(string name = "");
            super.new(.name(name),
                      .n_bits(32),
                      .has_coverage(UVM_NO_COVERAGE));
        endfunction

        virtual function void build();
            STOP_BITS = uvm_reg_field::type_id::create(.name("STOP_BITS"),
                                                       .parent(null),
                                                       .contxt(get_full_name()));
            STOP_BITS.configure(.parent(this),
                                .size(1),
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
