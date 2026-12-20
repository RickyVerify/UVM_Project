//***************************************************************************
//Project    : My_Project
//Filename   : Base_Test.sv
//Created by : name_surname
//Revision   : 1.0.0
//**************************************************************************

class Base_Test extends uvm_test;
    `uvm_component_utils(Base_Test)

    Environment env;
    Config      cfg;

    function new(string name = "Base_Test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        // 1. Create configuration
        cfg = Config::type_id::create("cfg");
        cfg.enable_scoreboard = 1;
        cfg.enable_coverage   = 1;
        cfg.num_transactions  = 10;

        // 2. Set config
        uvm_config_db#(Config)::set(null, "*", "cfg", cfg);

        // 3. Create the Environment
        env = Environment::type_id::create("env", this);
    endfunction

    function void end_of_elaboration_phase(uvm_phase phase);
        // Print the topology
        print();
        // Print classes
        factory.print();
    endfunction

    function void report_phase(uvm_phase phase);
        uvm_report_server svr;
        super.report_phase(phase);

        svr = uvm_report_server::get_server();
        if (svr.get_severity_count(UVM_FATAL) + svr.get_severity_count(UVM_ERROR) > 0) begin
            `uvm_info(get_type_name(), "----------------------------------------------", UVM_NONE)
            `uvm_info(get_type_name(), "---             TEST END: FAIL             ---", UVM_NONE)
            `uvm_info(get_type_name(), "----------------------------------------------", UVM_NONE)
            if (test_report != 0) begin
                $fdisplay(test_report, "----------------------------------------------");
                $fdisplay(test_report, "---             TEST END: FAIL             ---");
                $fdisplay(test_report, "----------------------------------------------");
            end
        end
        else begin
            `uvm_info(get_type_name(), "----------------------------------------------", UVM_NONE)
            `uvm_info(get_type_name(), "---             TEST END: PASS             ---", UVM_NONE)
            `uvm_info(get_type_name(), "----------------------------------------------", UVM_NONE)
            if (test_report != 0) begin
                $fdisplay(test_report, "----------------------------------------------");
                $fdisplay(test_report, "---             TEST END: PASS             ---");
                $fdisplay(test_report, "----------------------------------------------");
            end
        end
    endfunction

endclass : Base_Test
