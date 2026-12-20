//***************************************************************************
//Project    : My_Project
//Filename   : AXI4_Lite_Master_Agent.sv
//Created by : name_surname
//Revision   : 1.0.0
//**************************************************************************

class AXI4_Lite_Master_Agent #(parameter int ADDR_W = 32,
                               parameter int DATA_W = 64,
                               parameter int ID_W   = 4 ,
                               parameter int USER_W = 1
                             ) extends uvm_agent;

    typedef AXI4_Lite_Sequence_Item#(ADDR_W, DATA_W, ID_W, USER_W) item_t;
    `uvm_component_param_utils(AXI4_Lite_Master_Agent#(ADDR_W, DATA_W, ID_W, USER_W))

    axi4_cfg           #(ADDR_W, DATA_W, ID_W, USER_W) cfg;
    uvm_sequencer      #(item_t)                       sqr;
    axi4_master_driver #(ADDR_W, DATA_W, ID_W, USER_W) drv;
    axi4_master_monitor#(ADDR_W, DATA_W, ID_W, USER_W) mon;
    uvm_analysis_port  #(item_t)                       ap ;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        ap = new("ap", this);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(axi4_cfg#(ADDR_W,DATA_W,ID_W,USER_W))::get(this, "", "cfg", cfg))
            `uvm_fatal("AXI4_AGENT", "cfg non trovata")

        uvm_config_db#(axi4_cfg#(ADDR_W,DATA_W,ID_W,USER_W))::set(this, "*", "cfg", cfg);

        mon = axi4_master_monitor#(ADDR_W, DATA_W, ID_W, USER_W)::type_id::create("mon", this);
        if (cfg.is_active == UVM_ACTIVE) begin
            sqr = uvm_sequencer#(item_t)::type_id::create("sqr", this);
            drv = axi4_master_driver#(ADDR_W, DATA_W, ID_W, USER_W)::type_id::create("drv", this);
        end
    endfunction

     virtual function void connect_phase(uvm_phase phase);
        if (cfg.is_active == UVM_ACTIVE)
            drv.seq_item_port.connect(sqr.seq_item_export);
        mon.ap.connect(ap);
     endfunction

endclass

class AXI4_Lite_Slave_Agent #(parameter int ADDR_W = 32,
                              parameter int DATA_W = 64,
                              parameter int ID_W   = 4,
                              parameter int USER_W = 1
                            ) extends uvm_agent;

    typedef AXI4_Lite_Sequence_Item#(ADDR_W, DATA_W, ID_W, USER_W) item_t;
    `uvm_component_param_utils(AXI4_Lite_Slave_Agent#(ADDR_W, DATA_W, ID_W, USER_W))

    axi4_cfg          #(ADDR_W, DATA_W, ID_W, USER_W) cfg;
    axi4_slave_driver #(ADDR_W, DATA_W, ID_W, USER_W) drv;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(axi4_cfg#(ADDR_W,DATA_W,ID_W,USER_W))::get(this, "", "cfg", cfg))
            `uvm_fatal("AXI4_AGENT", "cfg non trovata")

        uvm_config_db#(axi4_cfg#(ADDR_W,DATA_W,ID_W,USER_W))::set(this, "*", "cfg", cfg);

        if (cfg.is_active == UVM_ACTIVE)
            drv = axi4_slave_driver#(ADDR_W, DATA_W, ID_W, USER_W)::type_id::create("drv", this);
    endfunction
endclass
