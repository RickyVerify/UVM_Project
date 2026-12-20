onerror { resume }
quietly WaveActivateNextPane {} 0

add wave -noupdate -divider <NULL>
add wave -noupdate -divider {CLOCK & RESET}
add wave -noupdate /Top_TB/clk
add wave -noupdate /Top_TB/rst_n

add wave -noupdate -divider <NULL>
add wave -noupdate -divider TB
add wave -noupdate -group {AXI4_M0} -group {AW} -radix hexadecimal /Top_TB/AXI4_M0_IF/awvalid
add wave -noupdate -group {AXI4_M0} -group {AW} -radix hexadecimal /Top_TB/AXI4_M0_IF/awready
add wave -noupdate -group {AXI4_M0} -group {AW} -radix hexadecimal /Top_TB/AXI4_M0_IF/awid
add wave -noupdate -group {AXI4_M0} -group {AW} -radix hexadecimal /Top_TB/AXI4_M0_IF/awaddr
add wave -noupdate -group {AXI4_M0} -group {AW} -radix hexadecimal /Top_TB/AXI4_M0_IF/awlen
add wave -noupdate -group {AXI4_M0} -group {AW} -radix hexadecimal /Top_TB/AXI4_M0_IF/awsize
add wave -noupdate -group {AXI4_M0} -group {AW} -radix hexadecimal /Top_TB/AXI4_M0_IF/awburst
add wave -noupdate -group {AXI4_M0} -group {W} -radix hexadecimal /Top_TB/AXI4_M0_IF/wvalid
add wave -noupdate -group {AXI4_M0} -group {W} -radix hexadecimal /Top_TB/AXI4_M0_IF/wready
add wave -noupdate -group {AXI4_M0} -group {W} -radix hexadecimal /Top_TB/AXI4_M0_IF/wdata
add wave -noupdate -group {AXI4_M0} -group {W} -radix hexadecimal /Top_TB/AXI4_M0_IF/wstrb
add wave -noupdate -group {AXI4_M0} -group {W} -radix hexadecimal /Top_TB/AXI4_M0_IF/wlast
add wave -noupdate -group {AXI4_M0} -group {B} -radix hexadecimal /Top_TB/AXI4_M0_IF/bvalid
add wave -noupdate -group {AXI4_M0} -group {B} -radix hexadecimal /Top_TB/AXI4_M0_IF/bready
add wave -noupdate -group {AXI4_M0} -group {B} -radix hexadecimal /Top_TB/AXI4_M0_IF/bid
add wave -noupdate -group {AXI4_M0} -group {B} -radix hexadecimal /Top_TB/AXI4_M0_IF/bresp
add wave -noupdate -group {AXI4_M0} -group {AR} -radix hexadecimal /Top_TB/AXI4_M0_IF/arvalid
add wave -noupdate -group {AXI4_M0} -group {AR} -radix hexadecimal /Top_TB/AXI4_M0_IF/arready
add wave -noupdate -group {AXI4_M0} -group {AR} -radix hexadecimal /Top_TB/AXI4_M0_IF/arid
add wave -noupdate -group {AXI4_M0} -group {AR} -radix hexadecimal /Top_TB/AXI4_M0_IF/araddr
add wave -noupdate -group {AXI4_M0} -group {AR} -radix hexadecimal /Top_TB/AXI4_M0_IF/arlen
add wave -noupdate -group {AXI4_M0} -group {AR} -radix hexadecimal /Top_TB/AXI4_M0_IF/arsize
add wave -noupdate -group {AXI4_M0} -group {AR} -radix hexadecimal /Top_TB/AXI4_M0_IF/arburst
add wave -noupdate -group {AXI4_M0} -group {R} -radix hexadecimal /Top_TB/AXI4_M0_IF/rvalid
add wave -noupdate -group {AXI4_M0} -group {R} -radix hexadecimal /Top_TB/AXI4_M0_IF/rready
add wave -noupdate -group {AXI4_M0} -group {R} -radix hexadecimal /Top_TB/AXI4_M0_IF/rid
add wave -noupdate -group {AXI4_M0} -group {R} -radix hexadecimal /Top_TB/AXI4_M0_IF/rdata
add wave -noupdate -group {AXI4_M0} -group {R} -radix hexadecimal /Top_TB/AXI4_M0_IF/rresp
add wave -noupdate -group {AXI4_M0} -group {R} -radix hexadecimal /Top_TB/AXI4_M0_IF/rlast
add wave -noupdate -group {AXI4_S0} -group {AW} -radix hexadecimal /Top_TB/AXI4_S0_IF/awvalid
add wave -noupdate -group {AXI4_S0} -group {AW} -radix hexadecimal /Top_TB/AXI4_S0_IF/awready
add wave -noupdate -group {AXI4_S0} -group {AW} -radix hexadecimal /Top_TB/AXI4_S0_IF/awid
add wave -noupdate -group {AXI4_S0} -group {AW} -radix hexadecimal /Top_TB/AXI4_S0_IF/awaddr
add wave -noupdate -group {AXI4_S0} -group {AW} -radix hexadecimal /Top_TB/AXI4_S0_IF/awlen
add wave -noupdate -group {AXI4_S0} -group {AW} -radix hexadecimal /Top_TB/AXI4_S0_IF/awsize
add wave -noupdate -group {AXI4_S0} -group {AW} -radix hexadecimal /Top_TB/AXI4_S0_IF/awburst
add wave -noupdate -group {AXI4_S0} -group {W} -radix hexadecimal /Top_TB/AXI4_S0_IF/wvalid
add wave -noupdate -group {AXI4_S0} -group {W} -radix hexadecimal /Top_TB/AXI4_S0_IF/wready
add wave -noupdate -group {AXI4_S0} -group {W} -radix hexadecimal /Top_TB/AXI4_S0_IF/wdata
add wave -noupdate -group {AXI4_S0} -group {W} -radix hexadecimal /Top_TB/AXI4_S0_IF/wstrb
add wave -noupdate -group {AXI4_S0} -group {W} -radix hexadecimal /Top_TB/AXI4_S0_IF/wlast
add wave -noupdate -group {AXI4_S0} -group {B} -radix hexadecimal /Top_TB/AXI4_S0_IF/bvalid
add wave -noupdate -group {AXI4_S0} -group {B} -radix hexadecimal /Top_TB/AXI4_S0_IF/bready
add wave -noupdate -group {AXI4_S0} -group {B} -radix hexadecimal /Top_TB/AXI4_S0_IF/bid
add wave -noupdate -group {AXI4_S0} -group {B} -radix hexadecimal /Top_TB/AXI4_S0_IF/bresp
add wave -noupdate -group {AXI4_S0} -group {AR} -radix hexadecimal /Top_TB/AXI4_S0_IF/arvalid
add wave -noupdate -group {AXI4_S0} -group {AR} -radix hexadecimal /Top_TB/AXI4_S0_IF/arready
add wave -noupdate -group {AXI4_S0} -group {AR} -radix hexadecimal /Top_TB/AXI4_S0_IF/arid
add wave -noupdate -group {AXI4_S0} -group {AR} -radix hexadecimal /Top_TB/AXI4_S0_IF/araddr
add wave -noupdate -group {AXI4_S0} -group {AR} -radix hexadecimal /Top_TB/AXI4_S0_IF/arlen
add wave -noupdate -group {AXI4_S0} -group {AR} -radix hexadecimal /Top_TB/AXI4_S0_IF/arsize
add wave -noupdate -group {AXI4_S0} -group {AR} -radix hexadecimal /Top_TB/AXI4_S0_IF/arburst
add wave -noupdate -group {AXI4_S0} -group {R} -radix hexadecimal /Top_TB/AXI4_S0_IF/rvalid
add wave -noupdate -group {AXI4_S0} -group {R} -radix hexadecimal /Top_TB/AXI4_S0_IF/rready
add wave -noupdate -group {AXI4_S0} -group {R} -radix hexadecimal /Top_TB/AXI4_S0_IF/rid
add wave -noupdate -group {AXI4_S0} -group {R} -radix hexadecimal /Top_TB/AXI4_S0_IF/rdata
add wave -noupdate -group {AXI4_S0} -group {R} -radix hexadecimal /Top_TB/AXI4_S0_IF/rresp
add wave -noupdate -group {AXI4_S0} -group {R} -radix hexadecimal /Top_TB/AXI4_S0_IF/rlast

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
WaveRestoreZoom {0 ps} {10 us}
