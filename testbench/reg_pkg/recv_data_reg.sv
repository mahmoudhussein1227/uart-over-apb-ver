`ifndef RECV_DATA_REG_SV
    `define RECV_DATA_REG_SV

    class recv_data_reg extends uvm_reg;
        uvm_reg_field RECV_DATA;

        `uvm_object_utils(recv_data_reg)
        function new(string name = "");
            super.new(.name(name),
                      .n_bits(32),
                      .has_coverage(UVM_NO_COVERAGE));
        endfunction

        virtual function void build();
            RECV_DATA = uvm_reg_field::type_id::create(.name("RECV_DATA"),
                                                       .parent(null),
                                                       .contxt(get_full_name()));
            RECV_DATA.configure(.parent(this),
                                .size(32),
                                .lsb_pos(0),
                                .access("RO"),
                                .volatile(1),
                                .reset(0),
                                .has_reset(1),
                                .is_rand(0),
                                .individually_accessible(0));
        endfunction
    endclass

`endif
