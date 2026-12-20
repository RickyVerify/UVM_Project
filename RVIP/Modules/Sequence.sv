class Sequence extends AXI4_Lite_Tasks;
    `uvm_object_utils(Sequence)

    function new(string name = "Sequence");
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

endclass : Sequence
