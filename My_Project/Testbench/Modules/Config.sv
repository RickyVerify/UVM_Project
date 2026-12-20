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

    // Enable/disable Scoreboard
    bit enable_scoreboard = 1;

    // Enable/disable coverage
    bit enable_coverage = 1;

    // Number of transaction
    int unsigned num_transactions = 10;

    // Tempo di attesa a fine test (ns) per completare le transazioni in volo
    int unsigned drain_time_ns = 1000;

endclass : Config
