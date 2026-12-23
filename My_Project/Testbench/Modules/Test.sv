//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_M0_TEST_01.sv
//Created by   : name_surname
//Description  : Scritture seguite da letture con verifica dei dati
//Revision     : 1.0.0
//**************************************************************************

`timescale 1ns/1ps

class AXI4_M0_TEST_01 extends Base_Test;
    `uvm_component_utils(AXI4_M0_TEST_01)

    function new(string name = "AXI4_M0_TEST_01", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //-----------------------------------------------------------------------
    // BUILD PHASE
    //-----------------------------------------------------------------------
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase); // Base_Test crea cfg, le config degli agenti e l'Environment

        // Parametri specifici di questo test
        cfg.num_transactions = 20;

        // Apro il file di report (la cartella Test_Cases/AXI4_M0_TEST_01 deve esistere)
        test_report = $fopen("./Test_Cases/AXI4_M0_TEST_01/AXI4_M0_TEST_01_report.txt", "w");
        $fdisplay(test_report, "-----------------------------------------------------");
        $fdisplay(test_report, "--- Test case Report: AXI4_M0_TEST_01");
    endfunction : build_phase

    //-----------------------------------------------------------------------
    // RUN PHASE
    //-----------------------------------------------------------------------
    task run_phase(uvm_phase phase);
        AXI4_M0_TEST_01_Sequence seq;

        seq = AXI4_M0_TEST_01_Sequence::type_id::create("seq");

        // Finché c'è un'objection il simulatore non termina la run_phase
        phase.raise_objection(this, "Starting TEST");

            seq.num_transactions = cfg.num_transactions;
            seq.start(env.AXI4_M0_agnt.sequencer);  // Eseguo la sequenza sul sequencer del master
            #(cfg.drain_time_ns * 1ns);             // Lascio finire le transazioni in volo
            `uvm_info("AXI4_M0_TEST_01", "FINISH AXI4_M0_TEST_01", UVM_MEDIUM)

        phase.drop_objection(this, "Finish TEST");  // Il test può terminare
    endtask : run_phase

endclass : AXI4_M0_TEST_01
