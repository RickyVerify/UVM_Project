//***************************************************************************
//Project      : My_Project
//Filename     : AXI4_Lite_TEST_03_Sequence.sv
//Created by   : name_surname
//Description  : Test description
//Revision     : 1.0.0
//Requirements : TBD
//**************************************************************************

class AXI4_Lite_TEST_03_Sequence extends AXI4_Lite_Tasks;
    `uvm_object_utils(AXI4_Lite_TEST_03_Sequence)

    function new(string name = "AXI4_Lite_TEST_03_Sequence");
        super.new(name);
    endfunction

    integer num_transactions = 10;

    virtual task body();
        AXI4_Lite_Sequence_Item item;

        repeat (num_transactions) begin
            item = AXI4_Lite_Sequence_Item::type_id::create("item");
            start_item(item);
            if (!item.randomize())
                `uvm_fatal("RAND_FAIL", "Rand FAIL")

            finish_item(item);
        end
    endtask

endclass : AXI4_Lite_TEST_03_Sequence
