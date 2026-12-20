//***************************************************************************
//Project    : My_Project
//Filename   : AXI4_Lite_Monitor.sv
//Created by : name_surname
//Revision   : 1.0.0
//**************************************************************************

class AXI4_Lite_Monitor #(parameter int ADDR_W = 32,
                          parameter int DATA_W = 64,
                          parameter int ID_W   = 4 ,
                          parameter int USER_W = 1
                         ) extends uvm_monitor;

    `uvm_component_param_utils(AXI4_Lite_Monitor#(ADDR_W, DATA_W, ID_W, USER_W))

    localparam int STRB_W = DATA_W/8;

    typedef AXI4_Lite_Sequence_Item#(ADDR_W, DATA_W, ID_W, USER_W) item_t;
    uvm_analysis_port #(item_t) item_collected_port;

    function new(string name = "AXI4_Lite_Monitor", uvm_component parent = null);
        super.new(name, parent);
        item_collected_port = new("item_collected_port", this);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(axi4_cfg#(ADDR_W,DATA_W,ID_W,USER_W))::get( this, "", "cfg", cfg))
            `uvm_fatal("AXI4_MON", "cfg non trovata")
    endfunction

    virtual task run_phase(uvm_phase phase);
        if (cfg.m_vif == null)
            `uvm_fatal("AXI4_MON", "m_vif null")

        wait (cfg.m_vif.aresetn === 1'b1);
        fork
            monitor_writes();
            monitor_reads ();
        join
    endtask

    // Osserva AW + W + B → produce un item per burst completato
    task monitor_writes();
    forever begin
        item_t tr;
        bit [ID_W-1:0]   aw_id;
        bit [ADDR_W-1:0] aw_addr;
        bit [7:0]        aw_len;
        bit [2:0]        aw_size;
        bit [1:0]        aw_burst;
        int unsigned     n;
        int              cur = 0;

        // AW
        do @(posedge cfg.m_vif.aclk); while (!(cfg.m_vif.awvalid && cfg.m_vif.awready));
        aw_id    = cfg.m_vif.awid;
        aw_addr  = cfg.m_vif.awaddr;
        aw_len   = cfg.m_vif.awlen;
        aw_size  = cfg.m_vif.awsize;
        aw_burst = cfg.m_vif.awburst;
        n        = aw_len + 1;

        tr = item_t::type_id::create("wr_obs");
        tr.dir   = AXI_WRITE;
        tr.id    = aw_id;
        tr.addr  = aw_addr;
        tr.len   = aw_len;
        tr.size  = aw_size;
        tr.burst = axi4_burst_e'(aw_burst);
        tr.data  = new[n];
        tr.strb  = new[n];
        tr.resp  = new[1];

        // W beats
        while (cur < n) begin
          do @(posedge cfg.m_vif.aclk); while (!(cfg.m_vif.wvalid && cfg.m_vif.wready));
          tr.data[cur] = cfg.m_vif.wdata;
          tr.strb[cur] = cfg.m_vif.wstrb;
          cur++;
          if (cfg.m_vif.wlast) break;
        end

        // B
        do @(posedge cfg.m_vif.aclk); while (!(cfg.m_vif.bvalid && cfg.m_vif.bready));
        tr.resp[0] = axi4_resp_e'(cfg.m_vif.bresp);
	    
        item_collected_port.write(tr);
    end
    endtask

    // Osserva AR + R → produce un item per burst completato
    task monitor_reads();
    forever begin
        item_t tr;
        bit [ID_W-1:0]   ar_id;
        bit [ADDR_W-1:0] ar_addr;
        bit [7:0]        ar_len;
        bit [2:0]        ar_size;
        bit [1:0]        ar_burst;
        int unsigned     n;
        int              cur = 0;

        do @(posedge cfg.m_vif.aclk); while (!(cfg.m_vif.arvalid && cfg.m_vif.arready));
        ar_id    = cfg.m_vif.arid;
        ar_addr  = cfg.m_vif.araddr;
        ar_len   = cfg.m_vif.arlen;
        ar_size  = cfg.m_vif.arsize;
        ar_burst = cfg.m_vif.arburst;
        n        = ar_len + 1;

        tr = item_t::type_id::create("rd_obs");
        tr.dir   = AXI_READ;
        tr.id    = ar_id;
        tr.addr  = ar_addr;
        tr.len   = ar_len;
        tr.size  = ar_size;
        tr.burst = axi4_burst_e'(ar_burst);
        tr.data  = new[n];
        tr.resp  = new[n];

        while (cur < n) begin
          do @(posedge cfg.m_vif.aclk); while (!(cfg.m_vif.rvalid && cfg.m_vif.rready));
          tr.data[cur] = cfg.m_vif.rdata;
          tr.resp[cur] = axi4_resp_e'(cfg.m_vif.rresp);
          cur++;
          if (cfg.m_vif.rlast) break;
        end

        item_collected_port.write(tr);
    end
    endtask

endclass

endclass : AXI4_Lite_Monitor
