//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_M0_Tasks.sv
//Created by   : name_surname
//Description  : Sequenza base con task riutilizzabili (write/read burst)
//Revision     : 1.0.0
//**************************************************************************

class AXI4_M0_Tasks extends uvm_sequence #(AXI4_M0_Sequence_Item);
    `uvm_object_utils(AXI4_M0_Tasks)

    localparam int ADDR_W = AXI4_M0_ADDR_W;
    localparam int DATA_W = AXI4_M0_DATA_W;
    localparam int ID_W   = AXI4_M0_ID_W;
    localparam int STRB_W = AXI4_M0_STRB_W;

    typedef AXI4_M0_Sequence_Item item_t;

    int unsigned     num_transactions = 10;
    bit [ADDR_W-1:0] addr_base        = '0;      // finestra di indirizzi usata dalle sequenze
    int unsigned     addr_range       = 'h1000;
    int unsigned     errors           = 0;

    function new(string name = "AXI4_M0_Tasks");
        super.new(name);
    endfunction

    // Indirizzo casuale allineato al bus dentro la finestra
    function bit [ADDR_W-1:0] rand_addr(int unsigned align = STRB_W);
        return addr_base + ($urandom_range(0, (addr_range / align) - 1) * align);
    endfunction

    // ── Scrittura di un burst: payload[] ha un elemento per beat ─────────
    task write_burst(input  bit [ADDR_W-1:0] a,
                     input  bit [DATA_W-1:0] payload[],
                     output axi4_resp_e      resp,
                     input  bit [ID_W-1:0]   tid = '0,
                     input  axi4_burst_e     b   = AXI_BURST_INCR,
                     input  int              sz  = -1);
        item_t       tr = item_t::type_id::create("wr_tr");
        int unsigned nb = payload.size();

        if (nb == 0 || nb > 256)
            `uvm_fatal("AXI4_M0_SEQ", $sformatf("write_burst: numero di beat non valido (%0d)", nb))

        start_item(tr);
        if (!tr.randomize() with { dir   == AXI_WRITE;
                                   addr  == local::a;
                                   len   == local::nb - 1;
                                   id    == local::tid;
                                   burst == local::b;
                                   (local::sz <  0) -> (size == $clog2(STRB_W));
                                   (local::sz >= 0) -> (size == local::sz); })
            `uvm_fatal("AXI4_M0_SEQ", "randomize write fallita (verificare 4KB/WRAP/size)")
        foreach (payload[i]) tr.wdata[i] = payload[i];
        finish_item(tr);
        wait (tr.completed);
        resp = tr.bresp;
    endtask

    // ── Lettura di un burst di nb beat ───────────────────────────────────
    task read_burst(input  bit [ADDR_W-1:0] a,
                    input  int unsigned     nb,
                    output bit [DATA_W-1:0] data[],
                    output axi4_resp_e      resp[],
                    input  bit [ID_W-1:0]   tid = '0,
                    input  axi4_burst_e     b   = AXI_BURST_INCR,
                    input  int              sz  = -1);
        item_t tr = item_t::type_id::create("rd_tr");

        start_item(tr);
        if (!tr.randomize() with { dir   == AXI_READ;
                                   addr  == local::a;
                                   len   == local::nb - 1;
                                   id    == local::tid;
                                   burst == local::b;
                                   (local::sz <  0) -> (size == $clog2(STRB_W));
                                   (local::sz >= 0) -> (size == local::sz); })
            `uvm_fatal("AXI4_M0_SEQ", "randomize read fallita (verificare 4KB/WRAP/size)")
        finish_item(tr);
        wait (tr.completed);
        data = tr.rdata;
        resp = tr.rresp;
    endtask

    task write_single(input bit [ADDR_W-1:0] a, input bit [DATA_W-1:0] d, output axi4_resp_e resp, input bit [ID_W-1:0] tid = '0);
        bit [DATA_W-1:0] payload[] = new[1];
        payload[0] = d;
        write_burst(a, payload, resp, tid);
    endtask

    task read_single(input bit [ADDR_W-1:0] a, output bit [DATA_W-1:0] d, output axi4_resp_e resp, input bit [ID_W-1:0] tid = '0);
        bit [DATA_W-1:0] data[];
        axi4_resp_e      rsp[];
        read_burst(a, 1, data, rsp, tid);
        d    = data[0];
        resp = rsp[0];
    endtask

    function bit [DATA_W-1:0] rand_data();
        bit [DATA_W-1:0] d;
        for (int i = 0; i < DATA_W; i += 32) d[i +: 32] = $urandom();
        return d;
    endfunction

endclass : AXI4_M0_Tasks
