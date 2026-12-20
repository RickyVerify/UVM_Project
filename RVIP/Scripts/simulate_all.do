# RTL Simulate All Script File
echo ""
echo "Simulate All Script v.1.1"
echo ""

# Disable echoing of every command
transcript off

# Invoke Global Parameters
do ./Global_PARAMS.do

if {$argc == 0} {

    # Set Sim TYPE
    quietly set TEST_TYPE "ALL"

} elseif {$argc == 1 && ([lsearch {AXI4_Lite} $1] != -1)} {

    # Set Sim TYPE
    quietly set TEST_TYPE $1

} else {

    # Set ERROR flag
    quietly set TEST_TYPE "ERROR"

    echo ""
    echo "----------------------------------------------------"
    echo "                    --> ERROR <--                   "
    echo "               WRONG NUMBER OF ARGUMENT             "
    echo "----------------------------------------------------"
    echo ""
    echo "The following variable is necessary:                "
    echo "   -     AXI4_Lite"
    echo ""
    echo "The following TEST CASE(s) are available:"

    return
}

if {${TEST_TYPE} != "ERROR"} {

    echo "----------------------------------------------------"
    echo " --> Simulation of ${TEST_TYPE} tests started...    "
    echo "----------------------------------------------------"

    # Retrieve test case folders
    if {${TEST_TYPE} == "ALL"} {
        quietly set tc_list [glob -type d ./Test_Cases/*]
    } else {
        quietly set tc_list [glob -type d ./Test_Cases/${TEST_TYPE}_*]
    }
    quietly set test_n [llength $tc_list]

    # Run all the tests discovered
    for {set i 0} {$i < ${test_n}} {incr i} {

        # Retrieve current test path
        quietly set current_tc_path [lindex ${tc_list} $i]

        # Extract only folder name
        quietly set parts_path [split ${current_tc_path} "/"]
        quietly set current_tc [lindex ${parts_path} end]

        # Split folder by "_"
        quietly set parts [split $current_tc "_"]

        # Find index of word TEST
        quietly set test_index [lsearch $parts "TEST"]

        # Module name = first element
        quietly set main [lindex $parts 0]

        # Extra tags = elements between main and TEST
        quietly set extra [lrange $parts 1 [expr {$test_index - 1}]]

        # Test number = everything after TEST joined with "_"
        quietly set num [join [lrange $parts [expr {$test_index + 1}] end] "_"]

        # Build full formatted argument list
        quietly set formatted_tc [list $main $num]

        foreach tag $extra {
            lappend formatted_tc $tag
        }

        # Launch simulation...
        do ./Scripts/Simulate_Single.do {*}$formatted_tc
    }

    # Generate Overall Test Report file(s)
    if {${TEST_TYPE} == "ALL"} {
        do ./Scripts/Overal_Report.do
    } else {
        do ./Scripts/Overal_Report.do ${TEST_TYPE}
    }

    echo "----------------------------------------------------"
    echo " --> ${TEST_TYPE} Simulations Ended...              "
    echo "----------------------------------------------------"
}
