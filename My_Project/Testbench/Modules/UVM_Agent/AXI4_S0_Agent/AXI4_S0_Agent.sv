//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_S0_Agent.sv
//Created by   : name_surname
//Description  : Agente AXI4 Full Slave
//Revision     : 1.0.0
//**************************************************************************

class AXI4_S0_Agent extends uvm_agent;
    `uvm_component_utils(AXI4_S0_Agent)

    AXI4_S0_Config    cfg      ;
    AXI4_S0_Slave_Driver driver   ;
    AXI4_S0_Monitor   monitor  ;
    AXI4_S0_Coverage  coverage ;

    function new(string name = "AXI4_S0_Agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(AXI4_S0_Config)::get(this, "", "cfg", cfg))
            `uvm_fatal("AXI4_S0_AGENT", "cfg non trovata")
        uvm_config_db #(AXI4_S0_Config)::set(this, "*", "cfg", cfg);
        is_active = cfg.is_active;

        // Create Monitor, Coverage, Driver
        monitor = AXI4_S0_Monitor::type_id::create("monitor", this);
        if (cfg.enable_coverage)
            coverage = AXI4_S0_Coverage::type_id::create("coverage", this);
        if (cfg.is_active == UVM_ACTIVE) begin
            driver    = AXI4_S0_Slave_Driver::type_id::create("driver", this);
        end
    endfunction

    virtual function void connect_phase(uvm_phase phase);
        if (cfg.enable_coverage)
            monitor.item_collected_port.connect(coverage.analysis_export);
    endfunction

endclass : AXI4_S0_Agent
