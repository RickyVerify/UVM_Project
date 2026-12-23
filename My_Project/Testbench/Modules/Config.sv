//***************************************************************************
//Project      : My_Project
//Filename     : Config.sv
//Created by   : name_surname
//Revision     : 1.0.0
//**************************************************************************

class Config extends uvm_object;
    `uvm_object_utils(Config)

    function new (string name = "Config");
        super.new(name);
    endfunction

    //-----------------------------------------------------------------------
    // CONFIGURAZIONE GENERALE DEL TESTBENCH
    //-----------------------------------------------------------------------
    bit          enable_scoreboard = 1;    // 1 = crea lo scoreboard (controllo automatico dei dati)
    bit          enable_coverage   = 1;    // 1 = abilita la coverage negli agenti
    int unsigned num_transactions  = 10;   // Numero di transazioni della sequenza di test
    int unsigned drain_time_ns     = 1000; // Attesa a fine test per far finire le transazioni in volo

endclass : Config
