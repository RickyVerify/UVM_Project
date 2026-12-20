# Compilation Script File
echo ""
echo "Compilation Script v.1.0"
echo ""

# Disable echoing of every command
transcript off

# Compile DUT
do compile_DUT.do

# Compile TB
do compile_TB.do
