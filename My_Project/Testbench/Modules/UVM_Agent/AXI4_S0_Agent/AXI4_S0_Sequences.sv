//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_S0_Sequences.sv
//Created by   : name_surname
//Description  : Libreria di sequenze pronte all'uso
//Revision     : 1.0.0
//**************************************************************************

//-----------------------------------------------------------------------
// SCRITTURA SINGOLA
//-----------------------------------------------------------------------
class AXI4_S0_Single_Write_Seq extends AXI4_S0_Tasks;
    `uvm_object_utils(AXI4_S0_Single_Write_Seq)

    function new(string name = "AXI4_S0_Single_Write_Seq");
        super.new(name);
    endfunction

    virtual task body();
        axi4_resp_e bresp;

        repeat (num_transactions) begin
            write_single(rand_addr(), rand_data(), bresp, ID_W'($urandom()));

            if (bresp != AXI_RESP_OKAY) begin
                `uvm_warning(get_type_name(), $sformatf("BRESP = %s", bresp.name()))
            end
        end
    endtask
endclass : AXI4_S0_Single_Write_Seq

//-----------------------------------------------------------------------
// LETTURA SINGOLA
//-----------------------------------------------------------------------
class AXI4_S0_Single_Read_Seq extends AXI4_S0_Tasks;
    `uvm_object_utils(AXI4_S0_Single_Read_Seq)

    function new(string name = "AXI4_S0_Single_Read_Seq");
        super.new(name);
    endfunction

    virtual task body();
        bit [DATA_W-1:0] data;
        axi4_resp_e      rresp;

        repeat (num_transactions) begin
            read_single(rand_addr(), data, rresp, ID_W'($urandom()));

            `uvm_info(get_type_name(), $sformatf("RDATA = %0h (%s)", data, rresp.name()), UVM_HIGH)
        end
    endtask
endclass : AXI4_S0_Single_Read_Seq

