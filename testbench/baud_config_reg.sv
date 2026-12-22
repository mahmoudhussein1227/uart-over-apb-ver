`ifndef BAUD_CONFIG_REG_SV
    `define BAUD_CONFIG_REG_SV

    class baud_config_reg extends uvm_reg;
        // fields 
        rand uvm_reg_field BAUD_RATE;

        `uvm_object_utils(baud_config_reg)
        function new(string name = "");
            super.new(.name(name) , 
                      .n_bits(32),
                      .has_coverage(UVM_NO_COVERAGE));
        endfunction

        virtual function void build();
            BAUD_RATE = uvm_reg_field::type_id::create(.name("BAUD_RATE"),
                                                       .parent(null),
                                                       .contxt(get_full_name()));
            BAUD_RATE.configure(.parent(this),
                                .size(17),
                                .lsb_pos(0),
                                .access("RW"),
                                .volatile(0),
                                .reset(9600),
                                .has_reset(1),
                                .is_rand(1),
                                .individually_accessible(0));
        endfunction
    endclass

`endif