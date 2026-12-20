//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_M0_TEST_02.sv
//Created by   : name_surname
//Description  : Traffico casuale con ID multipli e transazioni in parallelo
//Revision     : 1.0.0
//**************************************************************************

`timescale 1ns/1ps

class AXI4_M0_TEST_02 extends Base_Test;
    `uvm_component_utils(AXI4_M0_TEST_02)

    function new(string name = "AXI4_M0_TEST_02", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        cfg.num_transactions = 50;

        test_report = $fopen("./Test_Cases/AXI4_M0_TEST_02/AXI4_M0_TEST_02_report.txt", "w");
        $fdisplay(test_report, "-----------------------------------------------------");
        $fdisplay(test_report, "--- Test case Report: AXI4_M0_TEST_02");
    endfunction : build_phase

    task run_phase(uvm_phase phase);
        AXI4_M0_TEST_02_Sequence seq = AXI4_M0_TEST_02_Sequence::type_id::create("seq");

        phase.raise_objection(this, "Starting TEST");
            seq.num_transactions = cfg.num_transactions;
            seq.start(env.AXI4_M0_agnt.sequencer);
            #(cfg.drain_time_ns * 1ns);
            `uvm_info("AXI4_M0_TEST_02", "FINISH AXI4_M0_TEST_02", UVM_MEDIUM)
        phase.drop_objection(this, "Finish TEST");
    endtask : run_phase

endclass : AXI4_M0_TEST_02
