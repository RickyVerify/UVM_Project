//***************************************************************************
//Project      : My_Project
//Filename     : Base_Test.sv
//Created by   : name_surname
//Revision     : 1.0.0
//**************************************************************************

class Base_Test extends uvm_test;
    `uvm_component_utils(Base_Test)

    Environment    env        ;
    Config         cfg        ;
    AXI4_M0_Config AXI4_M0_cfg;
    AXI4_S0_Config AXI4_S0_cfg;

    function new(string name = "Base_Test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //-----------------------------------------------------------------------
    // BUILD PHASE
    //-----------------------------------------------------------------------
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        // 1. Configurazione generale del testbench (la legge l'Environment)
        cfg = Config::type_id::create("cfg");
        uvm_config_db#(Config)::set(null, "*", "cfg", cfg);

        // 2. Configurazione degli agenti
        // -- AXI4_M0 (Master) --
        AXI4_M0_cfg = AXI4_M0_Config::type_id::create("AXI4_M0_cfg");

        // La virtual interface l'ha pubblicata Top_TB: la prendo e la metto nella config
        if (!uvm_config_db #(AXI4_M0_vif_t)::get(this, "", "AXI4_M0_vif", AXI4_M0_cfg.vif)) begin
            `uvm_fatal("NO_VIF", "Interface AXI4_M0_vif not found")
        end

        AXI4_M0_cfg.is_active       = UVM_ACTIVE;            // UVM_ACTIVE: Driver and Sequencer, UVM_PASSIVE: only Monitor
        AXI4_M0_cfg.enable_coverage = cfg.enable_coverage;
        AXI4_M0_cfg.role            = AXI_MASTER;
        AXI4_M0_cfg.max_outstanding = 4;
        AXI4_M0_cfg.out_of_order    = 1;                     // Ignorati sul Master
        AXI4_M0_cfg.b_latency       = 2;                     // Ignorati sul Master
        AXI4_M0_cfg.r_latency       = 2;                     // Ignorati sul Master

        // Pubblico la configurazione verso l'Agent
        uvm_config_db #(AXI4_M0_Config)::set(this, "env.AXI4_M0_agnt*", "cfg", AXI4_M0_cfg);

        // -- AXI4_S0 (Slave) --
        AXI4_S0_cfg = AXI4_S0_Config::type_id::create("AXI4_S0_cfg");

        if (!uvm_config_db #(AXI4_S0_vif_t)::get(this, "", "AXI4_S0_vif", AXI4_S0_cfg.vif)) begin
            `uvm_fatal("NO_VIF", "Interface AXI4_S0_vif not found")
        end

        AXI4_S0_cfg.is_active       = UVM_ACTIVE;            // Se PASSIVE nessuno risponde al Master
        AXI4_S0_cfg.enable_coverage = cfg.enable_coverage;
        AXI4_S0_cfg.role            = AXI_SLAVE;
        AXI4_S0_cfg.max_outstanding = 4;
        AXI4_S0_cfg.out_of_order    = 1;                     // Risposte fuori ordine tra ID diversi
        AXI4_S0_cfg.b_latency       = 2;                     // Cicli prima della risposta di scrittura
        AXI4_S0_cfg.r_latency       = 2;                     // Cicli prima dei dati di lettura

        // Pubblico la configurazione verso l'Agent
        uvm_config_db #(AXI4_S0_Config)::set(this, "env.AXI4_S0_agnt*", "cfg", AXI4_S0_cfg);

        // 3. Creo l'Environment (le config sono già pubblicate)
        env = Environment::type_id::create("env", this);
    endfunction

    //-----------------------------------------------------------------------
    // END OF ELABORATION PHASE
    //-----------------------------------------------------------------------
    function void end_of_elaboration_phase(uvm_phase phase);
        super.end_of_elaboration_phase(phase);

        // Stampo la gerarchia dei componenti
        uvm_top.print_topology();
    endfunction

    //-----------------------------------------------------------------------
    // REPORT PHASE
    //-----------------------------------------------------------------------
    // A fine simulazione scrive PASS o FAIL in base agli errori UVM contati
    function void report_phase(uvm_phase phase);
        uvm_report_server svr;
        string            res;

        super.report_phase(phase);

        svr = uvm_report_server::get_server();
        if (svr.get_severity_count(UVM_FATAL) + svr.get_severity_count(UVM_ERROR) > 0) begin
            res = "FAIL";
        end
        else begin
            res = "PASS";
        end

        `uvm_info(get_type_name(), "----------------------------------------------", UVM_NONE)
        `uvm_info(get_type_name(), {"---             TEST END: ", res, "             ---"}, UVM_NONE)
        `uvm_info(get_type_name(), "----------------------------------------------", UVM_NONE)

        // Stesso messaggio nel file di report (se il test lo ha aperto)
        if (test_report != 0) begin
            $fdisplay(test_report, "----------------------------------------------");
            $fdisplay(test_report, "---             TEST END: %s             ---", res);
            $fdisplay(test_report, "----------------------------------------------");
            $fclose(test_report);
        end
    endfunction

endclass : Base_Test
