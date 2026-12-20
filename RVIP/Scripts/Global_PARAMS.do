# Global Parameters Script File
echo ""
echo "Global Parameters Script v.1.0"
echo ""

# Simulation
#-----------------------------------------------
# Libraries
quietly set TB_used_libraries  "-L TB"
quietly set DUT_used_libraries "-L DUT"

# TB Top-Level
quietly set TOP_TB_NAME "Top_TB"
quietly set TB_LIB "TB"

# DUT Top-Level (PORT MAP name as instanziated inside in the TB Top-Level)
quietly set TOP_FPGA_NAME "AXI4_Lite"

# Simulation Resolution
quietly set time_res "-t 1ps"

# Coverage Options
quietly set COV_OPT "-nofsmresettrans -cover sbf -coveropt 1"

# Enable/disable Simulation Coverage Collection
quietly set coverage_en "-coverage"

# Overal Report
#-----------------------------------------------
# List of result file suffixes for each test
quietly set result_sfxs {"_report.txt"}

quietly set result_num [llength $result_sfxs]

# Column headers for the overall result log
quietly set log_headers {"Result"}

# Completion indicators expected in each file (use "" if not applicable)
quietly set completion_marks {"---             TEST END: " "" ""}

# Error indicators for each file
quietly set error_marks {"TEST FAIL"}

# Filters for test cases (exemple: {"ARINC" "DAIO" "MIL1553"})
quietly set filters {"AXI4_Lite"}

# Strings printed when a result file does not exist
quietly set unexecuted_strings {"NOT EXECUTED"}

# Path to test cases
quietly set test_cases_path "./Test_Cases"

# Column appearance (------------------------------)
quietly set col_decoration [string repeat "-" 30]

# Title length
quietly set title_length 71
