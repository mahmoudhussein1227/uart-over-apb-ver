`ifndef UART_REG_BLOCK_SV
    `define UART_REG_BLOCK_SV

    class uart_reg_block extends uvm_reg_block;

        rand baud_config_reg      BAUD_CONFIG;
        rand frame_config_reg     FRAME_CONFIG;
        rand parity_config_reg    PARITY_CONFIG;
        rand stop_bits_config_reg STOP_BITS_CONFIG;
        rand trans_data_reg       TRANS_DATA;
        rand recv_data_reg        RECV_DATA;
        rand status_reg           STATUS;
        rand control_reg          CONTROL;
        rand irq_enable_reg       IRQ_ENABLE;
        rand irq_status_reg       IRQ_STATUS;
        rand fifo_level_reg       FIFO_LEVEL;
        rand feature_config_reg   FEATURE_CONFIG;

        `uvm_object_utils(uart_reg_block)

        function new(string name = "");
            super.new(.name(name),
                      .has_coverage(UVM_NO_COVERAGE));

        endfunction


        virtual function void build();
            default_map = create_map(.name("apb_reg_map"),
                                     .base_addr(0),
                                     .n_bytes(4),
                                     .endian(UVM_LITTLE_ENDIAN),
                                     .byte_addressing(0));

            BAUD_CONFIG = baud_config_reg::type_id::create(.name("BAUD_CONFIG"),
                                                           .contxt(get_full_name()));
            
            BAUD_CONFIG.configure(.blk_parent(this));
            BAUD_CONFIG.build();

            default_map.add_reg(.rg(BAUD_CONFIG), .offset('h00), .rights("RW"));

            FRAME_CONFIG = frame_config_reg::type_id::create(.name("FRAME_CONFIG"),
                                                             .contxt(get_full_name()));
            FRAME_CONFIG.configure(.blk_parent(this));
            FRAME_CONFIG.build();
            default_map.add_reg(.rg(FRAME_CONFIG), .offset('h04), .rights("RW"));

            PARITY_CONFIG = parity_config_reg::type_id::create(.name("PARITY_CONFIG"),
                                                               .contxt(get_full_name()));
            PARITY_CONFIG.configure(.blk_parent(this));
            PARITY_CONFIG.build();
            default_map.add_reg(.rg(PARITY_CONFIG), .offset('h08), .rights("RW"));

            STOP_BITS_CONFIG = stop_bits_config_reg::type_id::create(.name("STOP_BITS_CONFIG"),
                                                                     .contxt(get_full_name()));
            STOP_BITS_CONFIG.configure(.blk_parent(this));
            STOP_BITS_CONFIG.build();
            default_map.add_reg(.rg(STOP_BITS_CONFIG), .offset('h0C), .rights("RW"));

            TRANS_DATA = trans_data_reg::type_id::create(.name("TRANS_DATA"),
                                                         .contxt(get_full_name()));
            TRANS_DATA.configure(.blk_parent(this));
            TRANS_DATA.build();
            default_map.add_reg(.rg(TRANS_DATA), .offset('h10), .rights("WO"));

            RECV_DATA = recv_data_reg::type_id::create(.name("RECV_DATA"),
                                                       .contxt(get_full_name()));
            RECV_DATA.configure(.blk_parent(this));
            RECV_DATA.build();
            default_map.add_reg(.rg(RECV_DATA), .offset('h14), .rights("RO"));

            STATUS = status_reg::type_id::create(.name("STATUS"),
                                                 .contxt(get_full_name()));
            STATUS.configure(.blk_parent(this));
            STATUS.build();
            default_map.add_reg(.rg(STATUS), .offset('h18), .rights("RW"));

            CONTROL = control_reg::type_id::create(.name("CONTROL"),
                                                   .contxt(get_full_name()));
            CONTROL.configure(.blk_parent(this));
            CONTROL.build();
            default_map.add_reg(.rg(CONTROL), .offset('h1C), .rights("RW"));

            IRQ_ENABLE = irq_enable_reg::type_id::create(.name("IRQ_ENABLE"),
                                                         .contxt(get_full_name()));
            IRQ_ENABLE.configure(.blk_parent(this));
            IRQ_ENABLE.build();
            default_map.add_reg(.rg(IRQ_ENABLE), .offset('h20), .rights("RW"));

            IRQ_STATUS = irq_status_reg::type_id::create(.name("IRQ_STATUS"),
                                                         .contxt(get_full_name()));
            IRQ_STATUS.configure(.blk_parent(this));
            IRQ_STATUS.build();
            default_map.add_reg(.rg(IRQ_STATUS), .offset('h24), .rights("RW"));

            FIFO_LEVEL = fifo_level_reg::type_id::create(.name("FIFO_LEVEL"),
                                                         .contxt(get_full_name()));
            FIFO_LEVEL.configure(.blk_parent(this));
            FIFO_LEVEL.build();
            default_map.add_reg(.rg(FIFO_LEVEL), .offset('h28), .rights("RO"));

            FEATURE_CONFIG = feature_config_reg::type_id::create(.name("FEATURE_CONFIG"),
                                                                 .contxt(get_full_name()));
            FEATURE_CONFIG.configure(.blk_parent(this));
            FEATURE_CONFIG.build();
            default_map.add_reg(.rg(FEATURE_CONFIG), .offset('h2C), .rights("RW"));

        endfunction

    endclass

`endif