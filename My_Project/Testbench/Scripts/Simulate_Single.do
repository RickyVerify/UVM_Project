# RTL Simulate Single Test Case Script File
echo ""
echo "Simulate Single Test Case Script v.1.1"
echo ""
# Uso:
#   do ./Scripts/Simulate_Single.do <TEST_CASE_NAME>        (es. AXI4_M0_TEST_01)
#   do ./Scripts/Simulate_Single.do <AGENT> <NUMBER>        (es. AXI4_M0 01 -> AXI4_M0_TEST_01)

# Disable echoing of every command
transcript off

# Invoke Global Parameters
do ./Scripts/Global_PARAMS.do

# Exit from previous simulation (if any)
quit -sim

if {$argc == 1 || $argc == 2} {

    if {$argc == 1} {
        quietly set TEST_CASE_NAME $1
    } else {
        quietly set UVM_DIRNAME $1
        quietly set NUMBER_TEST $2
        quietly set TEST_CASE_NAME ${UVM_DIRNAME}_TEST_${NUMBER_TEST}
    }
    quietly set TC_DIR ./Test_Cases/${TEST_CASE_NAME}

    # Delete (if exists) old simulation output files
    file delete -force ${TC_DIR}/${TEST_CASE_NAME}_transcript.txt
    file delete -force ${TC_DIR}/${TEST_CASE_NAME}_wave_output.wlf
    file delete -force ${TC_DIR}/${TEST_CASE_NAME}_report.txt
    file delete -force ${TC_DIR}/${TEST_CASE_NAME}_coverage.ucdb

    # Check existence of Test Class file
    if {[file exists ${TC_DIR}/${TEST_CASE_NAME}.sv] == 0} {
        echo "--------------------------------------------------------------"
        echo "                      --> ERROR <--                           "
        echo " ${TEST_CASE_NAME}: Test Class File Not Found                "
        echo "--------------------------------------------------------------"
        return
    } else {
        file copy -force ${TC_DIR}/${TEST_CASE_NAME}.sv ./Modules/Test.sv
    }

    # Check existence of Sequence Class file
    if {[file exists ${TC_DIR}/${TEST_CASE_NAME}_Sequence.sv] == 0} {
        echo "--------------------------------------------------------------"
        echo "                      --> ERROR <--                           "
        echo " ${TEST_CASE_NAME}: Sequence Class File Not Found            "
        echo "--------------------------------------------------------------"
        return
    } else {
        file copy -force ${TC_DIR}/${TEST_CASE_NAME}_Sequence.sv ./Modules/Sequence.sv
    }

    # Check Waves file
    if {[file exists ${TC_DIR}/${TEST_CASE_NAME}_wave.do] == 0} {
        echo "--------------------------------------------------------------"
        echo "                    --> ERROR <--                             "
        echo " ${TEST_CASE_NAME}: Waves File Not Found                     "
        echo "--------------------------------------------------------------"
        return
    }

    echo "------------------------------------------------------------------"
    echo " --> UVM Testbench files compilation for the ${TEST_CASE_NAME}..."
    echo "------------------------------------------------------------------"

    vlog {*}${TB_VLOG_OPT} -work TB "./Modules/TB_pkg.sv"
    vlog {*}${TB_VLOG_OPT} -work TB "./Modules/Top_TB.sv"

    echo "----------------------------------------------------"
    echo " --> Launch Simulation..."
    echo "----------------------------------------------------"

    vsim -voptargs="+acc" \
        -onfinish stop \
        {*}${time_res} \
        {*}${coverage_en} \
        {*}${TB_used_libraries} \
        {*}${DUT_used_libraries} \
        -sv_seed random \
        +UVM_TESTNAME=${TEST_CASE_NAME} \
        +UVM_VERBOSITY=UVM_MEDIUM \
        -wlf ${TC_DIR}/${TEST_CASE_NAME}_wave_output.wlf \
        ${TB_LIB}.${TOP_TB_NAME}

    # Open the wave window only in no-batch mode
    if {![batch_mode]} {
        do ${TC_DIR}/${TEST_CASE_NAME}_wave.do
    }

    # Set the Transcript/Console log file destination
    quietly set PrefMain(file) ${TC_DIR}/${TEST_CASE_NAME}_transcript.txt

    quietly set start_time [clock seconds]
    echo "Simulation Start Time: [clock format $start_time -format "%d-%m-%Y %H:%M:%S"]"

    quietly set NumericStdNoWarnings 1
    quietly set StdArithNoWarnings   1
    run 0 ps

    # Open the force file (if exists)
    if {[file exists ${TC_DIR}/${TEST_CASE_NAME}_force.do] == 1} {
        do ${TC_DIR}/${TEST_CASE_NAME}_force.do
    }

    # Run the simulation
    run -all

    quietly set end_time [clock seconds]
    echo "Simulation End Time: [clock format $end_time -format "%d-%m-%Y %H:%M:%S"]"
    quietly set elapsed_time [expr {$end_time - $start_time}]
    echo "Simulation Elapsed Time: [format "%d:%02d:%02d" [expr {$elapsed_time / 3600}] [expr {($elapsed_time % 3600) / 60}] [expr {$elapsed_time % 60}]]"

    # Restore default value for Transcript/Console log file
    quietly set PrefMain(file) transcript

    # Save current generated coverage *.ucdb file
    coverage save ${TC_DIR}/${TEST_CASE_NAME}_coverage.ucdb
} else {
    echo "----------------------------------------------------"
    echo "                    --> ERROR <--                   "
    echo "----------------------------------------------------"
    echo "The following TEST CASE(s) are available:"
    foreach tc [glob -nocomplain -type d ./Test_Cases/*] {
        echo "  - [file tail $tc]"
    }
    echo ""
    echo "Usage: do ./Scripts/Simulate_Single.do <TEST_CASE_NAME>"
}
