//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_S0_Agent.sv
//Created by   : name_surname
//Description  : Agente AXI4 Full Slave
//Revision     : 1.0.0
//**************************************************************************

class AXI4_S0_Agent extends uvm_agent;
    `uvm_component_utils(AXI4_S0_Agent)

    AXI4_S0_Config       cfg     ;
    AXI4_S0_Slave_Driver driver  ;
    AXI4_S0_Monitor      monitor ;
    AXI4_S0_Coverage     coverage;

    function new(string name = "AXI4_S0_Agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //-----------------------------------------------------------------------
    // BUILD PHASE
    //-----------------------------------------------------------------------
    // Lo slave non ha il sequencer: risponde da solo a quello che vede sul bus
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        // Prendo la configurazione pubblicata dal test
        if (!uvm_config_db #(AXI4_S0_Config)::get(this, "", "cfg", cfg)) begin
            `uvm_fatal("AXI4_S0_AGENT", "cfg non trovata")
        end

        // La rendo disponibile anche ai componenti sotto l'agente (driver, monitor, coverage)
        uvm_config_db #(AXI4_S0_Config)::set(this, "*", "cfg", cfg);
        is_active = cfg.is_active;

        // Il monitor c'è sempre
        monitor = AXI4_S0_Monitor::type_id::create("monitor", this);

        // La coverage solo se richiesta
        if (cfg.enable_coverage) begin
            coverage = AXI4_S0_Coverage::type_id::create("coverage", this);
        end

        // Il driver solo se l'agente è attivo
        if (cfg.is_active == UVM_ACTIVE) begin
            driver = AXI4_S0_Slave_Driver::type_id::create("driver", this);
        end
    endfunction

    //-----------------------------------------------------------------------
    // CONNECT PHASE
    //-----------------------------------------------------------------------
    virtual function void connect_phase(uvm_phase phase);
        // Il monitor manda le transazioni alla coverage
        if (cfg.enable_coverage) begin
            monitor.item_collected_port.connect(coverage.analysis_export);
        end
    endfunction

endclass : AXI4_S0_Agent
