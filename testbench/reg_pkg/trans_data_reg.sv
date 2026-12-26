`ifndef TRANS_DATA_REG_SV
    `define TRANS_DATA_REG_SV

    class trans_data_reg extends uvm_reg;
        rand uvm_reg_field DATA_LANE_0;
        rand uvm_reg_field DATA_LANE_1;
        rand uvm_reg_field DATA_LANE_2;
        rand uvm_reg_field DATA_LANE_3;

        `uvm_object_utils(trans_data_reg)
        function new(string name = "");
            super.new(.name(name),
                      .n_bits(32),
                      .has_coverage(UVM_NO_COVERAGE));
        endfunction

        virtual function void build();
            DATA_LANE_0 = uvm_reg_field::type_id::create(.name("DATA_LANE_0"),
                                                        .parent(null),
                                                        .contxt(get_full_name()));
            DATA_LANE_0.configure(.parent(this),
                                 .size(8),
                                 .lsb_pos(0),
                                 .access("WO"),
                                 .volatile(0),
                                 .reset(0),
                                 .has_reset(0),
                                 .is_rand(1),
                                 .individually_accessible(1));

                                 
                                    
            DATA_LANE_1 = uvm_reg_field::type_id::create(.name("DATA_LANE_1"),
                                                        .parent(null),
                                                        .contxt(get_full_name()));
            DATA_LANE_1.configure(.parent(this),
                                 .size(8),
                                 .lsb_pos(8),
                                 .access("WO"),
                                 .volatile(0),
                                 .reset(0),
                                 .has_reset(0),
                                 .is_rand(1),
                                 .individually_accessible(1));

            DATA_LANE_2 = uvm_reg_field::type_id::create(.name("DATA_LANE_2"),
                                                        .parent(null),
                                                        .contxt(get_full_name()));
            DATA_LANE_2.configure(.parent(this),
                                 .size(8),
                                 .lsb_pos(16),
                                 .access("WO"),
                                 .volatile(0),
                                 .reset(0),
                                 .has_reset(0),
                                 .is_rand(1),
                                 .individually_accessible(1));

            DATA_LANE_3 = uvm_reg_field::type_id::create(.name("DATA_LANE_3"),
                                                        .parent(null),
                                                        .contxt(get_full_name()));
            DATA_LANE_3.configure(.parent(this),
                                 .size(8),
                                 .lsb_pos(24),
                                 .access("WO"),
                                 .volatile(0),
                                 .reset(0),
                                 .has_reset(0),
                                 .is_rand(1),
                                 .individually_accessible(1));
        endfunction
    endclass

`endif
