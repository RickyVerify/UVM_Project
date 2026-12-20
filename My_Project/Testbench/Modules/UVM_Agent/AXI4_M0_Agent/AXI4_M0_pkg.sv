//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_M0_pkg.sv
//Created by   : name_surname
//Revision     : 1.0.0
//**************************************************************************

package AXI4_M0_pkg;
    import uvm_pkg::*;
    `include "uvm_macros.svh"
    import AXI4_Types_pkg::*;

    // ── Parametri dell'agente ──────────────────────────────────────────
    localparam int AXI4_M0_ADDR_W = 32;
    localparam int AXI4_M0_DATA_W = 64;
    localparam int AXI4_M0_ID_W   = 4;
    localparam int AXI4_M0_USER_W = 1;
    localparam int AXI4_M0_STRB_W = AXI4_M0_DATA_W/8;

    typedef virtual AXI4_M0_if #(.ADDR_W(AXI4_M0_ADDR_W), .DATA_W(AXI4_M0_DATA_W), .ID_W(AXI4_M0_ID_W), .USER_W(AXI4_M0_USER_W)) AXI4_M0_vif_t;

    `include "Modules/UVM_Agent/AXI4_M0_Agent/AXI4_M0_Config.sv"
    `include "Modules/UVM_Agent/AXI4_M0_Agent/AXI4_M0_Sequence_Item.sv"
    `include "Modules/UVM_Agent/AXI4_M0_Agent/AXI4_M0_Sequencer.sv"
    `include "Modules/UVM_Agent/AXI4_M0_Agent/AXI4_M0_Tasks.sv"
    `include "Modules/UVM_Agent/AXI4_M0_Agent/AXI4_M0_Sequences.sv"
    `include "Modules/UVM_Agent/AXI4_M0_Agent/AXI4_M0_Master_Driver.sv"
    `include "Modules/UVM_Agent/AXI4_M0_Agent/AXI4_M0_Monitor.sv"
    `include "Modules/UVM_Agent/AXI4_M0_Agent/AXI4_M0_Coverage.sv"
    `include "Modules/UVM_Agent/AXI4_M0_Agent/AXI4_M0_Agent.sv"

endpackage : AXI4_M0_pkg
