`ifndef FRAME_CONFIG_REG_SV
    `define FRAME_CONFIG_REG_SV

    class frame_config_reg extends uvm_reg;
        rand uvm_reg_field DATA_BITS;

        `uvm_object_utils(frame_config_reg)
        function new(string name = "");
            super.new(.name(name),
                      .n_bits(32),
                      .has_coverage(UVM_NO_COVERAGE));
        endfunction

        virtual function void build();
            DATA_BITS = uvm_reg_field::type_id::create(.name("DATA_BITS"),
                                                       .parent(null),
                                                       .contxt(get_full_name()));
            DATA_BITS.configure(.parent(this),
                                .size(4),
                                .lsb_pos(0),
                                .access("RW"),
                                .volatile(0),
                                .reset(8),
                                .has_reset(1),
                                .is_rand(1),
                                .individually_accessible(0));
        endfunction
    endclass

`endif
