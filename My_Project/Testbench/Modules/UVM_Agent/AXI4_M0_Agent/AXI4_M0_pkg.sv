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

    //-----------------------------------------------------------------------
    // PARAMETRI DELL'AGENTE
    //-----------------------------------------------------------------------
    // Se cambia il bus, si cambiano solo questi numeri
    localparam int AXI4_M0_ADDR_W = 32;                  // Bit di indirizzo
    localparam int AXI4_M0_DATA_W = 64;                  // Bit di dato
    localparam int AXI4_M0_ID_W   = 4;                   // Bit di ID (16 ID diversi)
    localparam int AXI4_M0_USER_W = 1;                   // Bit dei segnali user
    localparam int AXI4_M0_STRB_W = AXI4_M0_DATA_W/8;    // Un bit di strobe per ogni byte del dato

    // Virtual interface: il collegamento tra le classi UVM e i segnali del bus
    typedef virtual AXI4_M0_if #(.ADDR_W(AXI4_M0_ADDR_W), .DATA_W(AXI4_M0_DATA_W), .ID_W(AXI4_M0_ID_W), .USER_W(AXI4_M0_USER_W)) AXI4_M0_vif_t;

    //-----------------------------------------------------------------------
    // FILE DELL'AGENTE
    //-----------------------------------------------------------------------
    // L'ordine conta: ogni file può usare solo quello che è incluso prima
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
