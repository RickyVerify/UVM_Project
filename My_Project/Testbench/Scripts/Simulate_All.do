# RTL Simulate All Script File
echo ""
echo "Simulate All Script v.1.1"
echo ""
# Uso:
#   do ./Scripts/Simulate_All.do            -> tutti i test case
#   do ./Scripts/Simulate_All.do <AGENT>    -> solo i test case che iniziano con <AGENT>_

transcript off
do ./Scripts/Global_PARAMS.do

if {$argc == 0} {
    quietly set TEST_TYPE "ALL"
    quietly set tc_list [lsort [glob -nocomplain -type d ./Test_Cases/*]]
} elseif {$argc == 1 && [lsearch $agent_list $1] != -1} {
    quietly set TEST_TYPE $1
    quietly set tc_list [lsort [glob -nocomplain -type d ./Test_Cases/${TEST_TYPE}_*]]
} else {
    echo "----------------------------------------------------"
    echo "                    --> ERROR <--                   "
    echo "----------------------------------------------------"
    echo "Argomento non valido. Agenti disponibili: $agent_list"
    return
}

echo "----------------------------------------------------"
echo " --> Simulation of ${TEST_TYPE} tests started...   "
echo "----------------------------------------------------"

foreach tc_path $tc_list {
    do ./Scripts/Simulate_Single.do [file tail $tc_path]
}

do ./Scripts/Overal_Report.do

echo "----------------------------------------------------"
echo " --> ${TEST_TYPE} Simulations Ended...             "
echo "----------------------------------------------------"
