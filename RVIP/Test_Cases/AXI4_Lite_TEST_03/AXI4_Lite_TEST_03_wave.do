
onerror { resume }
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider <NULL>
add wave -noupdate -divider {FPGA TOP}
add wave -noupdate -divider <NULL>

add wave -noupdate -divider <NULL>
add wave -noupdate -divider Internal_Signals
add wave -noupdate -divider <NULL>

add wave -noupdate -divider <NULL>
add wave -noupdate -divider <NULL>
add wave -noupdate -divider TB
add wave -noupdate -divider <NULL>

TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 0
configure wave -namecolwidth 200
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 1
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
update
WaveRestoreZoom {0 ps} {21124404 ns}
