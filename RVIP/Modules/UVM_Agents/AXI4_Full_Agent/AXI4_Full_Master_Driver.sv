//***************************************************************************
//Project    : My_Project
//Filename   : AXI4_Lite_Driver_Master.sv
//Created by : name_surname
//Revision   : 1.0.0
//**************************************************************************

class AXI4_Lite_Driver_Master #(parameter int ADDR_W = 32,
                                parameter int DATA_W = 64,
                                parameter int ID_W   = 4 ,
                                parameter int USER_W = 1
                              ) extends uvm_driver #(AXI4_Lite_Sequence_Item#(ADDR_W, DATA_W, ID_W, USER_W));

    `uvm_component_param_utils(AXI4_Lite_Driver_Master#(ADDR_W, DATA_W, ID_W, USER_W))

    virtual tb_if vif;

    localparam int STRB_W = DATA_W/8;
    typedef AXI4_Lite_Sequence_Item#(ADDR_W, DATA_W, ID_W, USER_W) item_t;

    Config #(ADDR_W, DATA_W, ID_W, USER_W) cfg;

    function new(string name = "AXI4_Lite_Driver_Master", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(Config#(ADDR_W,DATA_W,ID_W,USER_W))::get(this, "", "cfg", cfg))
            `uvm_fatal("AXI4_DRV", "cfg non trovata in config_db")
    endfunction


    virtual task run_phase(uvm_phase phase);
        if (cfg.m_vif == null)
            `uvm_fatal("AXI4_DRV", "m_vif non impostata")

        idle_drive();
        wait_reset();

        forever begin
            seq_item_port.get_next_item(req);
            if (req.dir == AXI_WRITE) do_write(req);
            else                      do_read (req);
            seq_item_port.item_done();
        end
    endtask

    // Porta tutti i segnali a 0 all'inizio
    task idle_drive();
        cfg.m_vif.awvalid <= 1'b0;
        cfg.m_vif.wvalid  <= 1'b0;
        cfg.m_vif.bready  <= 1'b0;
        cfg.m_vif.arvalid <= 1'b0;
        cfg.m_vif.rready  <= 1'b0;
    endtask

    task wait_reset();
        wait (cfg.m_vif.aresetn === 1'b1);
        repeat (1) 
            @(posedge cfg.m_vif.aclk);
    endtask

     // ── Write: AW e W in parallelo, poi B ─────────────────────────────
     task do_write(item_t tr);
        fork
            drive_aw(tr);
            drive_w (tr);
        join
        wait_b(tr);
     endtask

    task drive_aw(item_t tr);
        cfg.m_vif.awid     <= tr.id      ;
        cfg.m_vif.awaddr   <= tr.addr    ;
        cfg.m_vif.awlen    <= tr.len[7:0];
        cfg.m_vif.awsize   <= tr.size    ;
        cfg.m_vif.awburst  <= tr.burst   ;
        cfg.m_vif.awlock   <= tr.lock    ;
        cfg.m_vif.awcache  <= tr.cache   ;
        cfg.m_vif.awprot   <= tr.prot    ;
        cfg.m_vif.awqos    <= tr.qos     ;
        cfg.m_vif.awregion <= tr.region  ;
        cfg.m_vif.awuser   <= tr.user    ;
        cfg.m_vif.awvalid  <= 1'b1       ;
        do
            @(posedge cfg.m_vif.aclk);
		while (!cfg.m_vif.awready);

        cfg.m_vif.awvalid  <= 1'b0;
    endtask

    task drive_w(item_t tr);
        int unsigned n = tr.beats();

        for (int i = 0; i < n; i++) begin
            cfg.m_vif.wdata  <= tr.data[i];
            cfg.m_vif.wstrb  <= tr.strb[i];
            cfg.m_vif.wlast  <= (i == n-1);
            cfg.m_vif.wuser  <= tr.user;
            cfg.m_vif.wvalid <= 1'b1;
            do
                @(posedge cfg.m_vif.aclk);
            while (!cfg.m_vif.wready);
            cfg.m_vif.wvalid <= 1'b0;
            cfg.m_vif.wlast  <= 1'b0;
        end
    endtask

    task wait_b(item_t tr);
        cfg.m_vif.bready <= 1'b1;
        do
            @(posedge cfg.m_vif.aclk);
        while (!cfg.m_vif.bvalid);

        cfg.m_vif.bready <= 1'b0;
        tr.resp = new[1];
        tr.resp[0] = axi4_resp_e'(cfg.m_vif.bresp);
    endtask

    // ── Read: AR, poi colleziona R fino a RLAST ───────────────────────
    task do_read(item_t tr);
        drive_ar (tr);
        collect_r(tr);
    endtask

    task drive_ar(item_t tr);
        cfg.m_vif.arid     <= tr.id;
        cfg.m_vif.araddr   <= tr.addr;
        cfg.m_vif.arlen    <= tr.len[7:0];
        cfg.m_vif.arsize   <= tr.size;
        cfg.m_vif.arburst  <= tr.burst;
        cfg.m_vif.arlock   <= tr.lock;
        cfg.m_vif.arcache  <= tr.cache;
        cfg.m_vif.arprot   <= tr.prot;
        cfg.m_vif.arqos    <= tr.qos;
        cfg.m_vif.arregion <= tr.region;
        cfg.m_vif.aruser   <= tr.user;
        cfg.m_vif.arvalid  <= 1'b1;
        do
            @(posedge cfg.m_vif.aclk);
        while (!cfg.m_vif.arready);

        cfg.m_vif.arvalid  <= 1'b0;
    endtask

    task collect_r(item_t tr);
        int unsigned n = tr.beats();
        tr.data = new[n];
        tr.resp = new[n];
        cfg.m_vif.rready <= 1'b1;
        for (int i = 0; i < n; i++) begin
            do
                @(posedge cfg.m_vif.aclk);
            while (!cfg.m_vif.rvalid);
            tr.data[i] = cfg.m_vif.rdata;
            tr.resp[i] = axi4_resp_e'(cfg.m_vif.rresp);
        end
        cfg.m_vif.rready <= 1'b0;
    endtask

endclass : AXI4_Lite_Driver_Master
