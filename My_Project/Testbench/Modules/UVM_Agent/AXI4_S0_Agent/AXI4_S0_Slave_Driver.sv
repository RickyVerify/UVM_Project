//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_S0_Slave_Driver.sv
//Created by   : name_surname
//Description  : Driver Slave AXI4 reattivo con memoria interna e risposte fuori ordine
//Revision     : 1.0.0
//**************************************************************************

class AXI4_S0_Slave_Driver extends uvm_driver #(AXI4_S0_Sequence_Item);
    `uvm_component_utils(AXI4_S0_Slave_Driver)

    localparam int ADDR_W = AXI4_S0_ADDR_W;
    localparam int DATA_W = AXI4_S0_DATA_W;
    localparam int ID_W   = AXI4_S0_ID_W;
    localparam int STRB_W = AXI4_S0_STRB_W;
    typedef AXI4_S0_Sequence_Item item_t;

    // Richiesta accettata dallo slave: i campi che servono per rispondere
    typedef struct {
        bit [ID_W-1:0]   id   ;
        bit [ADDR_W-1:0] addr ;
        bit [7:0]        len  ;
        bit [2:0]        size ;
        axi4_burst_e     burst;
        axi4_resp_e      resp ; // OKAY oppure errore (vedi regioni di errore nella config)
    } request_t;

    // Prendo le configurazioni dello Slave
    AXI4_S0_Config cfg;
    AXI4_S0_vif_t  vif;

    // Memoria associativa: un elemento per ogni byte scritto.
    // Gli indirizzi mai scritti non esistono e quando vengono letti danno 0.
    protected bit [7:0] mem[bit [ADDR_W-1:0]];

    protected request_t aw_q[$]; // AW accettati, in attesa dei dati W
    protected request_t b_q [$]; // Write completate, in attesa della risposta B
    protected request_t ar_q[$]; // AR accettati, in attesa dei dati R

    function new(string name = "AXI4_S0_Slave_Driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //-----------------------------------------------------------------------
    // BUILD PHASE
    //-----------------------------------------------------------------------
    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);

        if (!uvm_config_db #(AXI4_S0_Config)::get(this, "", "cfg", cfg)) begin
            `uvm_fatal("AXI4_S0_SLV", "cfg non trovata in config_db")
        end
    endfunction

    //-----------------------------------------------------------------------
    // ACCESSO BACKDOOR ALLA MEMORIA
    //-----------------------------------------------------------------------
    // Utile nei test: scrive/legge un byte senza passare dal bus
    function void backdoor_write(bit [ADDR_W-1:0] addr, bit [7:0] data);
        mem[addr] = data;
    endfunction

    function bit [7:0] backdoor_read(bit [ADDR_W-1:0] addr);
        if (mem.exists(addr)) begin
            return mem[addr];
        end
        else begin
            return 8'h00;
        end
    endfunction

    //-----------------------------------------------------------------------
    // RUN PHASE
    //-----------------------------------------------------------------------
    // Lo slave non riceve item dal sequencer: reagisce a quello che vede sul bus
    virtual task run_phase(uvm_phase phase);
        vif = cfg.vif;
        if (vif == null) begin
            `uvm_fatal("AXI4_S0_SLV", "vif non impostata")
        end

        // Segnali dello slave a riposo
        vif.awready <= 1'b0;
        vif.wready  <= 1'b0;
        vif.bvalid  <= 1'b0; vif.bid <= '0; vif.bresp <= '0; vif.buser <= '0;
        vif.arready <= 1'b0;
        vif.rvalid  <= 1'b0; vif.rid <= '0; vif.rdata <= '0; vif.rresp <= '0; vif.rlast <= 1'b0; vif.ruser <= '0;

        wait (vif.aresetn === 1'b1);
        @(posedge vif.aclk);

        // I 5 canali sono indipendenti: li eseguo in parallelo
        fork
            aw_channel();
            w_channel ();
            b_channel ();
            ar_channel();
            r_channel ();
        join
    endtask

    //-----------------------------------------------------------------------
    // FUNZIONI DI SUPPORTO
    //-----------------------------------------------------------------------
    // Valore per i segnali READY: tre volte su quattro 1, una volta su quattro 0
    function bit rnd_ready();
        if (cfg.ready_random) begin
            return ($urandom_range(0, 3) != 0);
        end
        else begin
            return 1'b1;
        end
    endfunction

    // Sceglie quale richiesta della coda servire (restituisce la sua posizione).
    // Regola AXI: con lo stesso ID si risponde in ordine, con ID diversi si può
    // rispondere in qualsiasi ordine. I candidati sono quindi la prima richiesta di ogni ID.
    // Con out_of_order = 0 si serve sempre la prima della coda.
    function int pick(ref request_t q[$]);
        int candidates[$];
        bit id_already_seen;

        foreach (q[i]) begin
            id_already_seen = 1'b0;

            for (int j = 0; j < i; j++) begin
                if (q[j].id == q[i].id) begin
                    id_already_seen = 1'b1;
                end
            end

            if (!id_already_seen) begin
                candidates.push_back(i);
            end
        end

        if (!cfg.out_of_order || candidates.size() == 0) begin
            return 0;
        end
        return candidates[$urandom_range(0, candidates.size() - 1)];
    endfunction

    //-----------------------------------------------------------------------
    // CANALE AW
    //-----------------------------------------------------------------------
    // Accetta gli indirizzi di scrittura
    task aw_channel();
        request_t request;

        forever begin
            // Accetto solo se non ho già troppe richieste in sospeso
            vif.awready <= ((aw_q.size() + b_q.size()) < cfg.max_outstanding) && rnd_ready();
            @(posedge vif.aclk);

            if (vif.awvalid === 1'b1 && vif.awready === 1'b1) begin
                request.id    = vif.awid;
                request.addr  = vif.awaddr;
                request.len   = vif.awlen;
                request.size  = vif.awsize;
                request.burst = axi4_burst_e'(vif.awburst);
                request.resp  = cfg.resp_for(vif.awaddr); // OKAY o errore, in base all'indirizzo
                aw_q.push_back(request);
            end
        end
    endtask

    //-----------------------------------------------------------------------
    // CANALE W
    //-----------------------------------------------------------------------
    // I dati arrivano nello stesso ordine degli AW: appartengono sempre alla prima richiesta di aw_q
    task w_channel();
        int unsigned     beat = 0; // Beat corrente nel burst
        request_t        request;
        bit [ADDR_W-1:0] beat_address;
        bit [ADDR_W-1:0] base_addr;

        forever begin
            // Posso ricevere dati solo se c'è un indirizzo a cui associarli
            vif.wready <= (aw_q.size() > 0) && rnd_ready();
            @(posedge vif.aclk);

            if (vif.wvalid === 1'b1 && vif.wready === 1'b1) begin
                request      = aw_q[0];
                beat_address = item_t::calc_beat_addr(request.addr, request.len, request.size, request.burst, beat);
                base_addr    = beat_address - (beat_address % STRB_W); // Inizio della "riga" di byte del bus

                // Scrivo byte per byte, solo dove WSTRB = 1 (e solo se non è una regione di errore)
                if (request.resp == AXI_RESP_OKAY) begin
                    for (int b = 0; b < STRB_W; b++) begin
                        if (vif.wstrb[b]) begin
                            mem[base_addr + b] = vif.wdata[b*8 +: 8];
                        end
                    end
                end

                // WLAST deve essere a 1 esattamente sull'ultimo beat
                if ((vif.wlast === 1'b1) != (beat == request.len)) begin
                    `uvm_error("AXI4_S0_SLV", $sformatf("WLAST inatteso al beat %0d (AWLEN=%0d)", beat, request.len))
                end

                if (vif.wlast === 1'b1 || beat == request.len) begin
                    b_q.push_back(request); // Burst finito: ora serve la risposta B
                    void'(aw_q.pop_front());
                    beat = 0;
                end
                else begin
                    beat++;
                end
            end
        end
    endtask

    //-----------------------------------------------------------------------
    // CANALE B
    //-----------------------------------------------------------------------
    // Manda le risposte di scrittura
    task b_channel();
        int       index;
        request_t request;

        forever begin
            @(posedge vif.aclk);

            if (b_q.size() > 0) begin
                index   = pick(b_q); // Quale risposta mandare
                request = b_q[index];
                b_q.delete(index);

                repeat (cfg.b_latency) begin
                    @(posedge vif.aclk);
                end

                vif.bid    <= request.id;
                vif.bresp  <= request.resp;
                vif.buser  <= '0;
                vif.bvalid <= 1'b1;
                do begin
                    @(posedge vif.aclk);
                end while (vif.bready !== 1'b1);
                vif.bvalid <= 1'b0;
            end
        end
    endtask

    //-----------------------------------------------------------------------
    // CANALE AR
    //-----------------------------------------------------------------------
    // Accetta gli indirizzi di lettura
    task ar_channel();
        request_t request;

        forever begin
            vif.arready <= (ar_q.size() < cfg.max_outstanding) && rnd_ready();
            @(posedge vif.aclk);

            if (vif.arvalid === 1'b1 && vif.arready === 1'b1) begin
                request.id    = vif.arid;
                request.addr  = vif.araddr;
                request.len   = vif.arlen;
                request.size  = vif.arsize;
                request.burst = axi4_burst_e'(vif.arburst);
                request.resp  = cfg.resp_for(vif.araddr);
                ar_q.push_back(request);
            end
        end
    endtask

    //-----------------------------------------------------------------------
    // CANALE R
    //-----------------------------------------------------------------------
    // Manda i dati letti, un burst intero alla volta
    task r_channel();
        int              index;
        request_t        request;
        bit [ADDR_W-1:0] beat_address;
        bit [ADDR_W-1:0] base_addr;
        bit [DATA_W-1:0] data;

        forever begin
            @(posedge vif.aclk);

            if (ar_q.size() > 0) begin
                index   = pick(ar_q); // Quale lettura servire
                request = ar_q[index];
                ar_q.delete(index);

                repeat (cfg.r_latency) begin
                    @(posedge vif.aclk);
                end

                for (int i = 0; i <= request.len; i++) begin
                    // Costruisco il dato del beat leggendo i byte dalla memoria (0 se mai scritti)
                    beat_address = item_t::calc_beat_addr(request.addr, request.len, request.size, request.burst, i);
                    base_addr    = beat_address - (beat_address % STRB_W);

                    for (int b = 0; b < STRB_W; b++) begin
                        if (mem.exists(base_addr + b)) begin
                            data[b*8 +: 8] = mem[base_addr + b];
                        end
                        else begin
                            data[b*8 +: 8] = 8'h00;
                        end
                    end

                    vif.rid    <= request.id;
                    vif.rdata  <= data;
                    vif.rresp  <= request.resp;
                    vif.rlast  <= (i == request.len); // RLAST = 1 sull'ultimo beat
                    vif.ruser  <= '0;
                    vif.rvalid <= 1'b1;
                    do begin
                        @(posedge vif.aclk);
                    end while (vif.rready !== 1'b1);
                    vif.rvalid <= 1'b0;
                    vif.rlast  <= 1'b0;
                end
            end
        end
    endtask

endclass : AXI4_S0_Slave_Driver
