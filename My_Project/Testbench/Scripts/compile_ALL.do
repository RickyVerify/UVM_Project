# Compilation Script File
echo ""
echo "Compilation Script v.1.0"
echo ""

# Disable echoing of every command
transcript off

# Modalità loopback: il DUT non viene compilato
# do ./Scripts/compile_DUT.do

# Compile TB
do ./Scripts/compile_TB.do
