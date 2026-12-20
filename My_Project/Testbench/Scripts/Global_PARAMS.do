# Global Parameters Script File
echo ""
echo "Global Parameters Script v.1.0"
echo ""

# NOTA: tutti gli script vanno lanciati con la cartella Testbench come directory di lavoro
#   cd <percorso>/Testbench
#   do ./Scripts/compile_ALL.do
#   do ./Scripts/Simulate_Single.do <TEST_CASE>

# Simulation
#-----------------------------------------------
# Libraries
quietly set TB_used_libraries  "-L TB"
quietly set DUT_used_libraries ""

# TB Top-Level
quietly set TOP_TB_NAME "Top_TB"
quietly set TB_LIB "TB"

# DUT Top-Level (PORT MAP name as instanziated inside in the TB Top-Level)
quietly set TOP_FPGA_NAME "DUT"

# Simulation Resolution
quietly set time_res "-t 1ps"

# Coverage Options
quietly set COV_OPT "-nofsmresettrans -cover sbf -coveropt 1"

# Enable/disable Simulation Coverage Collection
quietly set coverage_en "-coverage"

# TB vlog options (include path relativo a Testbench)
quietly set TB_VLOG_OPT "-sv +incdir+./"

# Path to test cases
quietly set test_cases_path "./Test_Cases"

# Agents (filtri per Simulate_All)
quietly set agent_list {AXI4_M0 AXI4_S0}
