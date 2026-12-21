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

vlog -sv -timescale "1ns/1ps" "+incdir+$proj_dir/testbench" "$proj_dir/testbench/testbench.sv"

vsim -gui -voptargs="+acc" -onfinish stop work.testbench +UVM_TESTNAME=uart_test_base
add wave -group "APB Interface" sim:/testbench/apb_intf/*
run -all
