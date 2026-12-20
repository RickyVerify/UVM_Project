# TB Compilation Script File
echo ""
echo "TB Compilation Script v.1.0"
echo ""

# Disable echoing of every command
transcript off

# Invoke Global Parameters
do ./Scripts/Global_PARAMS.do

echo "----------------------------------------------"
echo " --> Deleting Existing Test-Bench Libraries..."
echo "----------------------------------------------"

file delete -force ./Libraries/TB

if {[file exists ./Libraries/] == 0} {
    file mkdir ./Libraries
}

vlib ./Libraries/TB
vmap TB ./Libraries/TB

echo "----------------------------------------------"
echo " --> Device Modules compilation...            "
echo "----------------------------------------------"

# vlog -work TB "./Modules/Devices_Modules/<modello>.v"
# vcom -work TB "./Modules/Devices_Modules/<modello>.vhd"

echo "----------------------------------------------"
echo " --> UVM Agents compilation...                "
echo "----------------------------------------------"

vlog {*}${TB_VLOG_OPT} -work TB "./Modules/UVM_Agent/AXI4_Common/AXI4_Types_pkg.sv"
vlog {*}${TB_VLOG_OPT} -work TB "./Modules/UVM_Agent/AXI4_M0_Agent/AXI4_M0_if.sv"
vlog {*}${TB_VLOG_OPT} -work TB "./Modules/UVM_Agent/AXI4_S0_Agent/AXI4_S0_if.sv"
vlog {*}${TB_VLOG_OPT} -work TB "./Modules/UVM_Agent/AXI4_M0_Agent/AXI4_M0_pkg.sv"
vlog {*}${TB_VLOG_OPT} -work TB "./Modules/UVM_Agent/AXI4_S0_Agent/AXI4_S0_pkg.sv"

echo "----------------------------------------------"
echo " --> UVM Environment compilation...           "
echo "----------------------------------------------"

vlog {*}${TB_VLOG_OPT} -work TB "./Modules/TB_pkg.sv"
vlog {*}${TB_VLOG_OPT} -work TB "./Modules/Top_TB.sv"

echo "----------------------------------------------"
echo " --> Test-Bench files compiled!               "
echo "----------------------------------------------"
