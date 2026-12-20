//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_M0_TEST_02_Sequence.sv
//Created by   : name_surname
//Description  : Traffico casuale con ID multipli e transazioni in parallelo
//Revision     : 1.0.0
//**************************************************************************

class AXI4_M0_TEST_02_Sequence extends AXI4_M0_Tasks;
    `uvm_object_utils(AXI4_M0_TEST_02_Sequence)

    function new(string name = "AXI4_M0_TEST_02_Sequence");
        super.new(name);
    endfunction

    virtual task body();
        AXI4_M0_Random_Seq seq = AXI4_M0_Random_Seq::type_id::create("seq");
        seq.num_transactions = num_transactions;
        seq.addr_base        = addr_base;
        seq.addr_range       = addr_range;
        seq.start(m_sequencer, this);
        // Aggiungere qui ulteriori passi del test case
    endtask

endclass : AXI4_M0_TEST_02_Sequence
