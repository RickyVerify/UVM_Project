# Overall Report Script File
echo ""
echo "Overall Report Script v.1.1"
echo ""

transcript off
do ./Scripts/Global_PARAMS.do

quietly set out_file ./Test_Cases/Overall_Report.txt
quietly set fo [open $out_file w]
quietly set n_pass 0
quietly set n_fail 0
quietly set n_none 0

puts $fo [string repeat "-" 71]
puts $fo [format " %-50s %s" "TEST CASE" "RESULT"]
puts $fo [string repeat "-" 71]

foreach tc_path [lsort [glob -nocomplain -type d ./Test_Cases/*]] {
    quietly set tc [file tail $tc_path]
    quietly set rpt ${tc_path}/${tc}_report.txt
    quietly set res "NOT EXECUTED"
    if {[file exists $rpt]} {
        quietly set fi [open $rpt r]
        quietly set txt [read $fi]
        close $fi
        if {[string first "TEST END: PASS" $txt] != -1} {
            quietly set res "PASS"
        } elseif {[string first "TEST END: FAIL" $txt] != -1} {
            quietly set res "FAIL"
        } else {
            quietly set res "INCOMPLETE"
        }
    }
    switch $res {
        "PASS"         { incr n_pass }
        "NOT EXECUTED" { incr n_none }
        default        { incr n_fail }
    }
    puts $fo [format " %-50s %s" $tc $res]
}

puts $fo [string repeat "-" 71]
puts $fo [format " PASS: %d   FAIL: %d   NOT EXECUTED: %d" $n_pass $n_fail $n_none]
puts $fo [string repeat "-" 71]
close $fo

# Merge coverage (if any)
quietly set ucdbs [glob -nocomplain ./Test_Cases/*/*_coverage.ucdb]
if {[llength $ucdbs] > 0} {
    vcover merge ./Test_Cases/Merged_Coverage.ucdb {*}$ucdbs
    vcover report -details -output ./Test_Cases/Coverage_Report.txt ./Test_Cases/Merged_Coverage.ucdb
}

echo "Overall report: $out_file  (PASS=$n_pass FAIL=$n_fail NOT EXECUTED=$n_none)"
