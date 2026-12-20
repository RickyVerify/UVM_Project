//***************************************************************************
//Project    : My_Project
//Filename   : AXI4_Lite_pkg.sv
//Created by : name_surname
//Revision   : 1.0.0
//**************************************************************************

package AXI4_Lite_pkg;
    import uvm_pkg::*;
    `include "uvm_macros.svh"

    `include "Modules/UVM_Agents/AXI4_Lite_Agent/AXI4_Lite_Sequence_Item.sv"
    `include "Modules/UVM_Agents/AXI4_Lite_Agent/AXI4_Lite_Tasks.sv"
    `include "Modules/UVM_Agents/AXI4_Lite_Agent/AXI4_Lite_Sequencer.sv"
    `include "Modules/UVM_Agents/AXI4_Lite_Agent/AXI4_Lite_Driver.sv"
    `include "Modules/UVM_Agents/AXI4_Lite_Agent/AXI4_Lite_Monitor.sv"
    `include "Modules/UVM_Agents/AXI4_Lite_Agent/AXI4_Lite_Agent.sv"

endpackage : AXI4_Lite_pkg
