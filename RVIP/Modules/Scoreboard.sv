//***************************************************************************
//Project    : My_Project
//Filename   : Scoreboard.sv
//Created by : name_surname
//Revision   : 1.0.0
//**************************************************************************

class Scoreboard #(parameter int ADDR_W = 32,
                        parameter int DATA_W = 64,
                        parameter int ID_W   = 4,
                        parameter int USER_W = 1
                      ) extends uvm_scoreboard;
  
    localparam int STRB_W = DATA_W/8;
    typedef AXI4_Lite_Sequence_Item#(ADDR_W, DATA_W, ID_W, USER_W) item_t;
  
    `uvm_component_param_utils(Scoreboard#(ADDR_W, DATA_W, ID_W, USER_W))
  
    uvm_analysis_imp #(item_t, Scoreboard#(ADDR_W, DATA_W, ID_W, USER_W)) imp;
  
    // Byte-addressable reference model
    protected bit [7:0] ref_mem[bit [ADDR_W-1:0]];
  
    // Statistiche
    protected int unsigned n_writes, n_reads;
    protected int unsigned n_err;
  
    function new(string name, uvm_component parent);
        super.new(name, parent);
        imp = new("imp", this);
    endfunction
  
    function void write(item_t tr);
      if (tr.dir == AXI_WRITE) check_write(tr);
      else                     check_read (tr);
    endfunction
  
    // Aggiorna il modello di riferimento
    function void check_write(item_t tr);
      n_writes++;
      for (int i = 0; i < tr.beats(); i++) begin
        bit [ADDR_W-1:0] a = tr.beat_addr(i);
        for (int b = 0; b < STRB_W; b++) begin
          if (tr.strb[i][b])
            ref_mem[a + b] = tr.data[i][b*8 +: 8];
        end
      end
      if (tr.resp.size() > 0 && tr.resp[0] != AXI_RESP_OKAY) begin
        // SLVERR/DECERR accettabili solo se il driver lo prevede: qui li segnaliamo
        `uvm_info("AXI4_SB",
          $sformatf("Write resp = %s @addr=%0h", tr.resp[0].name(), tr.addr),
          UVM_HIGH)
      end
    endfunction
  
    // Confronta la lettura col modello di riferimento
    function void check_read(item_t tr);
      n_reads++;
      for (int i = 0; i < tr.beats(); i++) begin
        bit [ADDR_W-1:0] a = tr.beat_addr(i);
        for (int b = 0; b < STRB_W; b++) begin
          bit [7:0] exp = ref_mem.exists(a + b) ? ref_mem[a + b] : 8'h00;
          bit [7:0] got = tr.data[i][b*8 +: 8];
          if (got !== exp) begin
            n_err++;
            `uvm_error("AXI4_SB",
              $sformatf("READ mismatch @0x%0h byte%0d: exp=%02h got=%02h (id=%0h beat=%0d)",
                        a, b, exp, got, tr.id, i))
          end
        end
      end
      // Controllo RRESP
      foreach (tr.resp[k])
        if (tr.resp[k] != AXI_RESP_OKAY)
          `uvm_warning("AXI4_SB",
            $sformatf("Read resp = %s @beat %0d", tr.resp[k].name(), k))
    endfunction
  
    function void report_phase(uvm_phase phase);
      super.report_phase(phase);
      `uvm_info("AXI4_SB",
        $sformatf("Writes=%0d  Reads=%0d  Errors=%0d",
                  n_writes, n_reads, n_err), UVM_LOW)
    endfunction

endclass