// ============================================================================
// File        : bmu_random_seq.sv
// Description : Constrained-random traffic. Uses all constraints of
//               bmu_seq_item (operand corner bias, ~10% idle cycles).
//               Set `num_txn` before starting (or via +BMU_NUM_TXN=<n>).
// ============================================================================

class bmu_random_seq extends bmu_base_seq;

  //1. Registration
  `uvm_object_utils(bmu_random_seq)

  //2. Knobs
  int unsigned num_txn = 2000;

  //3. Constructor
  function new(string name = "bmu_random_seq");
    super.new(name);
  endfunction : new

  //4. Body
  task body();
    bmu_seq_item item;
    void'($value$plusargs("BMU_NUM_TXN=%d", num_txn));
    `uvm_info(get_type_name(), $sformatf("Sending %0d random transactions", num_txn), UVM_LOW)

    repeat (num_txn) begin
      item = bmu_seq_item::type_id::create("item");
      start_item(item);
      if (!item.randomize())
        `uvm_error(get_type_name(), "randomize failed")
      finish_item(item);
    end
  endtask : body

endclass : bmu_random_seq
