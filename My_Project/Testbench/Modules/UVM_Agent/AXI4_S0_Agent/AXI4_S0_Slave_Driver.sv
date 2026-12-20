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

    typedef struct {
        bit [ID_W-1:0]   id;
        bit [ADDR_W-1:0] addr;
        bit [7:0]        len;
        bit [2:0]        size;
        bit [1:0]        burst;
        axi4_resp_e      resp;
    } req_t;

    AXI4_S0_Config cfg;
    AXI4_S0_vif_t  vif;

    // Memoria associativa: byte indirizzabile
    protected bit [7:0] mem[bit [ADDR_W-1:0]];

    protected req_t aw_q[$];   // AW accettati in attesa dei dati W
    protected req_t b_q [$];   // write completate in attesa di risposta B
    protected req_t ar_q[$];   // AR accettati in attesa di risposta R

    function new(string name = "AXI4_S0_Slave_Driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(AXI4_S0_Config)::get(this, "", "cfg", cfg))
            `uvm_fatal("AXI4_S0_SLV", "cfg non trovata in config_db")
    endfunction

    // ── Accesso backdoor alla memoria (utile nei test) ───────────────────
    function void backdoor_write(bit [ADDR_W-1:0] addr, bit [7:0] data);
        mem[addr] = data;
    endfunction

    function bit [7:0] backdoor_read(bit [ADDR_W-1:0] addr);
        return mem.exists(addr) ? mem[addr] : 8'h00;
    endfunction

    virtual task run_phase(uvm_phase phase);
        vif = cfg.vif;
        if (vif == null)
            `uvm_fatal("AXI4_S0_SLV", "vif non impostata")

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

    function bit rnd_ready();
        return cfg.ready_random ? ($urandom_range(0, 3) != 0) : 1'b1;
    endfunction

    // Sceglie la prossima risposta: fuori ordine tra ID diversi, in ordine per lo stesso ID
    function int pick(ref req_t q[$]);
        int cand[$];
        bit first;
        foreach (q[i]) begin
            first = 1'b1;
            for (int j = 0; j < i; j++)
                if (q[j].id == q[i].id) first = 1'b0;
            if (first) cand.push_back(i);
        end
        if (!cfg.out_of_order || cand.size() == 0) return 0;
        return cand[$urandom_range(0, cand.size() - 1)];
    endfunction

    // ── AW ───────────────────────────────────────────────────────────────
    task aw_channel();
        req_t r;
        forever begin
            vif.awready <= ((aw_q.size() + b_q.size()) < cfg.max_outstanding) && rnd_ready();
            @(posedge vif.aclk);
            if (vif.awvalid === 1'b1 && vif.awready === 1'b1) begin
                r.id    = vif.awid;
                r.addr  = vif.awaddr;
                r.len   = vif.awlen;
                r.size  = vif.awsize;
                r.burst = vif.awburst;
                r.resp  = cfg.resp_for(vif.awaddr);
                aw_q.push_back(r);
            end
        end
    endtask

    // ── W: i dati seguono l'ordine degli AW ──────────────────────────────
    task w_channel();
        int unsigned     beat = 0;
        req_t            r;
        bit [ADDR_W-1:0] ba;
        bit [ADDR_W-1:0] base;
        forever begin
            vif.wready <= (aw_q.size() > 0) && rnd_ready();
            @(posedge vif.aclk);
            if (vif.wvalid === 1'b1 && vif.wready === 1'b1) begin
                r    = aw_q[0];
                ba   = item_t::calc_beat_addr(r.addr, r.len, r.size, r.burst, beat);
                base = ba - (ba % STRB_W);
                // Scrivi byte per byte in base a WSTRB
                if (r.resp == AXI_RESP_OKAY)
                    for (int b = 0; b < STRB_W; b++)
                        if (vif.wstrb[b]) mem[base + b] = vif.wdata[b*8 +: 8];
                if ((vif.wlast === 1'b1) != (beat == r.len))
                    `uvm_error("AXI4_S0_SLV", $sformatf("WLAST inatteso al beat %0d (AWLEN=%0d)", beat, r.len))
                if (vif.wlast === 1'b1 || beat == r.len) begin
                    b_q.push_back(r);
                    void'(aw_q.pop_front());
                    beat = 0;
                end
                else beat++;
            end
        end
    endtask

    // ── B ────────────────────────────────────────────────────────────────
    task b_channel();
        int   idx;
        req_t r;
        forever begin
            @(posedge vif.aclk);
            if (b_q.size() > 0) begin
                idx = pick(b_q);
                r   = b_q[idx];
                b_q.delete(idx);
                repeat (cfg.b_latency) @(posedge vif.aclk);
                vif.bid    <= r.id;
                vif.bresp  <= r.resp;
                vif.buser  <= '0;
                vif.bvalid <= 1'b1;
                do
                    @(posedge vif.aclk);
                while (vif.bready !== 1'b1);
                vif.bvalid <= 1'b0;
            end
        end
    endtask

    // ── AR ───────────────────────────────────────────────────────────────
    task ar_channel();
        req_t r;
        forever begin
            vif.arready <= (ar_q.size() < cfg.max_outstanding) && rnd_ready();
            @(posedge vif.aclk);
            if (vif.arvalid === 1'b1 && vif.arready === 1'b1) begin
                r.id    = vif.arid;
                r.addr  = vif.araddr;
                r.len   = vif.arlen;
                r.size  = vif.arsize;
                r.burst = vif.arburst;
                r.resp  = cfg.resp_for(vif.araddr);
                ar_q.push_back(r);
            end
        end
    endtask

    // ── R: un burst alla volta, scelto fuori ordine tra ID diversi ───────
    task r_channel();
        int              idx;
        req_t            r;
        bit [ADDR_W-1:0] ba;
        bit [ADDR_W-1:0] base;
        bit [DATA_W-1:0] d;
        forever begin
            @(posedge vif.aclk);
            if (ar_q.size() > 0) begin
                idx = pick(ar_q);
                r   = ar_q[idx];
                ar_q.delete(idx);
                repeat (cfg.r_latency) @(posedge vif.aclk);
                for (int i = 0; i <= r.len; i++) begin
                    ba   = item_t::calc_beat_addr(r.addr, r.len, r.size, r.burst, i);
                    base = ba - (ba % STRB_W);
                    for (int b = 0; b < STRB_W; b++)
                        d[b*8 +: 8] = mem.exists(base + b) ? mem[base + b] : 8'h00;
                    vif.rid    <= r.id;
                    vif.rdata  <= d;
                    vif.rresp  <= r.resp;
                    vif.rlast  <= (i == r.len);
                    vif.ruser  <= '0;
                    vif.rvalid <= 1'b1;
                    do
                        @(posedge vif.aclk);
                    while (vif.rready !== 1'b1);
                    vif.rvalid <= 1'b0;
                    vif.rlast  <= 1'b0;
                end
            end
        end
    endtask

endclass : AXI4_S0_Slave_Driver
