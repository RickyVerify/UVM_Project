//***************************************************************************
//Project      : My_Project
//Filename     : Top_TB.sv
//Created by   : name_surname
//Revision     : 1.0.0
//**************************************************************************

`timescale 1ns/1ps

module Top_TB;
    import uvm_pkg::*;
    `include "uvm_macros.svh"
    import AXI4_M0_pkg::*;
    import AXI4_S0_pkg::*;
    import TB_pkg::*;

    // -- Clock ----------------------------------------------------------
    localparam real CLOCK_PERIOD_NS = 10.000;
    logic clk;
    initial clk = 1'b0;
    always #(CLOCK_PERIOD_NS/2.0) clk = ~clk;

    // -- Reset (attivo basso) -----------------------------------------
    logic rst_n;
    initial begin
        rst_n = 1'b0;
        #(100);
        rst_n = 1'b1;
    end

    // -- Interfacce -----------------------------------------------------
    AXI4_M0_if #(.ADDR_W(32), .DATA_W(64), .ID_W(4), .USER_W(1)) AXI4_M0_IF (.aclk(clk), .aresetn(rst_n));
    AXI4_S0_if #(.ADDR_W(32), .DATA_W(64), .ID_W(4), .USER_W(1)) AXI4_S0_IF (.aclk(clk), .aresetn(rst_n));

    // -- Collegamento diretto AXI4_M0 (Master) -> AXI4_S0 (Slave), senza DUT --
    assign AXI4_S0_IF.awid      = AXI4_M0_IF.awid;
    assign AXI4_S0_IF.awaddr    = AXI4_M0_IF.awaddr;
    assign AXI4_S0_IF.awlen     = AXI4_M0_IF.awlen;
    assign AXI4_S0_IF.awsize    = AXI4_M0_IF.awsize;
    assign AXI4_S0_IF.awburst   = AXI4_M0_IF.awburst;
    assign AXI4_S0_IF.awlock    = AXI4_M0_IF.awlock;
    assign AXI4_S0_IF.awcache   = AXI4_M0_IF.awcache;
    assign AXI4_S0_IF.awprot    = AXI4_M0_IF.awprot;
    assign AXI4_S0_IF.awqos     = AXI4_M0_IF.awqos;
    assign AXI4_S0_IF.awregion  = AXI4_M0_IF.awregion;
    assign AXI4_S0_IF.awuser    = AXI4_M0_IF.awuser;
    assign AXI4_S0_IF.awvalid   = AXI4_M0_IF.awvalid;
    assign AXI4_S0_IF.wdata     = AXI4_M0_IF.wdata;
    assign AXI4_S0_IF.wstrb     = AXI4_M0_IF.wstrb;
    assign AXI4_S0_IF.wlast     = AXI4_M0_IF.wlast;
    assign AXI4_S0_IF.wuser     = AXI4_M0_IF.wuser;
    assign AXI4_S0_IF.wvalid    = AXI4_M0_IF.wvalid;
    assign AXI4_S0_IF.bready    = AXI4_M0_IF.bready;
    assign AXI4_S0_IF.arid      = AXI4_M0_IF.arid;
    assign AXI4_S0_IF.araddr    = AXI4_M0_IF.araddr;
    assign AXI4_S0_IF.arlen     = AXI4_M0_IF.arlen;
    assign AXI4_S0_IF.arsize    = AXI4_M0_IF.arsize;
    assign AXI4_S0_IF.arburst   = AXI4_M0_IF.arburst;
    assign AXI4_S0_IF.arlock    = AXI4_M0_IF.arlock;
    assign AXI4_S0_IF.arcache   = AXI4_M0_IF.arcache;
    assign AXI4_S0_IF.arprot    = AXI4_M0_IF.arprot;
    assign AXI4_S0_IF.arqos     = AXI4_M0_IF.arqos;
    assign AXI4_S0_IF.arregion  = AXI4_M0_IF.arregion;
    assign AXI4_S0_IF.aruser    = AXI4_M0_IF.aruser;
    assign AXI4_S0_IF.arvalid   = AXI4_M0_IF.arvalid;
    assign AXI4_S0_IF.rready    = AXI4_M0_IF.rready;
    assign AXI4_M0_IF.awready   = AXI4_S0_IF.awready;
    assign AXI4_M0_IF.wready    = AXI4_S0_IF.wready;
    assign AXI4_M0_IF.bid       = AXI4_S0_IF.bid;
    assign AXI4_M0_IF.bresp     = AXI4_S0_IF.bresp;
    assign AXI4_M0_IF.buser     = AXI4_S0_IF.buser;
    assign AXI4_M0_IF.bvalid    = AXI4_S0_IF.bvalid;
    assign AXI4_M0_IF.arready   = AXI4_S0_IF.arready;
    assign AXI4_M0_IF.rid       = AXI4_S0_IF.rid;
    assign AXI4_M0_IF.rdata     = AXI4_S0_IF.rdata;
    assign AXI4_M0_IF.rresp     = AXI4_S0_IF.rresp;
    assign AXI4_M0_IF.rlast     = AXI4_S0_IF.rlast;
    assign AXI4_M0_IF.ruser     = AXI4_S0_IF.ruser;
    assign AXI4_M0_IF.rvalid    = AXI4_S0_IF.rvalid;

    initial begin
        // 1. Set Interface
        uvm_config_db#(AXI4_M0_vif_t)::set(uvm_root::get(), "*", "AXI4_M0_vif", AXI4_M0_IF);
        uvm_config_db#(AXI4_S0_vif_t)::set(uvm_root::get(), "*", "AXI4_S0_vif", AXI4_S0_IF);

        // 2. Run test (ie. +UVM_TESTNAME=my_test)
        run_test();
    end

endmodule : Top_TB
