`ifndef UART_REG_PREDICTOR_SV
    `define UART_REG_PREDICTOR_SV

    class uart_reg_predictor extends uvm_reg_predictor#(.BUSTYPE(apb_item_mon));
        int unsigned legal_baud[8];
        `uvm_component_utils(uart_reg_predictor)
        function new(string name = "" , uvm_component parent = null);
            super.new(name , parent);
            legal_baud[0] = 4800;
            legal_baud[1] = 9600;
            legal_baud[2] = 14400;
            legal_baud[3] = 19200;
            legal_baud[4] = 38400;
            legal_baud[5] = 57600;
            legal_baud[6] = 115200;
            legal_baud[7] = 128000;

        endfunction

        virtual function uvm_status_e get_exp_response(uvm_reg_bus_op op);
            uvm_reg register; 
            register = map.get_reg_by_offset(op.addr);
            if(register == null)begin
                return UVM_NOT_OK;
            end
            else begin
                if(op.kind == UVM_WRITE)begin
                    if(register.get_rights() == "RO")begin
                        return UVM_NOT_OK;
                    end
                end
                else begin
                    if(register.get_rights() == "WO")begin
                        return UVM_NOT_OK;
                    end
                end

                if(register.get_name() == "BAUD_CONFIG") begin
                    bit legal;
                    legal = 0;
                    foreach (legal_baud[i]) begin
                        if (op.data == legal_baud[i]) begin
                            legal = 1;
                            break;
                        end
                    end
                    if (!legal) begin
                        return UVM_NOT_OK;
                    end
                end

            end
            return UVM_IS_OK;
        endfunction

        virtual function void write(apb_item_mon tr);
            uvm_reg_bus_op op;
            adapter.bus2reg(tr , op);
            if(get_exp_response(op) == UVM_IS_OK)begin
                `uvm_info("REG_PREDICTOR" , "the transaction is legal" , UVM_LOW)
                super.write(tr);  
            end
            
        endfunction
    endclass

`endif