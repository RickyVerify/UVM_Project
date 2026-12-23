//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_M0_TEST_01_Sequence.sv
//Created by   : name_surname
//Description  : Scritture seguite da letture con verifica dei dati
//Revision     : 1.0.0
//**************************************************************************

class AXI4_M0_TEST_01_Sequence extends AXI4_M0_Tasks;
    `uvm_object_utils(AXI4_M0_TEST_01_Sequence)

    function new(string name = "AXI4_M0_TEST_01_Sequence");
        super.new(name);
    endfunction

    virtual task body();
        AXI4_M0_Write_Read_Check_Seq seq = AXI4_M0_Write_Read_Check_Seq::type_id::create("seq");
        seq.num_transactions = num_transactions;
        seq.addr_base        = addr_base;
        seq.addr_range       = addr_range;

        seq.start(m_sequencer, this);
        // Aggiungere qui ulteriori passi del test case
    endtask

endclass : AXI4_M0_TEST_01_Sequence
