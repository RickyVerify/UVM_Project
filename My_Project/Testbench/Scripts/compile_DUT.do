# RTL DUT Compilation Script File
echo ""
echo "DUT Compilation Script v.1.0"
echo ""

# Disable echoing of every command
transcript off

# Invoke Global Parameters
do ./Scripts/Global_PARAMS.do

echo "-----------------------------------------------------------"
echo " --> Compiled DUT Design files deleting...                 "
echo "-----------------------------------------------------------"

file delete -force ./Libraries/DUT

if {[file exists ./Libraries/] == 0} {
    file mkdir ./Libraries
}

vlib ./Libraries/DUT
vmap DUT ./Libraries/DUT

echo "-----------------------------------------------------------"
echo " --> DUT Design files compilation (Project/)  "
echo "-----------------------------------------------------------"

vcom -2008 {*}${COV_OPT} -work DUT "../Project/fpga_top.vhd"

echo "-----------------------------------------------------------"
echo " --> DUT Design files compiled!                            "
echo "-----------------------------------------------------------"
