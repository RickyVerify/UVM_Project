//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_Lite_TEST_01_Sequence.sv
//Created by   : name_surname
//Description  : Test description
//Revision     : 1.0.0
//Requirements : TBD
//**************************************************************************

class AXI4_Lite_TEST_01_Sequence #(parameter int ADDR_W = 32,
                                   parameter int DATA_W = 64,
                                   parameter int ID_W   = 4 ,
                                   parameter int USER_W = 1
                                 ) extends AXI4_Lite_Tasks #(ADDR_W, DATA_W, ID_W, USER_W);

    `uvm_object_param_utils(AXI4_Lite_TEST_01_Sequence#(ADDR_W, DATA_W, ID_W, USER_W))

    rand int unsigned n_tx = 20;

    function new(string name = "AXI4_Lite_TEST_01_Sequence");
        super.new(name);
    endfunction

    integer num_transactions = 10;
    rand bit [ADDR_W-1:0] a      ;
    rand int unsigned     nbeats ;

    virtual task body();
        bit [DATA_W-1:0] payload[];
        bit [DATA_W-1:0] rdata  [];

        for (int i = 0; i < n_tx; i++) begin
            bit [ADDR_W-1:0] a;
            int unsigned     nbeats;
            void'(randomize() with {a      inside {[0:ADDR_W'hFFFF]};
                                    nbeats inside {[1:8]};
                                  });

            if (($urandom % 2) == 0) begin
                payload[] = new[nbeats];
                foreach (payload[j])
                    payload[j] = $urandom;

                write_burst(a, payload);
            end
            else begin
                read_burst(a, nbeats, rdata);
            end
        end
    endtask
endclass : AXI4_Lite_TEST_01_Sequence
