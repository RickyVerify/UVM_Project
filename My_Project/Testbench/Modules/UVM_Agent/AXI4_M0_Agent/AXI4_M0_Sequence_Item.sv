//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_M0_Sequence_Item.sv
//Created by   : name_surname
//Description  : Transazione AXI4 di lettura o scrittura
//Revision     : 1.0.0
//**************************************************************************

class AXI4_M0_Sequence_Item extends uvm_sequence_item;
    `uvm_object_utils(AXI4_M0_Sequence_Item)

    localparam int ADDR_W = AXI4_M0_ADDR_W; // i.e. 32   bit
    localparam int DATA_W = AXI4_M0_DATA_W; // i.e. 64   bit
    localparam int ID_W   = AXI4_M0_ID_W  ; // i.e. 4    bit
    localparam int USER_W = AXI4_M0_USER_W; // i.e. 1    bit
    localparam int STRB_W = AXI4_M0_STRB_W; // i.e. 64/8 bit

    //-----------------------------------------------------------------------
    // CAMPI DI INDIRIZZO E CONTROLLO (canali AW per write, AR per read)
    // "rand" = il valore può essere scelto a caso da randomize()
    //-----------------------------------------------------------------------
    rand axi4_dir_e       dir    ; // lettura o scrittura
    rand bit [ID_W-1:0]   id     ; // identificatore: serve a tenere più transazioni in volo
    rand bit [ADDR_W-1:0] addr   ; // indirizzo del PRIMO beat
    rand bit [7:0]        len    ; // numero di beat meno uno: beat = len + 1 (da 1 a 256)
    rand bit [2:0]        size   ; // byte per beat = 2^size (0->1, 1->2, 2->4, 3->8 byte...)
    rand axi4_burst_e     burst  ; // FIXED / INCR / WRAP (2'b11 è riservato)
    rand bit              lock   ; // 0 = accesso normale, 1 = accesso "exclusive" (lettura+scrittura atomica)
    rand bit [3:0]        cache  ; // attributi di memoria (bufferizzabile, cacheable...); 0 = nessuno
    rand bit [2:0]        prot   ; // protezione: bit0 privilegiato, bit1 non-secure, bit2 istruzione
    rand bit [3:0]        qos    ; // priorità della transazione (Quality of Service); 0 = nessuna
    rand bit [3:0]        region ; // "regione" logica dello slave (uno slave può averne più di una); 0 = default
    rand bit [USER_W-1:0] user   ; // segnale libero definito dall'utente: la specifica non gli dà significato

    //-----------------------------------------------------------------------
    // DATI DI SCRITTURA (canale W)
    //-----------------------------------------------------------------------
    rand bit [DATA_W-1:0] wdata[];          // un dato per ogni beat
         bit [STRB_W-1:0] wstrb[];          // un bit per ogni byte: 1 = quel byte va scritto (calcolato da post_randomize)
         bit              full_strb = 1'b1; // 1 = scrive tutti i byte validi; 0 = sceglie a caso quali scrivere


    //-----------------------------------------------------------------------
    // RISPOSTE (le riempie il driver o il monitor, non vengono randomizzate)
    //-----------------------------------------------------------------------
         axi4_resp_e      bresp  ;          // risposta di una scrittura (canale B)
         bit [DATA_W-1:0] rdata[];          // dati letti, uno per beat (canale R)
         axi4_resp_e      rresp[];          // risposta di ogni beat di lettura

    //-----------------------------------------------------------------------
    // STATO INTERNO (non fa parte del protocollo AXI, serve al driver)
    //-----------------------------------------------------------------------
         bit              completed;        // il driver lo mette a 1 quando la transazione è finita
         int unsigned     rbeat;            // quanti beat di lettura sono già arrivati

    function new(string name = "AXI4_M0_Sequence_Item");
        super.new(name);
    endfunction

    //-----------------------------------------------------------------------
    // CONSTRAINTS: regole che randomize() deve rispettare
    //-----------------------------------------------------------------------
    // Non si può trasferire più di quanto è largo il bus
    // Esempio: data a 64bit/8 -> 8byte
    //          2^size = 8byte -> size = log8 = 3
    constraint c_size { size <= $clog2(DATA_W/8); }

    // Esclude il valore riservato 2'b11
    constraint c_burst { burst inside {AXI_BURST_FIXED, AXI_BURST_INCR, AXI_BURST_WRAP}; }

    // WRAP: la lunghezza può essere solo 2, 4, 8 o 16 beat (cioè len = 1, 3, 7, 15)
    // Inoltre l'indirizzo di partenza deve essere multiplo della dimensione del beat
    // (es. beat da 4 byte -> l'indirizzo deve finire per 0x0, 0x4, 0x8, 0xC)
    constraint c_wrap_len {
        if (burst == AXI_BURST_WRAP) {
            len inside {1, 3, 7, 15};
            addr % (2 ** size) == 0;
        }
    }

    // FIXED: al massimo 16 beat
    constraint c_fixed {
        if (burst == AXI_BURST_FIXED) {
            len < 16;
        }
    }

    // INCR: un burst non può attraversare un confine di 4 KB (4096 byte).
    //
    // Esempio:
    // addr = 0xFF2, size = 2 (4 byte/beat), len = 2 (3 beat)
    //
    // 1. addr[11:0] = 0xFF2 = 4082 (posizione nella pagina da 4 KB)
    // 2. (4082 / 4) * 4 = 4080 = 0xFF0 (indirizzo allineato)
    // 3. (2 + 1) * 4 = 12 byte (dimensione complessiva del burst)
    // 4. 4080 + 12 = 4092 <= 4096 (burst valido)
    //
    // Il burst utilizza i byte da 0xFF2 a 0xFFB, senza attraversare 0x1000.
    constraint c_4k {
        if (burst == AXI_BURST_INCR) {
            ((addr[11:0] / (2 ** size)) * (2 ** size))
            + ((len + 1) * (2 ** size)) <= 4096;
        }
    }

    // "soft" = vincolo DEBOLE, cioè una preferenza.
    // Un vincolo normale (hard) va sempre rispettato, altrimenti randomize() fallisce.
    // Un vincolo soft vale solo se nessun altro vincolo lo contraddice.
    // Esempio: di default i burst sono corti (len <= 15), ma una sequenza può scrivere
    // randomize() with { len == 200; } senza errori. Se fosse hard darebbe errore.
    constraint c_len_soft { soft len <= 15; }

    // Niente accessi exclusive (per ora sempre accesso normale)
    constraint c_lock { lock == 1'b0; }

    // Attributi opzionali tenuti a zero di default (soft: un test li può cambiare)
    constraint c_defaults {
        soft cache  == 4'h0;
        soft prot   == 3'h0;
        soft qos    == 4'h0;
        soft region == 4'h0;
    }

    // Segnali user non usati
    constraint c_user { user == '0; }

    // I dati servono solo nelle scritture: un dato per beat.
    // Nelle letture l'array wdata resta vuoto.
    constraint c_wdata {
        if (dir == AXI_WRITE) {
            wdata.size() == len + 1;
        }
        else {
            wdata.size() == 0;
        }
    }

    //-----------------------------------------------------------------------
    // FUNZIONI DI SUPPORTO
    //-----------------------------------------------------------------------

    // Numero di beat del burst (usato dal Driver)
    function int unsigned beats();
        return len + 1;
    endfunction

    // Byte trasferiti in ogni beat: 2 elevato a size (size=2 -> 4 byte)
    function int unsigned bytes_per_beat();
        return 2 ** size;
    endfunction

    // Calcola l'indirizzo del beat numero "beat_index" (0 = primo beat).
    // è "static": si può chiamare senza avere un oggetto, per questo la usa anche lo slave.
    // (che ha solo i campi della richiesta e non un'intera Sequence_Item).
    // Per questo motivo riceve anche burst_size: non può leggere il campo "size" dell'oggetto.
    // Regole prese dalla specifica AXI4 (paragrafo A3.4).
    static function bit [ADDR_W-1:0] calc_beat_addr(bit [ADDR_W-1:0] start_addr,   // indirizzo del primo beat (AxADDR)
                                                    bit [7:0]        burst_len,    // lunghezza del burst (AxLEN)
                                                    bit [2:0]        burst_size,   // dimensione del beat (AxSIZE)
                                                    axi4_burst_e     burst_type,   // FIXED / INCR / WRAP
                                                    int unsigned     beat_index    // quale beat vogliamo
                                                    );
        bit [ADDR_W-1:0] bytes_in_beat;      // byte in un beat: 2^burst_size
        bit [ADDR_W-1:0] aligned_addr;       // start_addr arrotondato per difetto a multiplo di bytes_in_beat
        bit [ADDR_W-1:0] wrap_total_bytes;   // ampiezza della finestra del WRAP
        bit [ADDR_W-1:0] wrap_low_addr;      // inizio della finestra del WRAP
        bit [ADDR_W-1:0] beat_address;       // risultato

        bytes_in_beat = 2 ** burst_size;

        // FIXED  (0x2000, 4 beat)  : 0x2000  0x2000  0x2000  0x2000  <- costante, niente da allineare
        // INCR   (0x1002, 4 beat)  : 0x1002  0x1004  0x1008  0x100C  <- beat 0 non allineato, poi allineati
        // WRAP   (0x1028, 4 beat)  : 0x1028  0x102C  0x1020  0x1024  <- come INCR, ma riavvolge nella finestra
        case (burst_type)
            // FIXED: l'indirizzo non cambia mai
            AXI_BURST_FIXED: begin
                beat_address = start_addr;
            end

            // INCR: il primo beat usa l'indirizzo dato (anche se non allineato: i.e. 0x1002 lane 2-3 (byte 0x1002, 0x1003) -> trasferisce 2 byte validi.)
            // i successivi usano indirizzi allineati che crescono di bytes_in_beat (byte per beat)
            AXI_BURST_INCR: begin
                if (beat_index == 0) begin
                    beat_address = start_addr;
                end
                else begin
                    aligned_addr = (start_addr / bytes_in_beat) * bytes_in_beat;   // i.e. (0x1002/4)*4 = 0x1000 dato allineato
                    beat_address = aligned_addr + (beat_index * bytes_in_beat);    // 0x1000, 0x1004, ...
                end
            end

            // WRAP: l'indirizzo cresce come in INCR, ma quando esce dalla finestra
            // [wrap_low_addr, wrap_low_addr + wrap_total_bytes) riparte dall'inizio.
            // Esempio: 4 beat da 4 byte, start 0x28 -> finestra 0x20..0x2F
            //          indirizzi: 0x28, 0x2C, 0x20, 0x24
            AXI_BURST_WRAP: begin
                wrap_total_bytes = bytes_in_beat * (burst_len + 1);                    // Byte totali: byte per beat * numero di beat
                wrap_low_addr    = (start_addr / wrap_total_bytes) * wrap_total_bytes; // allineo
                beat_address     = start_addr + (beat_index * bytes_in_beat);          // address corrente
                // Se l'indirizzo corrente supera l'indirizzo massimo, l'indirizzo attuale wrappa
                if (beat_address >= wrap_low_addr + wrap_total_bytes)
                    beat_address = beat_address - wrap_total_bytes;
            end

            default: begin
                // tipo non valido: non dovrebbe succedere
                beat_address = start_addr;
            end
        endcase

        return beat_address;
    endfunction

    // Indirizzo del beat numero beat_index di QUESTA transazione
    function bit [ADDR_W-1:0] beat_addr(int unsigned beat_index);
        return calc_beat_addr(addr, len, size, burst, beat_index);
    endfunction

    // Dice quali "corsie" (byte lane) del bus trasportano dati validi in un beat.
    // Il bus è largo STRB_W byte, ma un beat può usarne meno (size piccola) e
    // quali dipende dall'indirizzo. Il risultato ha un bit a 1 per ogni byte valido.
    // Esempio: bus con beat da 8 byte, beat però è da 4 byte all'indirizzo 0x4 (non allineato a 8 byte ma a 4) -> corsie 4..7 -> 8'b1111_0000
    function bit [STRB_W-1:0] lane_mask(int unsigned beat_index);
        bit [ADDR_W-1:0] beat_address;
        int unsigned     bytes_in_beat; // byte in un beat: 2^size
        int unsigned     first_lane;    // prima lane usata
        int unsigned     last_lane;     // ultima lane usata
        bit [STRB_W-1:0] mask;

        bytes_in_beat = bytes_per_beat();

        // Calcolo indirizzo del beat corrente
        beat_address  = beat_addr(beat_index);

        // Prendo il resto: ovvero il valore di disalineamento del dato: il lane
        // 0x1002 % 8 = 2
        first_lane = beat_address % STRB_W;

        // l'ultima lane si calcola partendo dall'indirizzo allineato al beat
        // (0x1002/4)*4 = 0x1000 -> 0x1000 % 8 = 0 -> 0 + 4 - 1 = 3
        last_lane  = ((beat_address / bytes_in_beat) * bytes_in_beat) % STRB_W + bytes_in_beat - 1;

        // Metto a 1 le lane da first_lane a last_lane, le altre restano a 0
        mask = '0;
        for (int lane = 0; lane <= last_lane && lane < STRB_W; lane++) begin
            if (lane >= first_lane)
                mask[lane] = 1'b1;
            else
                mask[lane] = 1'b0;
        end
        return mask;
    endfunction

    // randomize() chiama da sola questa funzione subito dopo aver scelto i valori.
    // Qui costruiamo wstrb: un valore per ogni beat di scrittura.
    function void post_randomize();
        wstrb = new[wdata.size()];
        foreach (wstrb[i]) begin
            wstrb[i] = lane_mask(i);
            // se full_strb = 0 spegniamo a caso alcuni byte (restando dentro le corsie valide)
            if (!full_strb)
                wstrb[i] = wstrb[i] & STRB_W'($urandom());
        end
    endfunction

    // Stringa leggibile per i messaggi di log
    function string convert2string();
        string s;
        s = $sformatf("%s id=%0h addr=%0h len=%0d size=%0d burst=%s beats=%0d", dir.name(), id, addr, len, size, burst.name(), beats());
        if (dir == AXI_WRITE)
            s = {s, $sformatf(" bresp=%s", bresp.name())};
        else if (rresp.size() > 0)
            s = {s, $sformatf(" rresp[0]=%s", rresp[0].name())};
        return s;
    endfunction

endclass : AXI4_M0_Sequence_Item
