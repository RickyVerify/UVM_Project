//***************************************************************************
//Project      : My_Project
//Filename     : Virtual_Sequencer.sv
//Created by   : name_surname
//Description  : Virtual sequencer per coordinare più agenti
//Revision     : 1.0.0
//**************************************************************************

//-----------------------------------------------------------------------
// VIRTUAL SEQUENCER
//-----------------------------------------------------------------------
// Non guida nessun segnale: tiene i puntatori ai sequencer reali, così una
// sequenza virtuale può comandare più agenti insieme
class Virtual_Sequencer extends uvm_sequencer;
    `uvm_component_utils(Virtual_Sequencer)

    AXI4_M0_Sequencer AXI4_M0_sqr; // Collegato dall'Environment

    function new(string name = "Virtual_Sequencer", uvm_component parent = null);
        super.new(name, parent);
    endfunction

endclass : Virtual_Sequencer

//-----------------------------------------------------------------------
// SEQUENZA VIRTUALE BASE
//-----------------------------------------------------------------------
// Da estendere per coordinare più agenti
class Base_Virtual_Sequence extends uvm_sequence;
    `uvm_object_utils(Base_Virtual_Sequence)
    `uvm_declare_p_sequencer(Virtual_Sequencer) // Crea p_sequencer, di tipo Virtual_Sequencer

    function new(string name = "Base_Virtual_Sequence");
        super.new(name);
    endfunction

    virtual task body();
        // Esempio:
        // fork
        //     seq_a.start(p_sequencer.<AGENTE>_sqr);
        //     seq_b.start(p_sequencer.<AGENTE>_sqr);
        // join
    endtask

endclass : Base_Virtual_Sequence
