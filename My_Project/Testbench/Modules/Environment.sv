//***************************************************************************
//Project      : My_Project
//Filename     : Environment.sv
//Created by   : name_surname
//Revision     : 1.0.0
//**************************************************************************

class Environment extends uvm_env;
    `uvm_component_utils(Environment)

    AXI4_M0_Agent            AXI4_M0_agnt;
    AXI4_S0_Agent            AXI4_S0_agnt;
    Config                   cfg;
    Scoreboard               scb;
    Virtual_Sequencer        vseqr;

    function new(string name = "Environment", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        // 1. Get configuration
        if (!uvm_config_db #(Config)::get(this, "", "cfg", cfg))
            `uvm_fatal("Config", {"configuration object not found for: ", get_full_name()});

        // 2. Create components
        AXI4_M0_agnt = AXI4_M0_Agent::type_id::create("AXI4_M0_agnt", this);
        AXI4_S0_agnt = AXI4_S0_Agent::type_id::create("AXI4_S0_agnt", this);
        if (cfg.enable_scoreboard)
            scb = Scoreboard::type_id::create("scb", this);
        vseqr = Virtual_Sequencer::type_id::create("vseqr", this);
    endfunction

    virtual function void connect_phase(uvm_phase phase);
        if (cfg.enable_scoreboard) begin
            // Ogni agente si connette al proprio import dedicato dello scoreboard
            AXI4_M0_agnt.monitor.item_collected_port.connect(scb.item_collected_export_AXI4_M0);
            AXI4_S0_agnt.monitor.item_collected_port.connect(scb.item_collected_export_AXI4_S0);
        end
        vseqr.AXI4_M0_sqr = AXI4_M0_agnt.sequencer;
    endfunction

endclass : Environment
