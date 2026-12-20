//***************************************************************************
//Project    : My_Project
//Filename   : TB_pkg.sv
//Created by : name_surname
//Revision   : 1.0.0
//**************************************************************************

package TB_pkg;
    import uvm_pkg::*;
    `include "uvm_macros.svh"

    `include "Modules/Config.sv"
    `include "Modules/Types.sv"

    UVM_FILE test_report;

    // -- Agente AXI4_Lite --
    import AXI4_Lite_pkg::*;

    // -- Ambiente e Test --
    `include "Modules/Sequence.sv"
    `include "Modules/Scoreboard.sv"
    `include "Modules/Environment.sv"
    `include "Modules/Base_Test.sv"
    `include "Modules/Test.sv"

endpackage : TB_pkg
