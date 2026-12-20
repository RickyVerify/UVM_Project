//***************************************************************************
//Project    : My_Project
//Filename   : Config.sv
//Created by : name_surname
//Revision   : 1.0.0
//**************************************************************************

class Config #(parameter int ADDR_W = 32,
               parameter int DATA_W = 64,
               parameter int ID_W   = 4 ,
               parameter int USER_W = 1
             ) extends uvm_object;

    `uvm_object_param_utils(Config#(ADDR_W, DATA_W, ID_W, USER_W))

    virtual axi4_if #(ADDR_W, DATA_W, ID_W, USER_W).MASTER m_vif;
    virtual axi4_if #(ADDR_W, DATA_W, ID_W, USER_W).SLAVE  s_vif;

    // Latenze di risposta (in cicli di clock)
    int unsigned b_latency  = 1;
    int unsigned r_latency  = 1;

    // Se 1 il monitor master pubblica item a ogni burst completato
    bit enable_coverage = 1'b0;

    function new(string name = "Config");
      super.new(name);
    endfunction

endclass : Config
