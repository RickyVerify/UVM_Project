//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_S0_pkg.sv
//Created by   : name_surname
//Revision     : 1.0.0
//**************************************************************************

package AXI4_S0_pkg;
    import uvm_pkg::*;
    `include "uvm_macros.svh"
    import AXI4_Types_pkg::*;

    // ── Parametri dell'agente ──────────────────────────────────────────
    localparam int AXI4_S0_ADDR_W = 32;
    localparam int AXI4_S0_DATA_W = 64;
    localparam int AXI4_S0_ID_W   = 4;
    localparam int AXI4_S0_USER_W = 1;
    localparam int AXI4_S0_STRB_W = AXI4_S0_DATA_W/8;

    typedef virtual AXI4_S0_if #(.ADDR_W(AXI4_S0_ADDR_W), .DATA_W(AXI4_S0_DATA_W), .ID_W(AXI4_S0_ID_W), .USER_W(AXI4_S0_USER_W)) AXI4_S0_vif_t;

    `include "Modules/UVM_Agent/AXI4_S0_Agent/AXI4_S0_Config.sv"
    `include "Modules/UVM_Agent/AXI4_S0_Agent/AXI4_S0_Sequence_Item.sv"
    `include "Modules/UVM_Agent/AXI4_S0_Agent/AXI4_S0_Sequencer.sv"
    `include "Modules/UVM_Agent/AXI4_S0_Agent/AXI4_S0_Tasks.sv"
    `include "Modules/UVM_Agent/AXI4_S0_Agent/AXI4_S0_Sequences.sv"
    `include "Modules/UVM_Agent/AXI4_S0_Agent/AXI4_S0_Slave_Driver.sv"
    `include "Modules/UVM_Agent/AXI4_S0_Agent/AXI4_S0_Monitor.sv"
    `include "Modules/UVM_Agent/AXI4_S0_Agent/AXI4_S0_Coverage.sv"
    `include "Modules/UVM_Agent/AXI4_S0_Agent/AXI4_S0_Agent.sv"

endpackage : AXI4_S0_pkg
