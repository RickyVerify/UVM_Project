//***************************************************************************
//Project    : My_Project
//Filename   : AXI4_Lite_Tasks.sv
//Created by : name_surname
//Revision   : 1.0.0
//**************************************************************************

class AXI4_Lite_Tasks #( parameter int ADDR_W = 32,
                         parameter int DATA_W = 64,
                         parameter int ID_W   = 4,
                         parameter int USER_W = 1
                       ) extends uvm_sequence #(AXI4_Lite_Sequence_Item#(ADDR_W, DATA_W, ID_W, USER_W));

    `uvm_object_param_utils(AXI4_Lite_Tasks#(ADDR_W, DATA_W, ID_W, USER_W))
    `uvm_declare_p_sequencer(uvm_sequencer#(item_t))

    localparam int STRB_W = DATA_W/8;

    function new(string name = "AXI4_Lite_Tasks");
        super.new(name);
    endfunction

    typedef AXI4_Lite_Sequence_Item#(ADDR_W, DATA_W, ID_W, USER_W) item_t;

    // ── Task helper ────────────────────────────────────────────────────

    // Scrittura di un singolo burst; data[] è della dimensione dei beat
    task automatic write_burst(bit [ADDR_W-1:0] a                        ,
                               bit [DATA_W-1:0] payload[]                ,
                               bit [ID_W-1:0]   id       = '0            ,
                               axi4_burst_e     b        = AXI_BURST_INCR,
                               int unsigned     bpb      = DATA_W/8      ,   // bytes per beat (size=log2)
                               bit [3:0]        cache    = 4'h0          ,
                               bit [2:0]        prot     = 3'h0
                             );

        item_t tr = item_t::type_id::create("wr_tr");

        if (payload.size() == 0) begin
            `uvm_error("AXI4_SEQ", "write_burst: payload vuoto")
            return;
        end

        start_item(tr);
            if (!tr.randomize() with {dir   == AXI_WRITE;
                                      addr  == a;
                                      len   == payload.size() - 1;
                                      id    == id;
                                      burst == b;
                                      size  == $clog2(bpb);
                                      cache == cache;
                                      prot  == prot;
                }) `uvm_fatal("AXI4_SEQ", "randomize write failed")

            tr.data = payload;

            foreach (tr.strb[i])
                tr.strb[i] = '1;

        finish_item(tr);
    endtask

    // Lettura di un burst; ritorna i dati
    task automatic read_burst(       bit [ADDR_W-1:0] a,
                                     int unsigned     n_beats,
                              output bit [DATA_W-1:0] rdata[],
                                     bit [ID_W-1:0]   id       = '0,
                                     axi4_burst_e     b        = AXI_BURST_INCR,
                                     int unsigned     bpb      = DATA_W/8
                             );

        item_t tr = item_t::type_id::create("rd_tr");

        start_item(tr);
            if (!tr.randomize() with {dir   == AXI_READ;
                                      addr  == a;
                                      len   == n_beats - 1;
                                      id    == id;
                                      burst == b;
                                      size  == $clog2(bpb);
               }) `uvm_fatal("AXI4_SEQ", "randomize read failed")
        finish_item(tr);

        rdata = tr.data;   // il driver deve restituire i dati letti in tr.data
    endtask

    // Scrittura di pattern incrementale
    task automatic write_incr_pattern(bit [ADDR_W-1:0] a,
                                      int unsigned     n_beats,
                                      bit [ID_W-1:0]   id = '0
                                  );
        bit [DATA_W-1:0] payload[];

        payload = new[n_beats];

        foreach (payload[i])
            payload[i] = DATA_W'(a + i*DATA_W/8);

        write_burst(a, payload, id);
    endtask

    // Legge e verifica pattern incrementale (utile in test semplici)
    task automatic read_check_incr(bit [ADDR_W-1:0] a,
                                   int unsigned     n_beats,
                                   bit [ID_W-1:0]   id = '0
                               );
        bit [DATA_W-1:0] rdata[];
        bit [DATA_W-1:0] exp;

        read_burst(a, n_beats, rdata, id);

        foreach (rdata[i]) begin
            [DATA_W-1:0] exp = DATA_W'(a + i*DATA_W/8);

            if (rdata[i] !== exp)
                `uvm_error("AXI4_SEQ",
                $sformatf("READ mismatch @beat %0d: exp %0h got %0h", i, exp, rdata[i]))
        end
    endtask

endclass

