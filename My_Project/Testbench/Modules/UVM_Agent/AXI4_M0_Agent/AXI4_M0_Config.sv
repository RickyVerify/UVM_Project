//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_M0_Config.sv
//Created by   : name_surname
//Description  : Configurazione dell'agente AXI4_M0
//Revision     : 1.0.0
//**************************************************************************

class AXI4_M0_Config extends uvm_object;
    `uvm_object_utils(AXI4_M0_Config)

    localparam int ADDR_W = AXI4_M0_ADDR_W;

    AXI4_M0_vif_t vif;

    uvm_active_passive_enum is_active       = UVM_ACTIVE;
    axi4_role_e             role            = AXI_MASTER;
    int unsigned            max_outstanding = 4;   // transazioni in parallelo
    bit                     ready_random    = 1;   // backpressure / wait state casuali
    int unsigned            ready_max_delay = 3;
    int unsigned            b_latency       = 2;   // (Slave) cicli prima di BVALID
    int unsigned            r_latency       = 2;   // (Slave) cicli prima del primo RVALID
    bit                     out_of_order    = 1;   // (Slave) risposte fuori ordine tra ID diversi
    bit                     enable_coverage = 1;

    // ── Regioni di errore (Slave): risposta SLVERR/DECERR su un range ──
    typedef struct {
        bit [ADDR_W-1:0] lo;
        bit [ADDR_W-1:0] hi;
        axi4_resp_e      resp;
    } err_region_t;

    err_region_t err_regions[$];

    function new(string name = "AXI4_M0_Config");
        super.new(name);
    endfunction

    function void add_error_region(bit [ADDR_W-1:0] lo, bit [ADDR_W-1:0] hi, axi4_resp_e resp = AXI_RESP_SLVERR);
        err_region_t r;
        r.lo = lo; r.hi = hi; r.resp = resp;
        err_regions.push_back(r);
    endfunction

    function axi4_resp_e resp_for(bit [ADDR_W-1:0] addr);
        foreach (err_regions[i])
            if (addr >= err_regions[i].lo && addr <= err_regions[i].hi)
                return err_regions[i].resp;
        return AXI_RESP_OKAY;
    endfunction

endclass : AXI4_M0_Config
