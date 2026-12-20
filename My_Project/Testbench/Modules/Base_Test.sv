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

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        // 1. Create and set Testbench configuration
        cfg = Config::type_id::create("cfg");
        uvm_config_db#(Config)::set(null, "*", "cfg", cfg);

        // 3. Agents configuration
        // -- AXI4_M0 --
        AXI4_M0_cfg = AXI4_M0_Config::type_id::create("AXI4_M0_cfg");
        if (!uvm_config_db #(AXI4_M0_vif_t)::get(this, "", "AXI4_M0_vif", AXI4_M0_cfg.vif))
            `uvm_fatal("NO_VIF", "Interface AXI4_M0_vif not found")
        AXI4_M0_cfg.is_active       = UVM_ACTIVE;                // UVM_ACTIVE: Driver and Sequencer, UVM_PASSIVE: only Monitor
        AXI4_M0_cfg.enable_coverage = cfg.enable_coverage && 1;
        AXI4_M0_cfg.role            = AXI_MASTER;
        AXI4_M0_cfg.max_outstanding = 4;
        AXI4_M0_cfg.out_of_order    = 1;                         // Ignorati sul Master
        AXI4_M0_cfg.b_latency       = 2;                         // Ignorati sul Master
        AXI4_M0_cfg.r_latency       = 2;                         // Ignorati sul Master
        // Pubblico la configurazione verso l'Agent
        uvm_config_db #(AXI4_M0_Config)::set(this, "env.AXI4_M0_agnt*", "cfg", AXI4_M0_cfg);

        // -- AXI4_S0 --
        AXI4_S0_cfg = AXI4_S0_Config::type_id::create("AXI4_S0_cfg");
        if (!uvm_config_db #(AXI4_S0_vif_t)::get(this, "", "AXI4_S0_vif", AXI4_S0_cfg.vif))
            `uvm_fatal("NO_VIF", "Interface AXI4_S0_vif not found")
        AXI4_S0_cfg.is_active       = UVM_ACTIVE;
        AXI4_S0_cfg.enable_coverage = cfg.enable_coverage && 1;
        AXI4_S0_cfg.role            = AXI_SLAVE;
        AXI4_S0_cfg.max_outstanding = 4;
        AXI4_S0_cfg.out_of_order    = 1;
        AXI4_S0_cfg.b_latency       = 2;
        AXI4_S0_cfg.r_latency       = 2;
        // Pubblico la configurazione verso l'Agent
        uvm_config_db #(AXI4_S0_Config)::set(this, "env.AXI4_S0_agnt*", "cfg", AXI4_S0_cfg);

        // 4. Create the Environment
        env = Environment::type_id::create("env", this);
    endfunction

    function void end_of_elaboration_phase(uvm_phase phase);
        // Print the topology
        uvm_top.print_topology();
    endfunction

    function void report_phase(uvm_phase phase);
        uvm_report_server svr;
        string            res;
        super.report_phase(phase);

        svr = uvm_report_server::get_server();
        res = (svr.get_severity_count(UVM_FATAL) + svr.get_severity_count(UVM_ERROR) > 0) ? "FAIL" : "PASS";
        `uvm_info(get_type_name(), "----------------------------------------------", UVM_NONE)
        `uvm_info(get_type_name(), {"---             TEST END: ", res, "             ---"}, UVM_NONE)
        `uvm_info(get_type_name(), "----------------------------------------------", UVM_NONE)
        if (test_report != 0) begin
            $fdisplay(test_report, "----------------------------------------------");
            $fdisplay(test_report, "---             TEST END: %s             ---", res);
            $fdisplay(test_report, "----------------------------------------------");
            $fclose(test_report);
        end
    endfunction

endclass : Base_Test
