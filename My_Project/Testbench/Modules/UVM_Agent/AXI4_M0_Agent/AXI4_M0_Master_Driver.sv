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

    // Prendo le configurazioni del Master
    AXI4_M0_Config cfg;
    AXI4_M0_vif_t  vif;

    protected semaphore         outstanding_sem;
    protected semaphore         aw_lock_sem;
    protected semaphore         ar_lock_sem;
    protected mailbox #(item_t) w_mbx;
    protected item_t            pending_wr[bit [ID_W-1:0]][$];
    protected item_t            pending_rd[bit [ID_W-1:0]][$];

    function new(string name = "AXI4_M0_Master_Driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //-----------------------------------------------------------------------
    // BUILD PHASE
    //-----------------------------------------------------------------------
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db #(AXI4_M0_Config)::get(this, "", "cfg", cfg)) begin
            `uvm_fatal("AXI4_M0_DRV", "cfg non trovata in config_db")
        end
        if (cfg.max_outstanding == 0) begin
            `uvm_fatal("AXI4_M0_DRV", "max_outstanding deve essere maggiore di zero")
        end
    endfunction

    //-----------------------------------------------------------------------
    // RUN PHASE
    //-----------------------------------------------------------------------
    virtual task run_phase(uvm_phase phase);
        vif = cfg.vif;
        if (vif == null)
            `uvm_fatal("AXI4_M0_DRV", "vif non impostata")

        outstanding_sem = new(cfg.max_outstanding); // Numero di transazioni in volo
        aw_lock_sem     = new(1);                   // Processo AW
        ar_lock_sem     = new(1);                   // Processo AR
        w_mbx           = new( );                   // Cosa delle Write per il canale W 

        idle_drive();
        wait_reset();

        // Avvio tutti i processi di Write e Read
        fork
            w_channel();
            b_channel();
            r_channel();
        join_none // Avvia e prosegui senza aspettare la fine di nessuno

        forever begin
            // Attendo un nuovo Sequence Item dal sequencer.
            seq_item_port.get_next_item(req);

            // Prendo un token
            outstanding_sem.get(1);

            // Avvio un processo per ogni token disponibile
            fork
                automatic item_t item = req;
                begin
                    if (item.dir == AXI_WRITE) begin
                        do_write(item);
                    end
                    else begin
                        do_read(item);
                    end

                    outstanding_sem.put(1);
                end
            join_none // Avvia e prosegui senza aspettare la fine di nessuno
            seq_item_port.item_done();
        end
    endtask

    //-----------------------------------------------------------------------
    // INIZIALIZZAZIONE DEI SEGNALI MASTER
    //-----------------------------------------------------------------------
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

    //-----------------------------------------------------------------------
    // SCRITTURA: PREPARAZIONE GESTIONE CANALE W e AW
    //-----------------------------------------------------------------------
    task do_write(item_t item);
        item.completed = 1'b0;

        // Prendo un token
        aw_lock_sem.get(1);

        // Metto l'item nella posizione giusta in base all'ID
        pending_wr[item.id].push_back(item);

        // Metto il dato disponibile alla task "w_channel"
        // Tanto la W è indipendente da AW
        w_mbx.put(item); // Parte W
        drive_aw (item); // Parte AW

        // Cedo il token
        aw_lock_sem.put(1);

        // Il canale B segnalera' il completamento della scrittura.
        wait (item.completed);
    endtask

    task drive_aw(item_t item);
        repeat (rnd_delay()) @(posedge vif.aclk);
        vif.awid     <= item.id    ;
        vif.awaddr   <= item.addr  ;
        vif.awlen    <= item.len   ;
        vif.awsize   <= item.size  ;
        vif.awburst  <= item.burst ;
        vif.awlock   <= item.lock  ;
        vif.awcache  <= item.cache ;
        vif.awprot   <= item.prot  ;
        vif.awqos    <= item.qos   ;
        vif.awregion <= item.region;
        vif.awuser   <= item.user  ;
        vif.awvalid  <= 1'b1     ;
        do
            @(posedge vif.aclk);
        while (vif.awready !== 1'b1);
        vif.awvalid  <= 1'b0;
    endtask

    task w_channel();
        item_t item;

        forever begin
            w_mbx.get(item);

            for (int i = 0; i < item.beats(); i++) begin
                repeat (rnd_delay()) begin
                    @(posedge vif.aclk);
                end

                vif.wdata     <= item.wdata[i];
                vif.wstrb     <= item.wstrb[i];
                if (i < item.beats() - 1)
                    vif.wlast <= 1'b0;
                else
                    vif.wlast <= 1'b1;
                vif.wuser     <= item.user;
                vif.wvalid    <= 1'b1;

                // Mantengo VALID e payload finche' lo slave accetta il beat.
                do begin
                    @(posedge vif.aclk);
                end while (vif.wready !== 1'b1);

                vif.wvalid <= 1'b0;
                vif.wlast  <= 1'b0;
            end
        end
    endtask

    //-----------------------------------------------------------------------
    // CANALE B: RISPOSTE DI SCRITTURA
    //-----------------------------------------------------------------------
    task b_channel();
        item_t item;
        forever begin
            vif.bready <= cfg.ready_random ? ($urandom_range(0, 3) != 0) : 1'b1;
            @(posedge vif.aclk);
            if (vif.bvalid === 1'b1 && vif.bready === 1'b1) begin
                if (pending_wr.exists(vif.bid) && pending_wr[vif.bid].size() > 0) begin
                    item = pending_wr[vif.bid].pop_front();
                    item.bresp     = axi4_resp_e'(vif.bresp);
                    item.completed = 1'b1;
                end
                else `uvm_error("AXI4_M0_DRV", $sformatf("BID %0h inatteso", vif.bid))
            end
        end
    endtask

    //-----------------------------------------------------------------------
    // LETTURA: PREPARAZIONE E CANALE AR
    //-----------------------------------------------------------------------
    task do_read(item_t item);
        item.completed = 1'b0;
        item.rdata     = new[item.beats()];
        item.rresp     = new[item.beats()];
        item.rbeat     = 0;

        // Metto l'item nella posizione giusta in base all'ID
        pending_rd[item.id].push_back(item);

        // Prendo un token
        ar_lock_sem.get(1);
        drive_ar(item); // Parte AR

        // Cedo il token
        ar_lock_sem.put(1);
        wait (item.completed);
    endtask

    task drive_ar(item_t item);
        repeat (rnd_delay()) @(posedge vif.aclk);
        vif.arid     <= item.id    ;
        vif.araddr   <= item.addr  ;
        vif.arlen    <= item.len   ;
        vif.arsize   <= item.size  ;
        vif.arburst  <= item.burst ;
        vif.arlock   <= item.lock  ;
        vif.arcache  <= item.cache ;
        vif.arprot   <= item.prot  ;
        vif.arqos    <= item.qos   ;
        vif.arregion <= item.region;
        vif.aruser   <= item.user  ;
        vif.arvalid  <= 1'b1       ;
        do
            @(posedge vif.aclk);
        while (vif.arready !== 1'b1);
        vif.arvalid  <= 1'b0;
    endtask

    //-----------------------------------------------------------------------
    // CANALE R: DATI E RISPOSTE DI LETTURA
    //-----------------------------------------------------------------------
    task r_channel();
        item_t item;

        forever begin
            // Generazione casuale del ready
            if (cfg.ready_random == 1'b1) begin
                if ($urandom_range(0, 3) != 0) begin
                    vif.rready <= 1'b1;
                end
                else begin
                    vif.rready <= 1'b0;
                end
            end
            else begin
                vif.rready <= 1'b1;
            end
            @(posedge vif.aclk);

            // Quando l'handshake è pronto inizio a ricevere dati
            if (vif.rvalid === 1'b1 && vif.rready === 1'b1) begin
                // Cerco se l'ID lo ho in coda
                if (pending_rd.exists(vif.rid) && pending_rd[vif.rid].size() > 0) begin
                    item = pending_rd[vif.rid][0]; // Seleziono la prima transazione della coda associada a RID

                    // rbeat tiene conto dei pacchetti ricevuti
                    // prendo i dati ricevuti
                    if (item.rbeat < item.beats()) begin
                        item.rdata[item.rbeat] = vif.rdata;
                        item.rresp[item.rbeat] = axi4_resp_e'(vif.rresp);
                    end
                    else begin
                        `uvm_error("AXI4_M0_DRV", $sformatf("Troppi beat per RID %0h", vif.rid))
                    end

                    item.rbeat++;

                    if (vif.rlast === 1'b1) begin
                        if (item.rbeat != item.beats()) begin
                            `uvm_error("AXI4_M0_DRV", $sformatf("RLAST inatteso per RID %0h: ricevuti %0d beat, attesi %0d", vif.rid, item.rbeat, item.beats()))
                        end
                        // Rimuovo il primo elemento della coda
                        void'(pending_rd[vif.rid].pop_front());
                        item.completed = 1'b1;
                    end
                    else if (item.rbeat == item.beats()) begin
                        `uvm_error("AXI4_M0_DRV", $sformatf("RLAST mancante per RID %0h", vif.rid))
                    end
                end
                else begin
                    `uvm_error("AXI4_M0_DRV", $sformatf("RID %0h inatteso", vif.rid))
                end
            end
        end
    endtask

endclass : AXI4_M0_Master_Driver
