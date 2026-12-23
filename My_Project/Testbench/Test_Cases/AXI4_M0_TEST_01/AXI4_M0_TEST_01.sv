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
        super.build_phase(phase);
        cfg.num_transactions = 20;

        test_report = $fopen("./Test_Cases/AXI4_M0_TEST_01/AXI4_M0_TEST_01_report.txt", "w");
        $fdisplay(test_report, "-----------------------------------------------------");
        $fdisplay(test_report, "--- Test case Report: AXI4_M0_TEST_01");
    endfunction : build_phase

    //-----------------------------------------------------------------------
    // RUN PHASE
    //-----------------------------------------------------------------------
    task run_phase(uvm_phase phase);
        AXI4_M0_TEST_01_Sequence seq = AXI4_M0_TEST_01_Sequence::type_id::create("seq");

        phase.raise_objection(this, "Starting TEST");
            seq.num_transactions = cfg.num_transactions;
            seq.start(env.AXI4_M0_agnt.sequencer);
            #(cfg.drain_time_ns * 1ns);
            `uvm_info("AXI4_M0_TEST_01", "FINISH AXI4_M0_TEST_01", UVM_MEDIUM)
        phase.drop_objection(this, "Finish TEST");
    endtask : run_phase

endclass : AXI4_M0_TEST_01
