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

    //-----------------------------------------------------------------------
    // CONFIGURAZIONE GENERALE
    //-----------------------------------------------------------------------
    AXI4_M0_vif_t vif;

    uvm_active_passive_enum is_active       = UVM_ACTIVE;
    axi4_role_e             role            = AXI_MASTER;

    //-----------------------------------------------------------------------
    // CONFIGURAZIONE TRANSAZIONI PER IL DRIVER
    //-----------------------------------------------------------------------
    int unsigned            max_outstanding = 4;   // transazioni in parallelo
    bit                     ready_random    = 1;   // Abilita ritardi casuali tra gli handshake (READY, VALID)
    int unsigned            ready_max_delay = 3;   // Ritardo massimo in cicli

    //-----------------------------------------------------------------------
    // CONFIGURAZIONE SLAVE
    //-----------------------------------------------------------------------
    int unsigned            b_latency       = 2;   // (Slave) cicli prima di BVALID
    int unsigned            r_latency       = 2;   // (Slave) cicli prima del primo RVALID
    bit                     out_of_order    = 1;   // (Slave) risposte fuori ordine tra ID diversi

    //-----------------------------------------------------------------------
    // COVERAGE
    //-----------------------------------------------------------------------
    bit                     enable_coverage = 1;

    //-----------------------------------------------------------------------
    // REGIONI DI ERRORE
    //-----------------------------------------------------------------------
    // Intervalli di indirizzi che restituiscono SLVERR o DECERR (ovvero di errore)
    // i.e.: lo   = 0x1000
    //       hi   = 0x1FFF
    //       resp = AXI_RESP_SLVERR
    typedef struct {bit [ADDR_W-1:0] lo  ; // Indirizzo iniziale della regione
                    bit [ADDR_W-1:0] hi  ; // Indirizzo finale della regione
                    axi4_resp_e      resp;
    } err_region_t;
    err_region_t err_regions[$];

    function new(string name = "AXI4_M0_Config");
        super.new(name);
    endfunction

    //-----------------------------------------------------------------------
    // AGGIUNTA REGIONE DI ERRORE
    //-----------------------------------------------------------------------
    // i.e.: cfg.add_error_region('h1000, 'h1FFF, AXI_RESP_SLVERR);
    //       cfg.add_error_region('h3000, 'h3FFF, AXI_RESP_DECERR);
    function void add_error_region(bit [ADDR_W-1:0] lo,
                                   bit [ADDR_W-1:0] hi,
                                   axi4_resp_e resp = AXI_RESP_SLVERR
                                   );
        err_region_t region;

        region.lo   = lo  ;
        region.hi   = hi  ;
        region.resp = resp;

        err_regions.push_back(region);
    endfunction

    //-----------------------------------------------------------------------
    // RICERCA RISPOSTA PER INDIRIZZO
    //-----------------------------------------------------------------------
    // i.e.: resp = cfg.resp_for('h1500);
    function axi4_resp_e resp_for(bit [ADDR_W-1:0] addr);

        foreach (err_regions[i]) begin
            if (addr >= err_regions[i].lo && addr <= err_regions[i].hi) begin
                return err_regions[i].resp;
            end
        end

        return AXI_RESP_OKAY;
    endfunction

endclass : AXI4_M0_Config
