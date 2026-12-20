`timescale 1ns/1ps

class Test extends Base_Test;
    `uvm_component_utils(Test)

    function new(string name = "Test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(Config)::get(this, "", "cfg", cfg))
            `uvm_fatal("error", "no handle for cfg");
    endfunction : build_phase

    task run_phase(uvm_phase phase);
        Sequence seq = Sequence::type_id::create("seq");
        seq.num_transactions = cfg.num_transactions;

        phase.raise_objection(this, "Starting TEST");
            seq.start(env.AXI4_Lite_agnt.sequencer);
        phase.drop_objection(this, "Finish TEST");
    endtask : run_phase

endclass : Test
