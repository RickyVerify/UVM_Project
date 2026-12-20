//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_M0_Coverage.sv
//Created by   : name_surname
//Description  : Copertura funzionale AXI4
//Revision     : 1.0.0
//**************************************************************************

class AXI4_M0_Coverage extends uvm_subscriber #(AXI4_M0_Sequence_Item);
    `uvm_component_utils(AXI4_M0_Coverage)

    localparam int STRB_W = AXI4_M0_STRB_W;

    AXI4_M0_Sequence_Item tr;
    axi4_resp_e        resp_s;

    covergroup cg_axi;
        option.per_instance = 1;
        cp_dir   : coverpoint tr.dir;
        cp_burst : coverpoint tr.burst {
            bins fixed = {AXI_BURST_FIXED};
            bins incr  = {AXI_BURST_INCR};
            bins wrap  = {AXI_BURST_WRAP};
        }
        cp_len   : coverpoint tr.len {
            bins single  = {0};
            bins short_b = {[1:3]};
            bins mid_b   = {[4:15]};
            bins long_b  = {[16:255]};
        }
        cp_size  : coverpoint tr.size {
            bins sz[] = {[0:$clog2(STRB_W)]};
        }
        cp_resp  : coverpoint resp_s {
            bins okay   = {AXI_RESP_OKAY};
            bins exokay = {AXI_RESP_EXOKAY};
            bins slverr = {AXI_RESP_SLVERR};
            bins decerr = {AXI_RESP_DECERR};
        }
        cp_id    : coverpoint tr.id {
            option.auto_bin_max = 16;
        }
        x_dir_burst : cross cp_dir, cp_burst;
        x_burst_len : cross cp_burst, cp_len {
            ignore_bins wrap_single = binsof(cp_burst.wrap)  && binsof(cp_len.single);
            ignore_bins wrap_long   = binsof(cp_burst.wrap)  && binsof(cp_len.long_b);
            ignore_bins fixed_long  = binsof(cp_burst.fixed) && binsof(cp_len.long_b);
        }
    endgroup

    function new(string name = "AXI4_M0_Coverage", uvm_component parent = null);
        super.new(name, parent);
        cg_axi = new();
    endfunction

    function void write(AXI4_M0_Sequence_Item t);
        tr = t;
        if (t.dir == AXI_WRITE)      resp_s = t.bresp;
        else if (t.rresp.size() > 0) resp_s = t.rresp[0];
        cg_axi.sample();
    endfunction

    function void report_phase(uvm_phase phase);
        `uvm_info("AXI4_M0_COV", $sformatf("Copertura funzionale: %0.2f%%", cg_axi.get_inst_coverage()), UVM_LOW)
    endfunction

endclass : AXI4_M0_Coverage
