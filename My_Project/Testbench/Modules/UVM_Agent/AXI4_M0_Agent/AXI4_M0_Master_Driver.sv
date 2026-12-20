//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_M0_Master_Driver.sv
//Created by   : name_surname
//Description  : Driver Master AXI4: transazioni in parallelo con ID multipli
//Revision     : 1.0.0
//**************************************************************************

class AXI4_M0_Master_Driver extends uvm_driver #(AXI4_M0_Sequence_Item);
    `uvm_component_utils(AXI4_M0_Master_Driver)

    localparam int ID_W = AXI4_M0_ID_W;
    typedef AXI4_M0_Sequence_Item item_t;

    AXI4_M0_Config cfg;
    AXI4_M0_vif_t  vif;

    protected semaphore         outstanding;
    protected semaphore         aw_lock;
    protected semaphore         ar_lock;
    protected mailbox #(item_t) w_mbx;
    protected item_t            pending_wr[bit [ID_W-1:0]][$];
    protected item_t            pending_rd[bit [ID_W-1:0]][$];

    function new(string name = "AXI4_M0_Master_Driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(AXI4_M0_Config)::get(this, "", "cfg", cfg))
            `uvm_fatal("AXI4_M0_DRV", "cfg non trovata in config_db")
    endfunction

    virtual task run_phase(uvm_phase phase);
        vif = cfg.vif;
        if (vif == null)
            `uvm_fatal("AXI4_M0_DRV", "vif non impostata")

        outstanding = new(cfg.max_outstanding); // Numero di transazioni in volo
        aw_lock     = new(1); // Processo AW
        ar_lock     = new(1); // Processo AR
        w_mbx       = new() ; // Cosa delle Write per il canale W 

        idle_drive();
        wait_reset();

        // Avvio tutti i processi di Write e Read
        fork
            w_channel();
            b_channel();
            r_channel();
        join_none // Avvia e prosegui senza aspettare la fine di nessuno

        forever begin
            seq_item_port.get_next_item(req);
            outstanding.get(1); // Prendo un token
            // Avvio un processo per ogni token disponibile
            fork
                automatic item_t tr = req;
                begin
                    if (tr.dir == AXI_WRITE) do_write(tr);
                    else                     do_read (tr);
                    outstanding.put(1);  // Rimetto il token
                end
            join_none // Avvia e prosegui senza aspettare la fine di nessuno
            seq_item_port.item_done();
        end
    endtask

    // Porta tutti i segnali del Master a 0
    task idle_drive();
        vif.awvalid  <= 1'b0; vif.awid   <= '0; vif.awaddr  <= '0; vif.awlen  <= '0  ; vif.awsize <= '0;
        vif.awburst  <= '0  ; vif.awlock <= '0; vif.awcache <= '0; vif.awprot <= '0  ; vif.awqos  <= '0;
        vif.awregion <= '0  ; vif.awuser <= '0;
        vif.wvalid   <= 1'b0; vif.wdata  <= '0; vif.wstrb   <= '0; vif.wlast  <= 1'b0; vif.wuser  <= '0;
        vif.bready   <= 1'b0;
        vif.arvalid  <= 1'b0; vif.arid   <= '0; vif.araddr  <= '0; vif.arlen  <= '0  ; vif.arsize <= '0;
        vif.arburst  <= '0  ; vif.arlock <= '0; vif.arcache <= '0; vif.arprot <= '0  ; vif.arqos  <= '0;
        vif.arregion <= '0  ; vif.aruser <= '0;
        vif.rready   <= 1'b0;
    endtask

    task wait_reset();
        wait (vif.aresetn === 1'b1);
        @(posedge vif.aclk);
    endtask

    function int unsigned rnd_delay();
        if (cfg.ready_random)
            return $urandom_range(0, cfg.ready_max_delay); // tra 0 e max, estremi inclusi
        else
            return 0;    
    endfunction

    // ── Write: AW e W indipendenti (ordine W = ordine AW), poi B ─────────
    task do_write(item_t tr);
        tr.completed = 1'b0;
        pending_wr[tr.id].push_back(tr); // Salvo il dato del corretto ID
        aw_lock.get(1);
        w_mbx.put(tr);       // il canale W non attende AWREADY
        drive_aw(tr);
        aw_lock.put(1);
        wait (tr.completed);
    endtask

    task drive_aw(item_t tr);
        repeat (rnd_delay()) @(posedge vif.aclk);
        vif.awid     <= tr.id    ;
        vif.awaddr   <= tr.addr  ;
        vif.awlen    <= tr.len   ;
        vif.awsize   <= tr.size  ;
        vif.awburst  <= tr.burst ;
        vif.awlock   <= tr.lock  ;
        vif.awcache  <= tr.cache ;
        vif.awprot   <= tr.prot  ;
        vif.awqos    <= tr.qos   ;
        vif.awregion <= tr.region;
        vif.awuser   <= tr.user  ;
        vif.awvalid  <= 1'b1     ;
        do
            @(posedge vif.aclk);
        while (vif.awready !== 1'b1);
        vif.awvalid  <= 1'b0;
    endtask

    task w_channel();
        item_t tr;
        forever begin
            w_mbx.get(tr); // Quando è disponibile una Write, procedo
            for (int i = 0; i < tr.beats(); i++) begin
                repeat (rnd_delay())
                    @(posedge vif.aclk);
                vif.wdata  <= tr.wdata[i];
                vif.wstrb  <= tr.wstrb[i];
                vif.wlast  <= (i == tr.beats() - 1);
                vif.wuser  <= tr.user;
                vif.wvalid <= 1'b1;
                do
                    @(posedge vif.aclk);
                while (vif.wready !== 1'b1);
                vif.wvalid <= 1'b0;
                vif.wlast  <= 1'b0;
            end
        end
    endtask

    task b_channel();
        item_t tr;
        forever begin
            vif.bready <= cfg.ready_random ? ($urandom_range(0, 3) != 0) : 1'b1;
            @(posedge vif.aclk);
            if (vif.bvalid === 1'b1 && vif.bready === 1'b1) begin
                if (pending_wr.exists(vif.bid) && pending_wr[vif.bid].size() > 0) begin
                    tr = pending_wr[vif.bid].pop_front();
                    tr.bresp     = axi4_resp_e'(vif.bresp);
                    tr.completed = 1'b1;
                end
                else `uvm_error("AXI4_M0_DRV", $sformatf("BID %0h inatteso", vif.bid))
            end
        end
    endtask

    // ── Read: AR, poi R raccolti per ID (anche fuori ordine) ─────────────
    task do_read(item_t tr);
        tr.completed = 1'b0;
        tr.rdata     = new[tr.beats()];
        tr.rresp     = new[tr.beats()];
        tr.rbeat     = 0;
        pending_rd[tr.id].push_back(tr);
        ar_lock.get(1);
        drive_ar(tr);
        ar_lock.put(1);
        wait (tr.completed);
    endtask

    task drive_ar(item_t tr);
        repeat (rnd_delay()) @(posedge vif.aclk);
        vif.arid     <= tr.id    ;
        vif.araddr   <= tr.addr  ;
        vif.arlen    <= tr.len   ;
        vif.arsize   <= tr.size  ;
        vif.arburst  <= tr.burst ;
        vif.arlock   <= tr.lock  ;
        vif.arcache  <= tr.cache ;
        vif.arprot   <= tr.prot  ;
        vif.arqos    <= tr.qos   ;
        vif.arregion <= tr.region;
        vif.aruser   <= tr.user  ;
        vif.arvalid  <= 1'b1     ;
        do
            @(posedge vif.aclk);
        while (vif.arready !== 1'b1);
        vif.arvalid  <= 1'b0;
    endtask

    task r_channel();
        item_t tr;
        forever begin
            vif.rready <= cfg.ready_random ? ($urandom_range(0, 3) != 0) : 1'b1;
            @(posedge vif.aclk);
            if (vif.rvalid === 1'b1 && vif.rready === 1'b1) begin
                if (pending_rd.exists(vif.rid) && pending_rd[vif.rid].size() > 0) begin
                    tr = pending_rd[vif.rid][0];
                    if (tr.rbeat < tr.beats()) begin
                        tr.rdata[tr.rbeat] = vif.rdata;
                        tr.rresp[tr.rbeat] = axi4_resp_e'(vif.rresp);
                    end
                    tr.rbeat++;
                    if (vif.rlast === 1'b1) begin
                        void'(pending_rd[vif.rid].pop_front());
                        tr.completed = 1'b1;
                    end
                end
                else `uvm_error("AXI4_M0_DRV", $sformatf("RID %0h inatteso", vif.rid))
            end
        end
    endtask

endclass : AXI4_M0_Master_Driver
