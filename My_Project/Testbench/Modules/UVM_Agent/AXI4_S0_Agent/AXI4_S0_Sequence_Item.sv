//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_S0_Sequence_Item.sv
//Created by   : name_surname
//Description  : Transazione AXI4 di lettura o scrittura
//Revision     : 1.0.0
//**************************************************************************

class AXI4_S0_Sequence_Item extends uvm_sequence_item;
    `uvm_object_utils(AXI4_S0_Sequence_Item)

    localparam int ADDR_W = AXI4_S0_ADDR_W;
    localparam int DATA_W = AXI4_S0_DATA_W;
    localparam int ID_W   = AXI4_S0_ID_W;
    localparam int USER_W = AXI4_S0_USER_W;
    localparam int STRB_W = AXI4_S0_STRB_W;

// ┌─────────────────────────────────────────────────────────────────────┐
// │ AXI4 ADDRESS AND CONTROL                                            │
// └─────────────────────────────────────────────────────────────────────┘
    rand axi4_dir_e       dir    ; // Read or Write
    rand bit [ID_W-1:0]   id     ; // Outstanding transaction
    rand bit [ADDR_W-1:0] addr   ;
    rand bit [7:0]        len    ; // 0..255 -> beats = len+1
    rand bit [2:0]        size   ; // bytes per beat = 2^size
    rand axi4_burst_e     burst  ;
    rand bit              lock   ;
    rand bit [3:0]        cache  ;
    rand bit [2:0]        prot   ;
    rand bit [3:0]        qos    ;
    rand bit [3:0]        region ;
    rand bit [USER_W-1:0] user   ;

    // ── Dati di scrittura ─────────────────────────────────────────────
    rand bit [DATA_W-1:0] wdata[];
         bit [STRB_W-1:0] wstrb[];
         bit              full_strb = 1'b1; // 0 = strobe casuali dentro le lane valide

    // ── Risposte (riempite da driver/monitor) ─────────────────────────
         axi4_resp_e      bresp  ;
         bit [DATA_W-1:0] rdata[];
         axi4_resp_e      rresp[];

    // ── Stato interno (non parte della transazione) ───────────────────
         bit              completed;
         int unsigned     rbeat;

    function new(string name = "AXI4_S0_Sequence_Item");
        super.new(name);
    endfunction

// ┌─────────────────────────────────────────────────────────────────────┐
// │ CONSTRAINTS                                                         │
// └─────────────────────────────────────────────────────────────────────┘
    constraint c_size     { size <= $clog2(STRB_W); }
    constraint c_burst    { burst inside {AXI_BURST_FIXED, AXI_BURST_INCR, AXI_BURST_WRAP}; }
    constraint c_wrap     { (burst == AXI_BURST_WRAP) -> (len inside {1, 3, 7, 15});
                            (burst == AXI_BURST_WRAP) -> ((addr & ((1 << size) - 1)) == 0); }
    constraint c_fixed    { (burst == AXI_BURST_FIXED) -> (len < 16); }
    constraint c_4k       { (burst == AXI_BURST_INCR) -> ((int'(addr[11:0]) + ((int'(len) + 1) << size)) <= 4096); }
    constraint c_len_soft { soft len <= 15; }
    constraint c_lock     { lock == 1'b0; }   // estendibile per exclusive access
    constraint c_defaults { soft cache == 4'h0; soft prot == 3'h0; soft qos == 4'h0; soft region == 4'h0; }
    constraint c_user     { user == '0; }
    constraint c_wdata    { wdata.size() == ((dir == AXI_WRITE) ? (int'(len) + 1) : 0); }

    // ── Helpers ────────────────────────────────────────────────────────
    function int unsigned beats();
        return int'(len) + 1;
    endfunction

    function int unsigned bytes_per_beat();
        return (1 << size);
    endfunction

    // Indirizzo dell'i-esimo beat secondo AxBURST (AXI4 spec A3.4)
    static function bit [ADDR_W-1:0] calc_beat_addr(bit [ADDR_W-1:0] a, bit [7:0] l, bit [2:0] s, bit [1:0] b, int unsigned i);
        bit [ADDR_W-1:0] bpb     = (1 << s);
        bit [ADDR_W-1:0] aligned = (a / bpb) * bpb;
        bit [ADDR_W-1:0] wrap_sz = bpb * (l + 1);
        bit [ADDR_W-1:0] lower   = (a / wrap_sz) * wrap_sz;
        bit [ADDR_W-1:0] nxt;
        case (b)
            2'b00:   return a;                                  // FIXED
            2'b01:   return (i == 0) ? a : aligned + i * bpb;   // INCR
            2'b10: begin                                        // WRAP
                nxt = a + i * bpb;
                if (nxt >= lower + wrap_sz) nxt = nxt - wrap_sz;
                return nxt;
            end
            default: return a;
        endcase
    endfunction

    function bit [ADDR_W-1:0] beat_addr(int unsigned i);
        return calc_beat_addr(addr, len, size, burst, i);
    endfunction

    // Byte lane attive per il beat i (trasferimenti stretti/non allineati)
    function bit [STRB_W-1:0] lane_mask(int unsigned i);
        bit [ADDR_W-1:0] a   = beat_addr(i);
        int unsigned     bpb = bytes_per_beat();
        int unsigned     lo  = a % STRB_W;
        int unsigned     hi  = (((a / bpb) * bpb) % STRB_W) + bpb - 1;
        lane_mask = '0;
        for (int b = lo; b <= hi && b < STRB_W; b++)
            lane_mask[b] = 1'b1;
    endfunction

    function void post_randomize();
        wstrb = new[wdata.size()];
        foreach (wstrb[i]) begin
            wstrb[i] = lane_mask(i);
            if (!full_strb) wstrb[i] &= STRB_W'($urandom());
        end
    endfunction

    function string convert2string();
        string s;
        s = $sformatf("%s id=%0h addr=%0h len=%0d size=%0d burst=%s beats=%0d",
                      dir.name(), id, addr, len, size, burst.name(), beats());
        if (dir == AXI_WRITE) s = {s, $sformatf(" bresp=%s", bresp.name())};
        else if (rresp.size() > 0) s = {s, $sformatf(" rresp[0]=%s", rresp[0].name())};
        return s;
    endfunction

endclass : AXI4_S0_Sequence_Item
