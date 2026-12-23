//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_S0_Sequencer.sv
//Created by   : name_surname
//Revision     : 1.0.0
//**************************************************************************

// Passa gli item dalle sequenze al driver
class AXI4_S0_Sequencer extends uvm_sequencer #(AXI4_S0_Sequence_Item);
    `uvm_component_utils(AXI4_S0_Sequencer)

    function new(string name = "AXI4_S0_Sequencer", uvm_component parent = null);
        super.new(name, parent);
    endfunction

endclass : AXI4_S0_Sequencer
