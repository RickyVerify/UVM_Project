//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_Types_pkg.sv
//Created by   : name_surname
//Description  : Tipi comuni a tutti gli agenti AXI4
//Revision     : 1.0.0
//**************************************************************************

package AXI4_Types_pkg;

    typedef enum bit       {AXI_READ = 1'b0, AXI_WRITE = 1'b1}                  axi4_dir_e;
    typedef enum bit [1:0] {AXI_BURST_FIXED = 2'b00, AXI_BURST_INCR = 2'b01,
                            AXI_BURST_WRAP  = 2'b10}                             axi4_burst_e;
    typedef enum bit [1:0] {AXI_RESP_OKAY   = 2'b00, AXI_RESP_EXOKAY = 2'b01,
                            AXI_RESP_SLVERR = 2'b10, AXI_RESP_DECERR = 2'b11}    axi4_resp_e;
    typedef enum bit       {AXI_MASTER = 1'b0, AXI_SLAVE = 1'b1}                 axi4_role_e;

endpackage : AXI4_Types_pkg
