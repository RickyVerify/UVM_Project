//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_Lite_TEST_02.sv
//Created by   : name_surname
//Description  : Test description
//Revision     : 1.0.0
//Requirements : TBD
//**************************************************************************

`timescale 1ns/1ps

class AXI4_Lite_TEST_02 extends Base_Test;
    `uvm_component_utils(AXI4_Lite_TEST_02)

    function new(string name = "AXI4_Lite_TEST_02", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(Config)::get(this, "", "cfg", cfg))
            `uvm_fatal("error", "no handle for cfg");

        test_report = $fopen("./Test_Cases/AXI4_Lite_TEST_02/AXI4_Lite_TEST_02_report.txt", "w");
        $fdisplay(test_report, "-----------------------------------------------------");
        $fdisplay(test_report, "--- Test case Report:");
    endfunction : build_phase

    task run_phase(uvm_phase phase);
        AXI4_Lite_TEST_02_Sequence seq = AXI4_Lite_TEST_02_Sequence::type_id::create("seq");

        phase.raise_objection(this, "Starting TEST");
            seq.num_transactions = cfg.num_transactions;
            seq.start(env.AXI4_Lite_agnt.sequencer);

            `uvm_info("AXI4_Lite_TEST_02", $sformatf("FINISH %s TEST %0d", "AXI4_Lite", 2), UVM_MEDIUM)
        phase.drop_objection(this, "Finish TEST");
    endtask : run_phase

endclass : AXI4_Lite_TEST_02
