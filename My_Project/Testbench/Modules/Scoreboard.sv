//***************************************************************************
//Project      : My_Project
//Filename     : Scoreboard.sv
//Created by   : name_surname
//Description  : Scoreboard: controlla che i dati letti siano quelli scritti
//Revision     : 1.0.0
//**************************************************************************
// NOTA su uvm_analysis_imp_decl:
// La macro `uvm_analysis_imp_decl(_X) genera una classe uvm_analysis_imp_X il
// cui metodo write() chiama scoreboard.write_X(t): ogni agente ha così il
// proprio metodo di ricezione univoco.
//**************************************************************************

`uvm_analysis_imp_decl(_AXI4_M0)
`uvm_analysis_imp_decl(_AXI4_S0)

class Scoreboard extends uvm_scoreboard;
    `uvm_component_utils(Scoreboard)

    // Ingressi dello scoreboard: uno per ogni monitor
    uvm_analysis_imp_AXI4_M0 #(AXI4_M0_Sequence_Item, Scoreboard) item_collected_export_AXI4_M0;
    uvm_analysis_imp_AXI4_S0 #(AXI4_S0_Sequence_Item, Scoreboard) item_collected_export_AXI4_S0;

    // Contatori per il report finale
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
    endfunction : build_phase

    //-----------------------------------------------------------------------
    // AGENTE AXI4_M0
    //-----------------------------------------------------------------------
    // Modello di memoria a byte: le write lo aggiornano, le read vengono
    // confrontate con i byte già scritti (i byte mai scritti non si controllano)
    protected bit [7:0] AXI4_M0_mem[bit [AXI4_M0_ADDR_W-1:0]];

    virtual function void write_AXI4_M0(AXI4_M0_Sequence_Item item);
        bit [AXI4_M0_ADDR_W-1:0] beat_address;
        bit [AXI4_M0_ADDR_W-1:0] base_addr;   // Inizio della "riga" di byte del bus
        bit [AXI4_M0_STRB_W-1:0] lanes;       // Byte lane valide del beat

        AXI4_M0_count++;

        if (item.dir == AXI_WRITE) begin
            // Se lo slave ha risposto con un errore la scrittura non è avvenuta
            if (item.bresp != AXI_RESP_OKAY) begin
                return;
            end

            // Aggiorno il modello byte per byte, solo dove WSTRB = 1
            for (int i = 0; i < item.beats(); i++) begin
                beat_address = item.beat_addr(i);
                base_addr    = beat_address - (beat_address % AXI4_M0_STRB_W);

                for (int b = 0; b < AXI4_M0_STRB_W; b++) begin
                    if (item.wstrb[i][b]) begin
                        AXI4_M0_mem[base_addr + b] = item.wdata[i][b*8 +: 8];
                    end
                end
            end
        end
        else begin
            // Confronto i dati letti con il modello
            for (int i = 0; i < item.beats(); i++) begin
                // Beat in errore: i dati non sono significativi
                if (item.rresp[i] != AXI_RESP_OKAY) begin
                    continue;
                end

                beat_address = item.beat_addr(i);
                base_addr    = beat_address - (beat_address % AXI4_M0_STRB_W);
                lanes        = item.lane_mask(i);

                for (int b = 0; b < AXI4_M0_STRB_W; b++) begin
                    // Controllo solo i byte validi e già scritti almeno una volta
                    if (lanes[b] && AXI4_M0_mem.exists(base_addr + b)) begin
                        if (item.rdata[i][b*8 +: 8] !== AXI4_M0_mem[base_addr + b]) begin
                            checks_failed++;
                            `uvm_error("SCB", $sformatf("AXI4_M0: mismatch @%0h atteso %0h letto %0h", base_addr + b, AXI4_M0_mem[base_addr + b], item.rdata[i][b*8 +: 8]))
                        end
                        else begin
                            checks_passed++;
                        end
                    end
                end
            end
        end
    endfunction

    //-----------------------------------------------------------------------
    // AGENTE AXI4_S0
    //-----------------------------------------------------------------------
    // Stessa logica di AXI4_M0, con un modello di memoria separato
    protected bit [7:0] AXI4_S0_mem[bit [AXI4_S0_ADDR_W-1:0]];

    virtual function void write_AXI4_S0(AXI4_S0_Sequence_Item item);
        bit [AXI4_S0_ADDR_W-1:0] beat_address;
        bit [AXI4_S0_ADDR_W-1:0] base_addr;
        bit [AXI4_S0_STRB_W-1:0] lanes;

        AXI4_S0_count++;

        if (item.dir == AXI_WRITE) begin
            if (item.bresp != AXI_RESP_OKAY) begin
                return;
            end

            for (int i = 0; i < item.beats(); i++) begin
                beat_address = item.beat_addr(i);
                base_addr    = beat_address - (beat_address % AXI4_S0_STRB_W);

                for (int b = 0; b < AXI4_S0_STRB_W; b++) begin
                    if (item.wstrb[i][b]) begin
                        AXI4_S0_mem[base_addr + b] = item.wdata[i][b*8 +: 8];
                    end
                end
            end
        end
        else begin
            for (int i = 0; i < item.beats(); i++) begin
                if (item.rresp[i] != AXI_RESP_OKAY) begin
                    continue;
                end

                beat_address = item.beat_addr(i);
                base_addr    = beat_address - (beat_address % AXI4_S0_STRB_W);
                lanes        = item.lane_mask(i);

                for (int b = 0; b < AXI4_S0_STRB_W; b++) begin
                    if (lanes[b] && AXI4_S0_mem.exists(base_addr + b)) begin
                        if (item.rdata[i][b*8 +: 8] !== AXI4_S0_mem[base_addr + b]) begin
                            checks_failed++;
                            `uvm_error("SCB", $sformatf("AXI4_S0: mismatch @%0h atteso %0h letto %0h", base_addr + b, AXI4_S0_mem[base_addr + b], item.rdata[i][b*8 +: 8]))
                        end
                        else begin
                            checks_passed++;
                        end
                    end
                end
            end
        end
    endfunction

    //-----------------------------------------------------------------------
    // REPORT PHASE
    //-----------------------------------------------------------------------
    function void report_phase(uvm_phase phase);
        `uvm_info("SCB", $sformatf("AXI4_M0: %0d transazioni ricevute", AXI4_M0_count), UVM_LOW)
        `uvm_info("SCB", $sformatf("AXI4_S0: %0d transazioni ricevute", AXI4_S0_count), UVM_LOW)
        `uvm_info("SCB", $sformatf("Controlli OK: %0d  -  Controlli FALLITI: %0d", checks_passed, checks_failed), UVM_LOW)

        if (checks_failed > 0) begin
            `uvm_error("SCB", "Lo scoreboard ha rilevato dei mismatch")
        end
    endfunction

endclass : Scoreboard
