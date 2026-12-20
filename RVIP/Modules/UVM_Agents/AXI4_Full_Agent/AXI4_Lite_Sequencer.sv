//***************************************************************************
//Project    : My_Project
//Filename   : AXI4_Lite_Sequencer.sv
//Created by : name_surname
//Revision   : 1.0.0
//**************************************************************************

class AXI4_Lite_Sequencer extends uvm_sequencer #(AXI4_Lite_Sequence_Item);
    `uvm_component_utils(AXI4_Lite_Sequencer)

    function new(string name = "AXI4_Lite_Sequencer", uvm_component parent = null);
        super.new(name, parent);
    endfunction

endclass : AXI4_Lite_Sequencer
