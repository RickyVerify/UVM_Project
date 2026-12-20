//***************************************************************************
//Project      : My_Project
//Filename     : Scoreboard.sv
//Created by   : name_surname
//Revision     : 1.0.0
//**************************************************************************
//
// NOTA su uvm_analysis_imp_decl:
// La macro `uvm_analysis_imp_decl(_X) genera una classe uvm_analysis_imp_X il
// cui metodo write() chiama scoreboard.write_X(t): ogni agente ha così il
// proprio metodo di ricezione univoco.
//**************************************************************************

`uvm_analysis_imp_decl(_AXI4_M0)
`uvm_analysis_imp_decl(_AXI4_S0)

class Scoreboard extends uvm_scoreboard;
    `uvm_component_utils(Scoreboard)

    uvm_analysis_imp_AXI4_M0 #(AXI4_M0_Sequence_Item, Scoreboard) item_collected_export_AXI4_M0;
    uvm_analysis_imp_AXI4_S0 #(AXI4_S0_Sequence_Item, Scoreboard) item_collected_export_AXI4_S0;

    integer checks_passed = 0;
    integer checks_failed = 0;
    integer AXI4_M0_count = 0;
    integer AXI4_S0_count = 0;

    function new (string name, uvm_component parent);
        super.new(name, parent);
    endfunction : new

    function void build_phase(uvm_phase phase);
        item_collected_export_AXI4_M0 = new("item_collected_export_AXI4_M0", this);
        item_collected_export_AXI4_S0 = new("item_collected_export_AXI4_S0", this);
    endfunction: build_phase

    // Modello di memoria a byte per l'agente AXI4_M0: le write aggiornano il
    // modello, le read vengono confrontate con i byte già scritti.
    protected bit [7:0] AXI4_M0_mem[bit [AXI4_M0_ADDR_W-1:0]];

    virtual function void write_AXI4_M0(AXI4_M0_Sequence_Item t);
        bit [AXI4_M0_ADDR_W-1:0] a, base;
        bit [AXI4_M0_STRB_W-1:0] m;
        AXI4_M0_count++;
        if (t.dir == AXI_WRITE) begin
            if (t.bresp != AXI_RESP_OKAY) return;
            for (int i = 0; i < t.beats(); i++) begin
                a    = t.beat_addr(i);
                base = a - (a % AXI4_M0_STRB_W);
                for (int b = 0; b < AXI4_M0_STRB_W; b++)
                    if (t.wstrb[i][b]) AXI4_M0_mem[base + b] = t.wdata[i][b*8 +: 8];
            end
        end
        else begin
            for (int i = 0; i < t.beats(); i++) begin
                if (t.rresp[i] != AXI_RESP_OKAY) continue;
                a    = t.beat_addr(i);
                base = a - (a % AXI4_M0_STRB_W);
                m    = t.lane_mask(i);
                for (int b = 0; b < AXI4_M0_STRB_W; b++) begin
                    if (m[b] && AXI4_M0_mem.exists(base + b)) begin
                        if (t.rdata[i][b*8 +: 8] !== AXI4_M0_mem[base + b]) begin
                            checks_failed++;
                            `uvm_error("SCB", $sformatf("AXI4_M0: mismatch @%0h atteso %0h letto %0h", base + b, AXI4_M0_mem[base + b], t.rdata[i][b*8 +: 8]))
                        end
                        else checks_passed++;
                    end
                end
            end
        end
    endfunction

    // Modello di memoria a byte per l'agente AXI4_S0: le write aggiornano il
    // modello, le read vengono confrontate con i byte già scritti.
    protected bit [7:0] AXI4_S0_mem[bit [AXI4_S0_ADDR_W-1:0]];

    virtual function void write_AXI4_S0(AXI4_S0_Sequence_Item t);
        bit [AXI4_S0_ADDR_W-1:0] a, base;
        bit [AXI4_S0_STRB_W-1:0] m;
        AXI4_S0_count++;
        if (t.dir == AXI_WRITE) begin
            if (t.bresp != AXI_RESP_OKAY) return;
            for (int i = 0; i < t.beats(); i++) begin
                a    = t.beat_addr(i);
                base = a - (a % AXI4_S0_STRB_W);
                for (int b = 0; b < AXI4_S0_STRB_W; b++)
                    if (t.wstrb[i][b]) AXI4_S0_mem[base + b] = t.wdata[i][b*8 +: 8];
            end
        end
        else begin
            for (int i = 0; i < t.beats(); i++) begin
                if (t.rresp[i] != AXI_RESP_OKAY) continue;
                a    = t.beat_addr(i);
                base = a - (a % AXI4_S0_STRB_W);
                m    = t.lane_mask(i);
                for (int b = 0; b < AXI4_S0_STRB_W; b++) begin
                    if (m[b] && AXI4_S0_mem.exists(base + b)) begin
                        if (t.rdata[i][b*8 +: 8] !== AXI4_S0_mem[base + b]) begin
                            checks_failed++;
                            `uvm_error("SCB", $sformatf("AXI4_S0: mismatch @%0h atteso %0h letto %0h", base + b, AXI4_S0_mem[base + b], t.rdata[i][b*8 +: 8]))
                        end
                        else checks_passed++;
                    end
                end
            end
        end
    endfunction

    function void report_phase(uvm_phase phase);
        `uvm_info("SCB", $sformatf("AXI4_M0: %0d transazioni ricevute", AXI4_M0_count), UVM_LOW)
        `uvm_info("SCB", $sformatf("AXI4_S0: %0d transazioni ricevute", AXI4_S0_count), UVM_LOW)
        `uvm_info("SCB", $sformatf("Controlli OK: %0d  -  Controlli FALLITI: %0d", checks_passed, checks_failed), UVM_LOW)
        if (checks_failed > 0)
            `uvm_error("SCB", "Lo scoreboard ha rilevato dei mismatch")
    endfunction
endclass: Scoreboard
