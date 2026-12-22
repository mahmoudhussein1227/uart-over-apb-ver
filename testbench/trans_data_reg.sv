`ifndef TRANS_DATA_REG_SV
    `define TRANS_DATA_REG_SV

    class trans_data_reg extends uvm_reg;
        rand uvm_reg_field TRANS_DATA;

        `uvm_object_utils(trans_data_reg)
        function new(string name = "");
            super.new(.name(name),
                      .n_bits(32),
                      .has_coverage(UVM_NO_COVERAGE));
        endfunction

        virtual function void build();
            TRANS_DATA = uvm_reg_field::type_id::create(.name("TRANS_DATA"),
                                                        .parent(null),
                                                        .contxt(get_full_name()));
            TRANS_DATA.configure(.parent(this),
                                 .size(32),
                                 .lsb_pos(0),
                                 .access("WO"),
                                 .volatile(1),
                                 .reset(0),
                                 .has_reset(0),
                                 .is_rand(1),
                                 .individually_accessible(1));
        endfunction
    endclass

`endif
