//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_S0_Monitor.sv
//Created by   : name_surname
//Description  : Monitor AXI4: ricostruisce le transazioni dai 5 canali
//Revision     : 1.0.0
//**************************************************************************

class AXI4_S0_Monitor extends uvm_monitor;
    `uvm_component_utils(AXI4_S0_Monitor)

    localparam int DATA_W = AXI4_S0_DATA_W;
    localparam int ID_W   = AXI4_S0_ID_W;
    localparam int STRB_W = AXI4_S0_STRB_W;
    typedef AXI4_S0_Sequence_Item item_t;

    AXI4_S0_Config              cfg;
    AXI4_S0_vif_t               vif;
    uvm_analysis_port #(item_t) item_collected_port; // Uscita verso Scoreboard e Coverage

    protected item_t aw_q[$];                        // AW visti, in attesa dei dati W
    protected item_t wb_q[$];                        // Burst W completi, in attesa del loro AW
    protected item_t wr_wait_b[bit [ID_W-1:0]][$];   // Write complete, in attesa della risposta B
    protected item_t rd_pending[bit [ID_W-1:0]][$];  // Read in corso, in attesa dei dati R

    int unsigned num_writes; // Contatori per il report finale
    int unsigned num_reads;

    function new(string name = "AXI4_S0_Monitor", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //-----------------------------------------------------------------------
    // BUILD PHASE
    //-----------------------------------------------------------------------
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db #(AXI4_S0_Config)::get(this, "", "cfg", cfg)) begin
            `uvm_fatal("AXI4_S0_MON", "cfg non trovata in config_db")
        end
        item_collected_port = new("item_collected_port", this);
    endfunction

    //-----------------------------------------------------------------------
    // RUN PHASE
    //-----------------------------------------------------------------------
    // Il monitor non guida nessun segnale: osserva soltanto i 5 canali
    virtual task run_phase(uvm_phase phase);
        vif = cfg.vif;
        if (vif == null) begin
            `uvm_fatal("AXI4_S0_MON", "vif non impostata")
        end

        wait (vif.aresetn === 1'b1);

        // Un processo per ogni canale, tutti in parallelo
        fork
            mon_aw();
            mon_w ();
            mon_b ();
            mon_ar();
            mon_r ();
        join
    endtask

    //-----------------------------------------------------------------------
    // CANALE AW
    //-----------------------------------------------------------------------
    task mon_aw();
        item_t item;

        forever begin
            @(posedge vif.aclk);

            // Il trasferimento avviene quando VALID e READY sono entrambi a 1
            if (vif.aresetn === 1'b1 && vif.awvalid === 1'b1 && vif.awready === 1'b1) begin
                item = item_t::type_id::create("aw_item");
                item.dir    = AXI_WRITE;
                item.id     = vif.awid;
                item.addr   = vif.awaddr;
                item.len    = vif.awlen;
                item.size   = vif.awsize;
                item.burst  = axi4_burst_e'(vif.awburst);
                item.lock   = vif.awlock;
                item.cache  = vif.awcache;
                item.prot   = vif.awprot;
                item.qos    = vif.awqos;
                item.region = vif.awregion;
                item.user   = vif.awuser;
                aw_q.push_back(item);
                pair_writes();
            end
        end
    endtask

    //-----------------------------------------------------------------------
    // CANALE W
    //-----------------------------------------------------------------------
    // Raccoglie i beat finché non vede WLAST: a quel punto il burst è completo
    task mon_w();
        bit [DATA_W-1:0] data_list[$];
        bit [STRB_W-1:0] strb_list[$];
        item_t           item;

        forever begin
            @(posedge vif.aclk);

            if (vif.aresetn === 1'b1 && vif.wvalid === 1'b1 && vif.wready === 1'b1) begin
                data_list.push_back(vif.wdata);
                strb_list.push_back(vif.wstrb);

                if (vif.wlast === 1'b1) begin
                    item = item_t::type_id::create("w_item");
                    item.wdata = new[data_list.size()];
                    item.wstrb = new[strb_list.size()];

                    foreach (data_list[i]) begin
                        item.wdata[i] = data_list[i];
                        item.wstrb[i] = strb_list[i];
                    end

                    data_list.delete();
                    strb_list.delete();
                    wb_q.push_back(item);
                    pair_writes();
                end
            end
        end
    endtask

    // Abbina ogni AW al suo burst W (stesso ordine di arrivo)
    function void pair_writes();
        item_t aw_item;
        item_t w_item;

        while (aw_q.size() > 0 && wb_q.size() > 0) begin
            aw_item = aw_q.pop_front();
            w_item  = wb_q.pop_front();

            aw_item.wdata = w_item.wdata;
            aw_item.wstrb = w_item.wstrb;

            if (aw_item.wdata.size() != aw_item.beats()) begin
                `uvm_error("AXI4_S0_MON", $sformatf("WLAST non sull'ultimo beat: attesi %0d beat, ricevuti %0d", aw_item.beats(), aw_item.wdata.size()))
            end

            wr_wait_b[aw_item.id].push_back(aw_item);
        end
    endfunction

    //-----------------------------------------------------------------------
    // CANALE B
    //-----------------------------------------------------------------------
    // La write è finita: aggiungo la risposta e pubblico l'item
    task mon_b();
        item_t item;

        forever begin
            @(posedge vif.aclk);

            if (vif.aresetn === 1'b1 && vif.bvalid === 1'b1 && vif.bready === 1'b1) begin
                if (wr_wait_b.exists(vif.bid) && wr_wait_b[vif.bid].size() > 0) begin
                    item = wr_wait_b[vif.bid].pop_front();
                    item.bresp     = axi4_resp_e'(vif.bresp);
                    item.completed = 1'b1;
                    num_writes++;
                    `uvm_info("AXI4_S0_MON", item.convert2string(), UVM_HIGH)
                    item_collected_port.write(item);
                end
                else begin
                    `uvm_error("AXI4_S0_MON", $sformatf("Risposta B con BID %0h senza write corrispondente", vif.bid))
                end
            end
        end
    endtask

    //-----------------------------------------------------------------------
    // CANALE AR
    //-----------------------------------------------------------------------
    // Una read è iniziata: preparo l'item e aspetto i suoi dati
    task mon_ar();
        item_t item;

        forever begin
            @(posedge vif.aclk);

            if (vif.aresetn === 1'b1 && vif.arvalid === 1'b1 && vif.arready === 1'b1) begin
                item = item_t::type_id::create("ar_item");
                item.dir    = AXI_READ;
                item.id     = vif.arid;
                item.addr   = vif.araddr;
                item.len    = vif.arlen;
                item.size   = vif.arsize;
                item.burst  = axi4_burst_e'(vif.arburst);
                item.lock   = vif.arlock;
                item.cache  = vif.arcache;
                item.prot   = vif.arprot;
                item.qos    = vif.arqos;
                item.region = vif.arregion;
                item.user   = vif.aruser;
                item.rdata  = new[item.beats()];
                item.rresp  = new[item.beats()];
                item.rbeat  = 0;
                rd_pending[item.id].push_back(item);
            end
        end
    endtask

    //-----------------------------------------------------------------------
    // CANALE R
    //-----------------------------------------------------------------------
    // Raccoglie i beat; con RLAST la read è finita e pubblico l'item
    task mon_r();
        item_t item;

        forever begin
            @(posedge vif.aclk);

            if (vif.aresetn === 1'b1 && vif.rvalid === 1'b1 && vif.rready === 1'b1) begin
                if (rd_pending.exists(vif.rid) && rd_pending[vif.rid].size() > 0) begin
                    item = rd_pending[vif.rid][0]; // La read più vecchia con quell'ID

                    if (item.rbeat < item.beats()) begin
                        item.rdata[item.rbeat] = vif.rdata;
                        item.rresp[item.rbeat] = axi4_resp_e'(vif.rresp);
                    end
                    item.rbeat++;

                    if (vif.rlast === 1'b1) begin
                        if (item.rbeat != item.beats()) begin
                            `uvm_error("AXI4_S0_MON", $sformatf("RLAST non sull'ultimo beat: attesi %0d, ricevuti %0d", item.beats(), item.rbeat))
                        end
                        void'(rd_pending[vif.rid].pop_front());
                        item.completed = 1'b1;
                        num_reads++;
                        `uvm_info("AXI4_S0_MON", item.convert2string(), UVM_HIGH)
                        item_collected_port.write(item);
                    end
                end
                else begin
                    `uvm_error("AXI4_S0_MON", $sformatf("Dato R con RID %0h senza AR corrispondente", vif.rid))
                end
            end
        end
    endtask

    //-----------------------------------------------------------------------
    // REPORT PHASE
    //-----------------------------------------------------------------------
    function void report_phase(uvm_phase phase);
        `uvm_info("AXI4_S0_MON", $sformatf("Transazioni osservate: %0d write, %0d read", num_writes, num_reads), UVM_LOW)
    endfunction

endclass : AXI4_S0_Monitor
