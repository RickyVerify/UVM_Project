# Overall report generation script
echo ""
echo "Generate Overall Report Script v.1.0"
echo ""

# Load parameters
do Global_PARAMS.do

# Create counters for passed, failed and not executed test cases
quietly set count_passed 0
quietly set count_failed 0
quietly set count_unexec 0

# Initialize the selected test type (-1 means invalid selection)
quietly set TEST_TYPE "-1"

# If no argument is given, the script generates the report for all tests;
# otherwise, only for the selected type
if {$argc == 0} {
    quietly set TEST_TYPE "ALL"
} elseif {$argc == 1} {
    quietly set index [lsearch $filters $1]
    if {$index == -1} {
        echo ""
        echo "ERROR: Unknown test case type. Available test case types are:"
        foreach filter $filters {
            echo $filter
            echo ""
        }
    } else {
        quietly set TEST_TYPE [lindex $filters $index]
    }
} else {
    echo ""
    echo "----------------------------------------------------"
    echo "                    --> ERROR <--                   "
    echo "              WRONG NUMBER OF ARGUMENTS             "
    echo "----------------------------------------------------"
    echo ""
}

if {${TEST_TYPE} != "-1"} {
    # Delete the report file if it exists, then create a new overall report
    quietly set report_filename "Overall_Report_${TEST_TYPE}_Test_Cases.txt"
    if {[file exists $report_filename]} {
        file delete ${report_filename}
    }
    quietly set report [open ./${report_filename} w+]

    # Create the title
    puts $report [string repeat "#" $title_length]
    quietly set title " Overall Report - ${TEST_TYPE} Test Cases "
    quietly set text_title_length [string length $title]
    quietly set difference [expr  $title_length - $text_title_length]
    if {$difference % 2} {
        puts $report "[string repeat "#" [expr $difference / 2]]${title}[string repeat "#" [expr $difference / 2 + 1]]"
    } else {
        puts $report "[string repeat "#" [expr $difference / 2]]${title}[string repeat "#" [expr $difference / 2]]"
    }
    puts $report [string repeat "#"  $title_length]
    puts $report ""

    # Create the table header
    puts $report "|${col_decoration}|[string repeat "|${col_decoration}" ${result_num}]|"
    quietly set width [expr [string length $col_decoration] - 1]
    quietly set fmt "%-${width}s"
    quietly set line [format "| ${fmt}|" "Test Case Name"]
    foreach log_header $log_headers {
        append line [format "| ${fmt}" $log_header]
    }
    puts $report "${line}|"
    puts $report "|${col_decoration}|[string repeat "|${col_decoration}" ${result_num}]|"
    puts $report "|${col_decoration}|[string repeat "|${col_decoration}" ${result_num}]|"

    # Retrieve the number and the list of test case folders
    if {${TEST_TYPE} == "ALL"} {
        quietly set tc_list [glob -type d ./${test_cases_path}/*]
    } else {
        quietly set tc_list [glob -type d ./${test_cases_path}/*${TEST_TYPE}*]
    }
    quietly set test_n [llength $tc_list]

    foreach test_case_dir $tc_list {
        quietly set test_case [file tail $test_case_dir]
        echo "----------------------------------------------------"
        echo " --> $test_case folder found...                     "
        echo "----------------------------------------------------"

        quietly set line [format "| ${fmt}|" $test_case]
        quietly set isunexecuted 0
        quietly set isfailed 0

        # Check test results. If the first (main) result file is missing the test is counted as
        # not executed. If at least one of the result files is FAILED the test is counted as failed
        # otherwise, the test is passed.
        # A result file is failed when one of its lines matches the error_mark pattern or if none
        # of its lines matches the completion_mark
        for {quietly set i 0} {$i < $result_num} {incr i} {
            quietly set result_sfx [lindex $result_sfxs $i]
            if {[file exists ${test_cases_path}/${test_case}/${test_case}${result_sfx}]} {
                quietly set completion_mark [lindex $completion_marks $i]
                quietly set error_mark [lindex $error_marks $i]
                quietly set result_file [open ${test_cases_path}/${test_case}/${test_case}${result_sfx} r]
                quietly set result "PASSED"
                if {$completion_mark == ""} {
                    quietly set iscomplete 1
                    while {[gets $result_file data] >= 0} {
                        if {[string match -nocase *${error_mark}* $data]} {
                            quietly set result "FAILED"
                            quietly set isfailed 1
                            break
                        }
                    }
                } else {
                    quietly set iscomplete 0
                    while {[gets $result_file data] >= 0} {
                        if {[string match -nocase *${error_mark}* $data]} {
                            quietly set result "FAILED"
                            quietly set isfailed 1
                            break
                        } elseif {[string match -nocase *${completion_mark}* $data]} {
                            quietly set iscomplete 1
                        }
                    }
                    if {$iscomplete == 0} {
                        quietly set result "FAILED"
                        quietly set isfailed 1
                    }
                }
                close $result_file

            } else {
                quietly set result [lindex $unexecuted_strings $i]
                if {$i == 0} {quietly set isunexecuted 1}
            }
            append line [format "| ${fmt}" $result]
        }

        if {$isunexecuted == 1} {
            incr count_unexec
        } elseif {$isfailed == 1} {
            incr count_failed
        } else {
            incr count_passed
        }

        puts $report "${line}|"
        puts $report "|${col_decoration}|[string repeat "|${col_decoration}" ${result_num}]|"
    }
    puts $report ""
    puts $report ""
    puts $report "TEST COUNT           : ${test_n}"
    puts $report "PASSED TEST COUNT    : ${count_passed}"
    puts $report "FAILED TEST COUNT    : ${count_failed}"
    puts $report "UNEXECUTED TEST COUNT: ${count_unexec}"

    close $report

    echo "----------------------------------------------------"
    echo " --> Overall report generation completed.           "
    echo "----------------------------------------------------"
}
