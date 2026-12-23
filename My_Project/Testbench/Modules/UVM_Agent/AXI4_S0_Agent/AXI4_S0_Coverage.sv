//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_S0_Coverage.sv
//Created by   : name_surname
//Description  : Copertura funzionale AXI4
//Revision     : 1.0.0
//**************************************************************************

class AXI4_S0_Coverage extends uvm_subscriber #(AXI4_S0_Sequence_Item);
    `uvm_component_utils(AXI4_S0_Coverage)

    localparam int STRB_W = AXI4_S0_STRB_W;

    AXI4_S0_Sequence_Item tr    ; // Transazione che si sta campionando
    axi4_resp_e           resp_s; // Sua risposta: BRESP (write) o RRESP del primo beat (read)

    //-----------------------------------------------------------------------
    // COVERGROUP
    //-----------------------------------------------------------------------
    // coverpoint = variabile da osservare, bins = gruppi di valori da riempire
    // cross      = tutte le combinazioni tra due coverpoint
    covergroup cg_axi;
        option.per_instance = 1;

        // Read e write
        cp_dir   : coverpoint tr.dir;

        // Tipo di burst
        cp_burst : coverpoint tr.burst {
            bins fixed = {AXI_BURST_FIXED};
            bins incr  = {AXI_BURST_INCR};
            bins wrap  = {AXI_BURST_WRAP};
        }

        // Lunghezza del burst, divisa per fasce
        cp_len   : coverpoint tr.len {
            bins single  = {0};
            bins short_b = {[1:3]};
            bins mid_b   = {[4:15]};
            bins long_b  = {[16:255]};
        }

        // Dimensione del beat: un bin per ogni size possibile
        cp_size  : coverpoint tr.size {
            bins sz[] = {[0:$clog2(STRB_W)]};
        }

        // Risposta dello slave
        cp_resp  : coverpoint resp_s {
            bins okay   = {AXI_RESP_OKAY};
            bins exokay = {AXI_RESP_EXOKAY};
            bins slverr = {AXI_RESP_SLVERR};
            bins decerr = {AXI_RESP_DECERR};
        }

        // ID della transazione
        cp_id    : coverpoint tr.id {
            option.auto_bin_max = 16;
        }

        // Combinazioni: direzione x burst, burst x lunghezza
        x_dir_burst : cross cp_dir, cp_burst;

        x_burst_len : cross cp_burst, cp_len {
            // Combinazioni impossibili: non vengono contate
            ignore_bins wrap_single = binsof(cp_burst.wrap)  && binsof(cp_len.single);
            ignore_bins wrap_long   = binsof(cp_burst.wrap)  && binsof(cp_len.long_b);
            ignore_bins fixed_long  = binsof(cp_burst.fixed) && binsof(cp_len.long_b);
        }
    endgroup

    function new(string name = "AXI4_S0_Coverage", uvm_component parent = null);
        super.new(name, parent);
        cg_axi = new(); // Il covergroup va creato nel costruttore
    endfunction

    //-----------------------------------------------------------------------
    // CAMPIONAMENTO
    //-----------------------------------------------------------------------
    // Chiamata dal monitor a ogni transazione completata
    function void write(AXI4_S0_Sequence_Item t);
        tr = t;

        if (t.dir == AXI_WRITE) begin
            resp_s = t.bresp;
        end
        else if (t.rresp.size() > 0) begin
            resp_s = t.rresp[0];
        end

        cg_axi.sample();
    endfunction

    function void report_phase(uvm_phase phase);
        `uvm_info("AXI4_S0_COV", $sformatf("Copertura funzionale: %0.2f%%", cg_axi.get_inst_coverage()), UVM_LOW)
    endfunction

endclass : AXI4_S0_Coverage
