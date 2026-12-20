# TB Compilation Script File
echo ""
echo "TB Compilation Script v.1.0"
echo ""

# Disable echoing of every command
transcript off

# Invoke Global Parameters
do ./Global_PARAMS.do

echo "----------------------------------------------"
echo " --> Deleting Existing Test-Bench Libraies... "
echo "----------------------------------------------"

# Delete old TB compiled libraries
file delete -force ./Libraries/TB

echo "----------------------------------------------"
echo " --> Mapping Test-Bench Libraries...          "
echo "----------------------------------------------"

# Create Libraries folder, if this doesn't exist
if {[file exists ./Libraries/] == 0} {
    file mkdir ./Libraries
}
if {[file exists ./Libraries/TB] == 0} {
    file mkdir ./Libraries/TB
}

vlib ./Libraries/TB
vmap TB ./Libraries/TB

echo "----------------------------------------------"
echo " --> Test-Bench files compilation...          "
echo "----------------------------------------------"

# vlog -work TB "./Modules/Device_Modules/HI8444.v"
# vcom -work TB "./Modules/Device_Modules/MAX7301_DOUT_model.vhd"
#   .
#   .
#   .
echo "----------------------------------------------"
echo " --> Test-Bench files compiled!               "
echo "----------------------------------------------"
