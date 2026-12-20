//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_M0_Monitor.sv
//Created by   : name_surname
//Description  : Monitor AXI4: ricostruisce le transazioni dai 5 canali
//Revision     : 1.0.0
//**************************************************************************

class AXI4_M0_Monitor extends uvm_monitor;
    `uvm_component_utils(AXI4_M0_Monitor)

    localparam int DATA_W = AXI4_M0_DATA_W;
    localparam int ID_W   = AXI4_M0_ID_W;
    localparam int STRB_W = AXI4_M0_STRB_W;
    typedef AXI4_M0_Sequence_Item item_t;

    AXI4_M0_Config                   cfg;
    AXI4_M0_vif_t                    vif;
    uvm_analysis_port #(item_t)   item_collected_port;

    protected item_t aw_q[$];                        // AW in attesa dei dati
    protected item_t wb_q[$];                        // burst W completi in attesa di AW
    protected item_t wr_wait_b[bit [ID_W-1:0]][$];   // write in attesa di B
    protected item_t rd_pending[bit [ID_W-1:0]][$];  // read in corso

    int unsigned num_writes;
    int unsigned num_reads;

    function new(string name = "AXI4_M0_Monitor", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(AXI4_M0_Config)::get(this, "", "cfg", cfg))
            `uvm_fatal("AXI4_M0_MON", "cfg non trovata in config_db")
        item_collected_port = new("item_collected_port", this);
    endfunction

    virtual task run_phase(uvm_phase phase);
        vif = cfg.vif;
        if (vif == null)
            `uvm_fatal("AXI4_M0_MON", "vif non impostata")
        wait (vif.aresetn === 1'b1);
        fork
            mon_aw();
            mon_w ();
            mon_b ();
            mon_ar();
            mon_r ();
        join
    endtask

    task mon_aw();
        item_t tr;
        forever begin
            @(posedge vif.aclk);
            if (vif.aresetn === 1'b1 && vif.awvalid === 1'b1 && vif.awready === 1'b1) begin
                tr = item_t::type_id::create("aw_tr");
                tr.dir    = AXI_WRITE;
                tr.id     = vif.awid;
                tr.addr   = vif.awaddr;
                tr.len    = vif.awlen;
                tr.size   = vif.awsize;
                tr.burst  = axi4_burst_e'(vif.awburst);
                tr.lock   = vif.awlock;
                tr.cache  = vif.awcache;
                tr.prot   = vif.awprot;
                tr.qos    = vif.awqos;
                tr.region = vif.awregion;
                tr.user   = vif.awuser;
                aw_q.push_back(tr);
                pair_writes();
            end
        end
    endtask

    task mon_w();
        bit [DATA_W-1:0] d[$];
        bit [STRB_W-1:0] s[$];
        item_t           tr;
        forever begin
            @(posedge vif.aclk);
            if (vif.aresetn === 1'b1 && vif.wvalid === 1'b1 && vif.wready === 1'b1) begin
                d.push_back(vif.wdata);
                s.push_back(vif.wstrb);
                if (vif.wlast === 1'b1) begin
                    tr = item_t::type_id::create("w_tr");
                    tr.wdata = new[d.size()];
                    tr.wstrb = new[s.size()];
                    foreach (d[i]) begin
                        tr.wdata[i] = d[i];
                        tr.wstrb[i] = s[i];
                    end
                    d.delete();
                    s.delete();
                    wb_q.push_back(tr);
                    pair_writes();
                end
            end
        end
    endtask

    // Associa ogni AW al suo burst W (stesso ordine)
    function void pair_writes();
        item_t aw, w;
        while (aw_q.size() > 0 && wb_q.size() > 0) begin
            aw = aw_q.pop_front();
            w  = wb_q.pop_front();
            aw.wdata = w.wdata;
            aw.wstrb = w.wstrb;
            if (aw.wdata.size() != aw.beats())
                `uvm_error("AXI4_M0_MON", $sformatf("WLAST non sull'ultimo beat: attesi %0d beat, ricevuti %0d", aw.beats(), aw.wdata.size()))
            wr_wait_b[aw.id].push_back(aw);
        end
    endfunction

    task mon_b();
        item_t tr;
        forever begin
            @(posedge vif.aclk);
            if (vif.aresetn === 1'b1 && vif.bvalid === 1'b1 && vif.bready === 1'b1) begin
                if (wr_wait_b.exists(vif.bid) && wr_wait_b[vif.bid].size() > 0) begin
                    tr = wr_wait_b[vif.bid].pop_front();
                    tr.bresp     = axi4_resp_e'(vif.bresp);
                    tr.completed = 1'b1;
                    num_writes++;
                    `uvm_info("AXI4_M0_MON", tr.convert2string(), UVM_HIGH)
                    item_collected_port.write(tr);
                end
                else `uvm_error("AXI4_M0_MON", $sformatf("Risposta B con BID %0h senza write corrispondente", vif.bid))
            end
        end
    endtask

    task mon_ar();
        item_t tr;
        forever begin
            @(posedge vif.aclk);
            if (vif.aresetn === 1'b1 && vif.arvalid === 1'b1 && vif.arready === 1'b1) begin
                tr = item_t::type_id::create("ar_tr");
                tr.dir    = AXI_READ;
                tr.id     = vif.arid;
                tr.addr   = vif.araddr;
                tr.len    = vif.arlen;
                tr.size   = vif.arsize;
                tr.burst  = axi4_burst_e'(vif.arburst);
                tr.lock   = vif.arlock;
                tr.cache  = vif.arcache;
                tr.prot   = vif.arprot;
                tr.qos    = vif.arqos;
                tr.region = vif.arregion;
                tr.user   = vif.aruser;
                tr.rdata  = new[tr.beats()];
                tr.rresp  = new[tr.beats()];
                tr.rbeat  = 0;
                rd_pending[tr.id].push_back(tr);
            end
        end
    endtask

    task mon_r();
        item_t tr;
        forever begin
            @(posedge vif.aclk);
            if (vif.aresetn === 1'b1 && vif.rvalid === 1'b1 && vif.rready === 1'b1) begin
                if (rd_pending.exists(vif.rid) && rd_pending[vif.rid].size() > 0) begin
                    tr = rd_pending[vif.rid][0];
                    if (tr.rbeat < tr.beats()) begin
                        tr.rdata[tr.rbeat] = vif.rdata;
                        tr.rresp[tr.rbeat] = axi4_resp_e'(vif.rresp);
                    end
                    tr.rbeat++;
                    if (vif.rlast === 1'b1) begin
                        if (tr.rbeat != tr.beats())
                            `uvm_error("AXI4_M0_MON", $sformatf("RLAST non sull'ultimo beat: attesi %0d, ricevuti %0d", tr.beats(), tr.rbeat))
                        void'(rd_pending[vif.rid].pop_front());
                        tr.completed = 1'b1;
                        num_reads++;
                        `uvm_info("AXI4_M0_MON", tr.convert2string(), UVM_HIGH)
                        item_collected_port.write(tr);
                    end
                end
                else `uvm_error("AXI4_M0_MON", $sformatf("Dato R con RID %0h senza AR corrispondente", vif.rid))
            end
        end
    endtask

    function void report_phase(uvm_phase phase);
        `uvm_info("AXI4_M0_MON", $sformatf("Transazioni osservate: %0d write, %0d read", num_writes, num_reads), UVM_LOW)
    endfunction

endclass : AXI4_M0_Monitor
