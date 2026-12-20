//***************************************************************************
//Project    : My_Project
//Filename   : Environment.sv
//Created by : name_surname
//Revision   : 1.0.0
//**************************************************************************

class Environment #(
  parameter int ADDR_W = 32,
  parameter int DATA_W = 64,
  parameter int ID_W   = 4,
  parameter int USER_W = 1
) extends uvm_env;

  typedef axi4_seq_item#(ADDR_W, DATA_W, ID_W, USER_W) item_t;

  `uvm_component_param_utils(Environment#(ADDR_W, DATA_W, ID_W, USER_W))

  axi4_cfg           #(ADDR_W, DATA_W, ID_W, USER_W) cfg;
  axi4_master_agent  #(ADDR_W, DATA_W, ID_W, USER_W) m_agent;
  axi4_slave_agent   #(ADDR_W, DATA_W, ID_W, USER_W) s_agent;
  axi4_scoreboard    #(ADDR_W, DATA_W, ID_W, USER_W) sb;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(axi4_cfg#(ADDR_W,DATA_W,ID_W,USER_W))::get(
          this, "", "cfg", cfg))
      `uvm_fatal("Environment", "cfg non trovata")
    uvm_config_db#(axi4_cfg#(ADDR_W,DATA_W,ID_W,USER_W))::set(this, "*", "cfg", cfg);

    m_agent = axi4_master_agent#(ADDR_W, DATA_W, ID_W, USER_W)::type_id::create("m_agent", this);
    s_agent = axi4_slave_agent #(ADDR_W, DATA_W, ID_W, USER_W)::type_id::create("s_agent", this);
    sb      = axi4_scoreboard   #(ADDR_W, DATA_W, ID_W, USER_W)::type_id::create("sb",      this);
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    m_agent.ap.connect(sb.imp);
  endfunction

endclass