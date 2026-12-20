//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_M0_Sequences.sv
//Created by   : name_surname
//Description  : Libreria di sequenze pronte all'uso
//Revision     : 1.0.0
//**************************************************************************

// ── Scrittura singola ──────────────────────────────────────────────────
class AXI4_M0_Single_Write_Seq extends AXI4_M0_Tasks;
    `uvm_object_utils(AXI4_M0_Single_Write_Seq)

    function new(string name = "AXI4_M0_Single_Write_Seq");
        super.new(name);
    endfunction

    virtual task body();
        axi4_resp_e resp;
        repeat (num_transactions) begin
            write_single(rand_addr(), rand_data(), resp, ID_W'($urandom()));
            if (resp != AXI_RESP_OKAY) `uvm_warning(get_type_name(), $sformatf("BRESP = %s", resp.name()))
        end
    endtask
endclass : AXI4_M0_Single_Write_Seq

// ── Lettura singola ────────────────────────────────────────────────────
class AXI4_M0_Single_Read_Seq extends AXI4_M0_Tasks;
    `uvm_object_utils(AXI4_M0_Single_Read_Seq)

    function new(string name = "AXI4_M0_Single_Read_Seq");
        super.new(name);
    endfunction

    virtual task body();
        bit [DATA_W-1:0] d;
        axi4_resp_e      resp;
        repeat (num_transactions) begin
            read_single(rand_addr(), d, resp, ID_W'($urandom()));
            `uvm_info(get_type_name(), $sformatf("RDATA = %0h (%s)", d, resp.name()), UVM_HIGH)
        end
    endtask
endclass : AXI4_M0_Single_Read_Seq

// ── Burst FIXED / INCR / WRAP ──────────────────────────────────────────
class AXI4_M0_Burst_Seq extends AXI4_M0_Tasks;
    `uvm_object_utils(AXI4_M0_Burst_Seq)

    function new(string name = "AXI4_M0_Burst_Seq");
        super.new(name);
    endfunction

    virtual task body();
        bit [DATA_W-1:0] payload[];
        bit [DATA_W-1:0] data[];
        axi4_resp_e      rsp[];
        axi4_resp_e      resp;
        axi4_burst_e     b;
        int unsigned     nb;
        int unsigned     wrap_l[4] = '{2, 4, 8, 16};

        repeat (num_transactions) begin
            b = axi4_burst_e'($urandom_range(0, 2));
            case (b)
                AXI_BURST_FIXED: nb = $urandom_range(1, 16);
                AXI_BURST_WRAP : nb = wrap_l[$urandom_range(0, 3)];
                default        : nb = $urandom_range(1, 32);
            endcase
            payload = new[nb];
            foreach (payload[i]) payload[i] = rand_data();
            write_burst(rand_addr(STRB_W * 64), payload, resp, ID_W'($urandom()), b);
            read_burst (rand_addr(STRB_W * 64), nb, data, rsp, ID_W'($urandom()), b);
        end
    endtask
endclass : AXI4_M0_Burst_Seq

// ── Scrittura poi lettura con verifica dei dati ────────────────────────
class AXI4_M0_Write_Read_Check_Seq extends AXI4_M0_Tasks;
    `uvm_object_utils(AXI4_M0_Write_Read_Check_Seq)

    function new(string name = "AXI4_M0_Write_Read_Check_Seq");
        super.new(name);
    endfunction

    virtual task body();
        bit [DATA_W-1:0] payload[];
        bit [DATA_W-1:0] data[];
        axi4_resp_e      rsp[];
        axi4_resp_e      resp;
        bit [ADDR_W-1:0] a;
        int unsigned     nb;
        bit [ID_W-1:0]   tid;

        repeat (num_transactions) begin
            nb  = $urandom_range(1, 16);
            a   = rand_addr(STRB_W * 16);   // inizio allineato: nessun attraversamento 4KB
            tid = ID_W'($urandom());
            payload = new[nb];
            foreach (payload[i]) payload[i] = rand_data();

            write_burst(a, payload, resp, tid);
            read_burst (a, nb, data, rsp, tid);

            foreach (payload[i]) begin
                if (data[i] !== payload[i]) begin
                    errors++;
                    `uvm_error(get_type_name(), $sformatf("Mismatch @%0h beat %0d: scritto %0h letto %0h", a, i, payload[i], data[i]))
                end
            end
        end
        `uvm_info(get_type_name(), $sformatf("Write/Read check completato: %0d errori", errors), UVM_LOW)
    endtask
endclass : AXI4_M0_Write_Read_Check_Seq

// ── Traffico casuale con transazioni in parallelo e ID diversi ─────────
class AXI4_M0_Random_Seq extends AXI4_M0_Tasks;
    `uvm_object_utils(AXI4_M0_Random_Seq)

    int unsigned num_threads = 4;

    function new(string name = "AXI4_M0_Random_Seq");
        super.new(name);
    endfunction

    virtual task body();
        for (int t = 0; t < num_threads; t++) begin
            fork
                automatic int k = t;
                begin
                    repeat ((num_transactions + num_threads - 1) / num_threads) begin
                        item_t tr = item_t::type_id::create($sformatf("rnd_tr_%0d", k));
                        start_item(tr);
                        if (!tr.randomize() with { addr >= local::addr_base;
                                                   addr <  local::addr_base + local::addr_range; })
                            `uvm_fatal(get_type_name(), "randomize fallita")
                        finish_item(tr);
                        wait (tr.completed);
                    end
                end
            join_none
        end
        wait fork;
    endtask
endclass : AXI4_M0_Random_Seq
