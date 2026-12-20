//***************************************************************************
//Project    : My_Project
//Filename   : AXI4_Lite_Driver_Slave.sv
//Created by : name_surname
//Revision   : 1.0.0
//**************************************************************************

class AXI4_Lite_Driver_Slave #(parameter int ADDR_W = 32,
                                parameter int DATA_W = 64,
                                parameter int ID_W   = 4 ,
                                parameter int USER_W = 1
                              ) extends uvm_driver #(AXI4_Lite_Sequence_Item#(ADDR_W, DATA_W, ID_W, USER_W));

    localparam int STRB_W = DATA_W/8;
    typedef AXI4_Lite_Sequence_Item#(ADDR_W, DATA_W, ID_W, USER_W) item_t;

    `uvm_component_param_utils(AXI4_Lite_Driver_Slave#(ADDR_W, DATA_W, ID_W, USER_W))

    axi4_cfg #(ADDR_W, DATA_W, ID_W, USER_W) cfg;

    // Memoria associativa: byte indirizzabile
    protected bit [7:0] mem[bit [ADDR_W-1:0]];

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(axi4_cfg#(ADDR_W,DATA_W,ID_W,USER_W))::get(this, "", "cfg", cfg))
          `uvm_fatal("AXI4_SLV", "cfg non trovata in config_db")
    endfunction

    virtual task run_phase(uvm_phase phase);
        if (cfg.s_vif == null)
            `uvm_fatal("AXI4_SLV", "s_vif non impostata")

        // inizializza segnali slave
        cfg.s_vif.awready <= 1'b0;
        cfg.s_vif.wready  <= 1'b0;
        cfg.s_vif.bvalid  <= 1'b0;
        cfg.s_vif.arready <= 1'b0;
        cfg.s_vif.rvalid  <= 1'b0;
        wait (cfg.s_vif.aresetn === 1'b1);
        repeat (1)
            @(posedge cfg.s_vif.aclk);

        // I 5 canali sono indipendenti: li eseguo in parallelo
        fork
            handle_aw_w_b();
            handle_ar_r  ();
        join
    endtask

    // ── Write path: AW → W beats → B ──────────────────────────────────
    task handle_aw_w_b();
        forever begin
            bit [ID_W-1:0]      aw_id;
            bit [ADDR_W-1:0]    aw_addr;
            bit [7:0]           aw_len;
            bit [2:0]           aw_size;
            bit [1:0]           aw_burst;

            // AW handshake
            cfg.s_vif.awready <= 1'b1;
            do
                @(posedge cfg.s_vif.aclk);
            while (!cfg.s_vif.awvalid);
            aw_id    = cfg.s_vif.awid   ;
            aw_addr  = cfg.s_vif.awaddr ;
            aw_len   = cfg.s_vif.awlen  ;
            aw_size  = cfg.s_vif.awsize ;
            aw_burst = cfg.s_vif.awburst;

            cfg.s_vif.awready <= 1'b0;
		    
            // W beats
            for (int i = 0; i <= aw_len; i++) begin
                bit [ADDR_W-1:0] beat_addr;
                int unsigned     bpb = (1 << aw_size);
                // Calcolo indirizzo del beat
                case (aw_burst)
                    2'b00: beat_addr = aw_addr;                       // FIXED
                    2'b01: beat_addr = aw_addr + i*bpb;               // INCR
                    2'b10: begin                                      // WRAP
                        int unsigned wrap_b = (aw_len+1)*bpb;
                        beat_addr = (aw_addr - (aw_addr % wrap_b)) +
                                    ((aw_addr + i*bpb) % wrap_b);
                    end
                    default: beat_addr = aw_addr;
                endcase

                cfg.s_vif.wready <= 1'b1;
                do
                    @(posedge cfg.s_vif.aclk);
                while (!cfg.s_vif.wvalid);

                // Scrivi byte per byte in base a WSTRB
                for (int b = 0; b < STRB_W; b++) begin
                    if (cfg.s_vif.wstrb[b])
                        mem[beat_addr + b] = cfg.s_vif.wdata[b*8 +: 8];
                end
                cfg.s_vif.wready <= 1'b0;
                if (cfg.s_vif.wlast) break;
            end

            // B handshake
            repeat (cfg.b_latency)
                @(posedge cfg.s_vif.aclk);

            cfg.s_vif.bid    <= aw_id;
            cfg.s_vif.bresp  <= AXI_RESP_OKAY;
            cfg.s_vif.bvalid <= 1'b1;
            do
                @(posedge cfg.s_vif.aclk);
            while (!cfg.s_vif.bready);

            cfg.s_vif.bvalid <= 1'b0;
        end
    endtask

    // ── Read path: AR → R beats ───────────────────────────────────────
    task handle_ar_r();
        forever begin
            bit [ID_W-1:0]      ar_id   ;
            bit [ADDR_W-1:0]    ar_addr ;
            bit [7:0]           ar_len  ;
            bit [2:0]           ar_size ;
            bit [1:0]           ar_burst;
            int unsigned        wrap_b  ;
            cfg.s_vif.arready <= 1'b1;
            do
                @(posedge cfg.s_vif.aclk);
            while (!cfg.s_vif.arvalid);
            ar_id    = cfg.s_vif.arid   ;
            ar_addr  = cfg.s_vif.araddr ;
            ar_len   = cfg.s_vif.arlen  ;
            ar_size  = cfg.s_vif.arsize ;
            ar_burst = cfg.s_vif.arburst;

            cfg.s_vif.arready <= 1'b0;

            repeat (cfg.r_latency)
                @(posedge cfg.s_vif.aclk);

            for (int i = 0; i <= ar_len; i++) begin
                bit [ADDR_W-1:0] beat_addr;
                int unsigned     bpb = (1 << ar_size);
                case (ar_burst)
                    2'b00: beat_addr = ar_addr;
                    2'b01: beat_addr = ar_addr + i*bpb;
                    2'b10: begin
                           wrap_b    = (ar_len+1)*bpb;
                           beat_addr = (ar_addr - (ar_addr % wrap_b)) +
                                       ((ar_addr + i*bpb) % wrap_b);
                    end
                    default: beat_addr = ar_addr;
                endcase
		    
                cfg.s_vif.rid   <= ar_id;
                for (int b = 0; b < STRB_W; b++)
                    cfg.s_vif.rdata[b*8 +: 8] <= mem.exists(beat_addr + b) ? mem[beat_addr + b] : 8'h00;
                cfg.s_vif.rresp  <= AXI_RESP_OKAY;
                cfg.s_vif.rlast  <= (i == ar_len);
                cfg.s_vif.rvalid <= 1'b1;
                do
                    @(posedge cfg.s_vif.aclk);
                while (!cfg.s_vif.rready);

                cfg.s_vif.rvalid <= 1'b0;
                cfg.s_vif.rlast  <= 1'b0;
            end
        end
    endtask

    // Accesso alla memoria per preload / dump (utile in test)
    function void mem_write(bit [ADDR_W-1:0] a, bit [7:0] b);
        mem[a] = b;
    endfunction

    function bit [7:0] mem_read(bit [ADDR_W-1:0] a);
        return mem.exists(a) ? mem[a] : 8'h00;
    endfunction

    function void mem_clear();
        mem.delete();
    endfunction

endclass : AXI4_Lite_Driver_Slave
