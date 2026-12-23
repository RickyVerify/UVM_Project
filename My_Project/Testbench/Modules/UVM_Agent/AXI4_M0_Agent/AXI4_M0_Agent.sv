//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_M0_Agent.sv
//Created by   : name_surname
//Description  : Agente AXI4 Full Master
//Revision     : 1.0.0
//**************************************************************************

class AXI4_M0_Agent extends uvm_agent;
    `uvm_component_utils(AXI4_M0_Agent)

    AXI4_M0_Config        cfg      ;
    AXI4_M0_Sequencer     sequencer;
    AXI4_M0_Master_Driver driver   ;
    AXI4_M0_Monitor       monitor  ;
    AXI4_M0_Coverage      coverage ;

    function new(string name = "AXI4_M0_Agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //-----------------------------------------------------------------------
    // BUILD PHASE
    //-----------------------------------------------------------------------
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        // Prendo la configurazione pubblicata dal test
        if (!uvm_config_db #(AXI4_M0_Config)::get(this, "", "cfg", cfg)) begin
            `uvm_fatal("AXI4_M0_AGENT", "cfg non trovata")
        end

        // La rendo disponibile anche ai componenti sotto l'agente (driver, monitor, coverage)
        uvm_config_db #(AXI4_M0_Config)::set(this, "*", "cfg", cfg);
        is_active = cfg.is_active;

        // Il monitor c'è sempre
        monitor = AXI4_M0_Monitor::type_id::create("monitor", this);

        // La coverage solo se richiesta
        if (cfg.enable_coverage) begin
            coverage = AXI4_M0_Coverage::type_id::create("coverage", this);
        end

        // Sequencer e driver solo se l'agente è attivo
        if (cfg.is_active == UVM_ACTIVE) begin
            sequencer = AXI4_M0_Sequencer::type_id::create("sequencer", this);
            driver    = AXI4_M0_Master_Driver::type_id::create("driver", this);
        end
    endfunction

    //-----------------------------------------------------------------------
    // CONNECT PHASE
    //-----------------------------------------------------------------------
    virtual function void connect_phase(uvm_phase phase);
        // Il driver chiede gli item al sequencer
        if (cfg.is_active == UVM_ACTIVE) begin
            driver.seq_item_port.connect(sequencer.seq_item_export);
        end

        // Il monitor manda le transazioni alla coverage
        if (cfg.enable_coverage) begin
            monitor.item_collected_port.connect(coverage.analysis_export);
        end
    endfunction

endclass : AXI4_M0_Agent
