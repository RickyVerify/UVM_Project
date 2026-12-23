//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_S0_Tasks.sv
//Created by   : name_surname
//Description  : Sequenza base con task riutilizzabili (write/read burst)
//Revision     : 1.0.0
//**************************************************************************

class AXI4_S0_Tasks extends uvm_sequence #(AXI4_S0_Sequence_Item);
    `uvm_object_utils(AXI4_S0_Tasks)

    localparam int ADDR_W = AXI4_S0_ADDR_W;
    localparam int DATA_W = AXI4_S0_DATA_W;
    localparam int ID_W   = AXI4_S0_ID_W;
    localparam int STRB_W = AXI4_S0_STRB_W;

    typedef AXI4_S0_Sequence_Item item_t;

    int unsigned     num_transactions = 10;
    bit [ADDR_W-1:0] addr_base        = '0;      // finestra di indirizzi usata dalle sequenze
    int unsigned     addr_range       = 'd4096;
    int unsigned     errors           = 0;

    function new(string name = "AXI4_S0_Tasks");
        super.new(name);
    endfunction

    //-----------------------------------------------------------------------
    // FUNZIONI DI SUPPORTO
    //-----------------------------------------------------------------------

    // Genera un indirizzo casuale allineato all'interno della finestra.
    // Esempio: align = 8 -> indirizzi 0x0, 0x8, 0x10, ...
    function bit [ADDR_W-1:0] rand_addr(int unsigned align = STRB_W);
        int unsigned positions;
        int unsigned index;

        if (align == 0 || addr_range < align) begin
            `uvm_fatal("AXI4_S0_SEQ", "rand_addr: allineamento o intervallo non valido")
        end

        positions = addr_range / align;               // i.e. 4096/8 = 512: Numero di posizioni allineate esistenti
        index     = $urandom_range(0, positions - 1); // Genero un indice da 0 a 511
        return addr_base + index * align;             // Indirizzo allineato
    endfunction

    // Genera un dato casuale,
    function bit [DATA_W-1:0] rand_data();
        bit [DATA_W-1:0] data;

        // Riempie il dato con blocchi casuali da 32 bit.
        for (int i = 0; i < DATA_W; i = i + 32) begin
            data[i +: 32] = $urandom();  // Restituisce dati randomici a 32 bit alla volta
        end
        return data;
    endfunction

    //-----------------------------------------------------------------------
    // SCRITTURA BURST
    //-----------------------------------------------------------------------
    task write_burst(input  bit [ADDR_W-1:0] start_addr            , // Indirizzo iniziale
                     input  bit [DATA_W-1:0] payload[]             , // Dati da scrivere
                     output axi4_resp_e      bresp                 ,
                     input  bit [ID_W-1:0]   tid   = '0            ,
                     input  axi4_burst_e     burst = AXI_BURST_INCR,
                     input  int              size  = -1              // Manuale o automatico
                    );
        AXI4_S0_Sequence_Item item          ;
        int unsigned          number_of_beat;
        int                   selected_size ;

        number_of_beat = payload.size();
        if (number_of_beat == 0 || number_of_beat > 256) begin
            `uvm_fatal("AXI4_S0_SEQ", $sformatf("write_burst: numero di beat non valido (%0d)", number_of_beat))
        end

        if (size < 0) begin       // size default
            selected_size = $clog2(STRB_W);
        end
        else begin
            selected_size = size; // size manuale
        end

        item = AXI4_S0_Sequence_Item::type_id::create("wr_tr");
        start_item(item);

            if (!item.randomize() with {dir  == AXI_WRITE;
                                       addr  == local ::start_addr;
                                       len   == (local::number_of_beat - 1);
                                       id    == local ::tid;
                                       burst == local ::burst;
                                       size  == local ::selected_size;
            }) begin
                `uvm_fatal("AXI4_S0_SEQ", "Randomizzazione della scrittura fallita")
            end

            foreach (payload[i]) begin
                item.wdata[i] = payload[i];
            end

        finish_item(item);

        wait (item.completed);
        bresp= item.bresp;
    endtask

    //-----------------------------------------------------------------------
    // LETTURA BURST
    //-----------------------------------------------------------------------
    task read_burst(input  bit [ADDR_W-1:0] start_addr            ,
                    input  int unsigned     number_of_beat        ,
                    output bit [DATA_W-1:0] data []               ,
                    output axi4_resp_e      rresp[]               ,
                    input  bit [ID_W-1:0]   tid   = '0            ,
                    input  axi4_burst_e     burst = AXI_BURST_INCR,
                    input  int              size  = -1
                   );
        AXI4_S0_Sequence_Item item;
        int selected_size;

        if (number_of_beat == 0 || number_of_beat > 256) begin
            `uvm_fatal("AXI4_S0_SEQ", $sformatf("read_burst: numero di beat non valido (%0d)", number_of_beat))
        end

        if (size < 0) begin       // size default
            selected_size = $clog2(STRB_W);
        end
        else begin
            selected_size = size; // size manuale
        end

        item = AXI4_S0_Sequence_Item::type_id::create("rd_tr");
        start_item(item);

            if (!item.randomize() with {dir   == AXI_READ                   ;
                                        addr  == local ::start_addr         ;
                                        len   == (local::number_of_beat - 1);
                                        id    == local ::tid                ;
                                        burst == local ::burst              ;
                                        size  == local ::selected_size      ;
            }) begin
                `uvm_fatal("AXI4_S0_SEQ", "Randomizzazione della lettura fallita")
            end

        finish_item(item);

        wait (item.completed);
        data  = item.rdata;
        rresp = item.rresp;
    endtask

    //-----------------------------------------------------------------------
    // SCRITTURA SINGOLA
    //-----------------------------------------------------------------------
    task write_single(input bit [ADDR_W-1:0] start_addr,
                      input bit [DATA_W-1:0] data_wr   ,
                      output axi4_resp_e     resp      ,
                      input bit [ID_W-1:0]   tid = '0
                     );
        bit [DATA_W-1:0] payload[];

        payload    = new[1];
        payload[0] = data_wr;
        write_burst(start_addr, payload, resp, tid);
    endtask

    //-----------------------------------------------------------------------
    // LETTURA SINGOLA
    //-----------------------------------------------------------------------
    task read_single(input  bit [ADDR_W-1:0] start_addr,
                     output bit [DATA_W-1:0] data_rd   ,
                     output axi4_resp_e      resp      ,
                     input  bit [ID_W-1:0]   tid = '0
                    );
        bit [DATA_W-1:0] data[];
        axi4_resp_e responses[];

        read_burst(start_addr, 1, data, responses, tid);
        data_rd = data     [0];
        resp    = responses[0];
    endtask

endclass : AXI4_S0_Tasks