//-----------------------------------------------------------------------
// BURST FIXED / INCR / WRAP
//-----------------------------------------------------------------------
class AXI4_S0_Burst_Seq extends AXI4_S0_Tasks;
    `uvm_object_utils(AXI4_S0_Burst_Seq)

    function new(string name = "AXI4_S0_Burst_Seq");
        super.new(name);
    endfunction

    virtual task body();
        bit [DATA_W-1:0] payload[]     ;
        bit [DATA_W-1:0] data   []     ;
        axi4_resp_e      rresp  []     ;
        axi4_resp_e      bresp         ;
        axi4_burst_e     burst         ;
        int unsigned     number_of_beat;
        int unsigned     wrap_length[4] = '{2, 4, 8, 16};

        repeat (num_transactions) begin

            burst = axi4_burst_e'($urandom_range(0, 2));  // valore casuale tra 0 e 2 e lo converte

            case (burst)
                AXI_BURST_FIXED: begin
                    number_of_beat = $urandom_range(1, 16);
                end

                AXI_BURST_WRAP: begin
                    number_of_beat = wrap_length[$urandom_range(0, 3)];
                end

                AXI_BURST_INCR: begin
                    number_of_beat = $urandom_range(1, 32);
                end

                default: begin
                    `uvm_fatal(get_type_name(), "Tipo di burst non valido")
                end
            endcase

            payload = new[number_of_beat];

            foreach (payload[i]) begin
                payload[i] = rand_data();
            end

            // Faccio write e read casuali:
            // Sfrutto rand_addr(align), supponiamo che il dato sia a 32bit -> STRB_W = 32/8 = 4
            // 4 però è troppo restrittivo, possiamo mettere 4*N se vogliamo
            write_burst(rand_addr(STRB_W * 16),                 payload , bresp, ID_W'($urandom()), burst);
            read_burst (rand_addr(STRB_W * 16), number_of_beat, data    , rresp , ID_W'($urandom()), burst);
        end
    endtask
endclass : AXI4_S0_Burst_Seq


//-----------------------------------------------------------------------
// SCRITTURA E LETTURA CON VERIFICA
//-----------------------------------------------------------------------
class AXI4_S0_Write_Read_Check_Seq extends AXI4_S0_Tasks;
    `uvm_object_utils(AXI4_S0_Write_Read_Check_Seq)

    function new(string name = "AXI4_S0_Write_Read_Check_Seq");
        super.new(name);
    endfunction

    virtual task body();
        bit [DATA_W-1:0] payload []; // Dati da scrivere
        bit [DATA_W-1:0] data    []; // Dati da leggere
        axi4_resp_e      rresp   []; 
        axi4_resp_e      bresp     ;
        bit [ADDR_W-1:0] start_addr;
        bit [ID_W-1:0]   tid       ;
        int unsigned     number_of_beat;

        repeat (num_transactions) begin

            number_of_beat = $urandom_range(1, 16);
            start_addr     = rand_addr(STRB_W * 16);
            tid            = ID_W'($urandom());

            payload = new[number_of_beat];

            // Genero dati da scrivere
            foreach (payload[i]) begin
                payload[i] = rand_data();
            end

            // Scrivo e leggo gli stessi indirizzi con lo stesso tipo di BURST
            // In questo caso uso quello di default
            write_burst(start_addr, payload, bresp, tid);
            if (bresp != AXI_RESP_OKAY) begin
                errors++;
                `uvm_error(get_type_name(), $sformatf("BRESP = %s", bresp.name()))
            end

            read_burst (start_addr, number_of_beat, data, rresp, tid);
            if (data.size() != number_of_beat || rresp.size() != number_of_beat) begin
                errors++;
                `uvm_error(get_type_name(), "Numero di beat ricevuti non corretto")
            end
            else begin
                foreach (payload[i]) begin
                    if (rresp[i] != AXI_RESP_OKAY) begin
                        errors++;
                        `uvm_error(get_type_name(), $sformatf("RRESP beat %0d = %s", i, rresp[i].name()))
                    end
                    if (data[i] !== payload[i]) begin
                        errors++;
                        `uvm_error(get_type_name(), $sformatf("Mismatch @%0h beat %0d: scritto %0h letto %0h", start_addr, i, payload[i], data[i]))
                    end
                end
            end
        end

        `uvm_info(get_type_name(), $sformatf("Write/Read check completato: %0d errori", errors), UVM_LOW)
    endtask
endclass : AXI4_S0_Write_Read_Check_Seq


//-----------------------------------------------------------------------
// TRAFFICO CASUALE
//-----------------------------------------------------------------------
class AXI4_S0_Random_Seq extends AXI4_S0_Tasks;
    `uvm_object_utils(AXI4_S0_Random_Seq)

    int unsigned num_threads = 4;

    function new(string name = "AXI4_S0_Random_Seq");
        super.new(name);
    endfunction

    virtual task body();

        if (num_threads == 0) begin
            `uvm_fatal(get_type_name(), "num_threads non puo' essere zero")
        end

        for (int t = 0; t < num_threads; t++) begin
            fork
                begin
                    AXI4_S0_Sequence_Item item;

                    // Ogni thread effettua N transazioni:
                    // i.e.: (10+4-1)/4 = 3
                    repeat ((num_transactions + num_threads - 1) / num_threads) begin

                        item = AXI4_S0_Sequence_Item::type_id::create("rnd_tr");

                        start_item(item);

                        // Randomizzo tutto, anche dir. Poi passo tutto al driver
                        if (!item.randomize() with {addr >= local::addr_base;
                                                    addr <  local::addr_base + local::addr_range;
                        }) begin
                            `uvm_fatal(get_type_name(), "Randomizzazione fallita")
                        end

                        finish_item(item);
                        wait (item.completed);
                    end
                end
            join_none // Avvio tutti i processi e non aspetto nessuno
        end

        // Aspetto il completamento di tutti i fork
        wait fork;
    endtask

endclass : AXI4_S0_Random_Seq
