`include "test_pkg.sv"
`include "uvm_macros.svh"

module testbench;
    import uvm_pkg::*;
    import test_pkg::*;
    logic pclk = 1'b0;

    apb_if apb_intf (
        .pclk(pclk)
    );

    initial begin
        forever #500ns pclk = ~pclk;
    end

    initial begin
        uvm_resource_db#(virtual apb_if)::set(
            "ANY::*",
            "apb_vif",
            apb_intf
        );

        run_test();
    end
endmodule