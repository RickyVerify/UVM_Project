// ┌─────────────────────────────────────────────────────────────────────────┐
// │                              RVIP v1.0                                  │
// ├─────────────────────────────────────────────────────────────────────────┤
// │ Protocol     : AXI4 Full                                                │
// │ Component    : Sequence Item                                            │
// │ Filename     : AXI4_Full_Sequence_Item.sv                               │
// │ Created by   : name_surname                                             │
// │ Revision     : 1.0.0                                                    │
// ├─────────────────────────────────────────────────────────────────────────┤
// │ Parametric representation of an AXI4 read or write transaction.         │
// └─────────────────────────────────────────────────────────────────────────┘

class AXI4_Full_Sequence_Item #(parameter int ADDR_W = 32,
                                parameter int DATA_W = 64,
                                parameter int ID_W   = 4 ,
                                parameter int USER_W = 1
                               ) extends uvm_sequence_item;

    `uvm_object_param_utils(AXI4_Full_Sequence_Item#(ADDR_W, DATA_W, ID_W, USER_W))

    localparam int STRB_W = DATA_W/8;

// ┌─────────────────────────────────────────────────────────────────────┐
// │ AXI4 ADDRESS AND CONTROL                                            │
// └─────────────────────────────────────────────────────────────────────┘
    rand axi4_dir_e       dir    ; // Read or Write
    rand bit [ID_W-1:0]   id     ; // Outstanding transaction
    rand bit [ADDR_W-1:0] addr   ;
    rand bit [7:0]        len    ; // 0..255 -> beats = len+1
    rand bit [2:0]        size   ; // 0..7   -> bytes per beat = 2^size
    rand axi4_burst_e     burst  ;
    rand bit              lock   ;
    rand bit [3:0]        cache  ;
    rand bit [2:0]        prot   ;
    rand bit [3:0]        qos    ;
    rand bit [3:0]        region ;
    rand bit [USER_W-1:0] user   ;

    rand bit [DATA_W-1:0] wdata[];
    rand bit [STRB_W-1:0] wstrb[];

    rand axi4_resp_e      bresp  ;

    rand bit [DATA_W-1:0] rdata[];
    rand axi4_resp_e      rresp[];

    function new(string name = "AXI4_Full_Sequence_Item");
        super.new(name);
    endfunction

// ┌─────────────────────────────────────────────────────────────────────┐
// │ BASIC CONSTRAINTS                                                   │
// └─────────────────────────────────────────────────────────────────────┘

    constraint c_size {
        size <= $clog2(STRB_W);
    }

    constraint c_burst {
        burst inside {AXI_BURST_FIXED, AXI_BURST_INCR, AXI_BURST_WRAP};
    }

    constraint c_wrap {
        if (burst == AXI_BURST_WRAP)
            (len+1) inside {2, 4, 8, 16};
    }

    constraint c_lock {
        lock == 1'b0;   // estendibile per exclusive access
    }

    // ── Helpers ────────────────────────────────────────────────────────
    function int unsigned beats();
        return len + 1;
    endfunction

    function int unsigned bytes_per_beat();
        return (1 << size);
    endfunction

    // Indirizzo dell'i-esimo beat secondo AxBURST
    function bit [ADDR_W-1:0] beat_addr(int unsigned beat_idx);
        int unsigned bpb = bytes_per_beat();
        int unsigned wrap_boundary = (len + 1) * bpb;
        case (burst)
            AXI_BURST_FIXED: return addr;
            AXI_BURST_INCR:  return addr + beat_idx * bpb;
            AXI_BURST_WRAP:  return (addr - (addr % wrap_boundary)) +
                                    ((addr + beat_idx * bpb) % wrap_boundary);
            default:         return addr;
        endcase
    endfunction

    // Assicura dimensioni coerenti dopo randomize()
    function void post_randomize();
        if (data.size() != beats()) begin
            data = new[beats()];
            strb = new[beats()];
        end
        foreach (data[i]) begin
            if (strb[i] === 'x || strb[i] == '0) strb[i] = {STRB_W{1'b1}};
        end
        if (resp.size() != beats()) resp = new[beats()];
    endfunction

    function string convert2string();
        string s;
        s = $sformatf("%s id=%0h addr=%0h len=%0d size=%0d burst=%s beats=%0d",
                      dir.name(), id, addr, len, size, burst.name(), beats());
        return s;
    endfunction

endclass : AXI4_Full_Sequence_Item
