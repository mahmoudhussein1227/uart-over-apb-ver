set proj_dir [pwd]
if {![file exists testbench/testbench.sv]} {
    if {[file exists ../testbench/testbench.sv]} {
        cd ..
        set proj_dir [pwd]
    } else {
        echo "ERROR: Cannot find testbench/testbench.sv"
        quit -f
    }
}

if {![file exists work]} {
    vlib work
}
vmap work work

vlog -sv -timescale "1ns/1ns" "+incdir+$proj_dir/rtl" -f "$proj_dir/rtl/files.list"

vlog -sv -timescale "1ns/1ns" "+incdir+$proj_dir/testbench" "+incdir+$proj_dir/testbench/base_agent_pkg" "+incdir+$proj_dir/testbench/apb_agent_pkg" "+incdir+$proj_dir/testbench/tx_agent_pkg" "+incdir+$proj_dir/testbench/rx_agent_pkg" "+incdir+$proj_dir/testbench/reg_pkg" "$proj_dir/testbench/testbench.sv"

vsim -gui -voptargs="+acc" -onfinish stop work.testbench +UVM_TESTNAME=uart_test_base
add wave -noupdate -group "APB Interface" \
    sim:/testbench/apb_intf/pclk \
    sim:/testbench/apb_intf/presetn \
    sim:/testbench/apb_intf/psel \
    sim:/testbench/apb_intf/penable \
    sim:/testbench/apb_intf/pwrite \
    sim:/testbench/apb_intf/paddr \
    sim:/testbench/apb_intf/pwdata \
    sim:/testbench/apb_intf/pstrb \
    sim:/testbench/apb_intf/pprot \
    sim:/testbench/apb_intf/prdata \
    sim:/testbench/apb_intf/pready \
    sim:/testbench/apb_intf/pslverr
run -all
