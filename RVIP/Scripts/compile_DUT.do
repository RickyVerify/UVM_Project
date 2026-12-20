# RTL DUT Compilation Script File
echo ""
echo "DUT Compilation Script v.1.0"
echo ""

# Disable echoing of every command
transcript off

# Invoke Global Parameters
do ./Global_PARAMS.do

echo "-----------------------------------------------------------"
echo " --> Compiled DUT Design files deleting...                 "
echo "-----------------------------------------------------------"

# Delete old DUT compiled libraries
file delete -force ./Libraries/DUT

echo "-----------------------------------------------------------"
echo " --> Mapping DUT Libraries...                              "
echo "-----------------------------------------------------------"

# Create Libraries folder, if this doesn't exist
if {[file exists ./Libraries/] == 0} {
    file mkdir ./Libraries
}
if {[file exists ./Libraries/DUT] == 0} {
    file mkdir ./Libraries/DUT
}

vlib ./Libraries/DUT
vmap DUT ./Libraries/DUT

echo "-----------------------------------------------------------"
echo " --> DUT Design files compilation...                       "
echo "-----------------------------------------------------------"

vlog {*}${COV_OPT} -work DUT "./Modules/Device_Modules/Design.sv"

echo "-----------------------------------------------------------"
echo " --> DUT Design files compilation...                       "
echo "-----------------------------------------------------------"
