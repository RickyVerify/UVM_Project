//***************************************************************************
//Project    : My_Project
//Filename   : Top_TB.sv
//Created by : name_surname
//Revision   : 1.0.0
//**************************************************************************

`timescale 1ns/1ps

module Top_TB;
    import uvm_pkg::*;
    `include "uvm_macros.svh"
    import TB_pkg::*;

    logic rst;
    initial rst = 1'b0;
    always #(4500.0) rst = 1'b1;

    logic clk;
    initial clk = 1'b0;
    parameter CLOCK_PERIOD = 10000;  // in ps, mezzo periodo sotto
    always #(CLOCK_PERIOD/2) clk = ~clk;

    tb_if TB_IF(rst, clk);

    memory AXI4_Lite (
        .clk      (TB_IF.clk     ),
        .reset    (TB_IF.reset   ),
        .valid    (TB_IF.valid   ),
        .write_en (TB_IF.write_en),
        .address  (TB_IF.address ),
        .data_in  (TB_IF.data_in ),
        .data_out (TB_IF.data_out),
        .ready    (TB_IF.ready   )
    );

    initial begin
        // 1. Set Interface
        uvm_config_db#(virtual tb_if)::set(uvm_top, "*", "vif", TB_IF);

        // 2. Run test (ie. +UVM_TESTNAME=my_test)
        run_test();
    end

endmodule : Top_TB
