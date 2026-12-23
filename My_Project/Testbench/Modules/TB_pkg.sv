//***************************************************************************
//Project      : My_Project
//Filename     : TB_pkg.sv
//Created by   : name_surname
//Revision     : 1.0.0
//**************************************************************************

package TB_pkg;
    import uvm_pkg::*;
    `include "uvm_macros.svh"
    import AXI4_Types_pkg::*;

    `include "Modules/Config.sv"

    // File di report del test (lo apre il test, vedi Test.sv)
    UVM_FILE test_report;

    //-----------------------------------------------------------------------
    // AGENTI
    //-----------------------------------------------------------------------
    // -- Agente AXI4_M0 --
    import AXI4_M0_pkg::*;
    // -- Agente AXI4_S0 --
    import AXI4_S0_pkg::*;

    //-----------------------------------------------------------------------
    // AMBIENTE E TEST
    //-----------------------------------------------------------------------
    // L'ordine conta: ogni file può usare solo quello che è incluso prima
    `include "Modules/Virtual_Sequencer.sv"
    `include "Modules/Sequence.sv"
    `include "Modules/Scoreboard.sv"
    `include "Modules/Environment.sv"
    `include "Modules/Base_Test.sv"
    `include "Modules/Test.sv"

endpackage : TB_pkg
