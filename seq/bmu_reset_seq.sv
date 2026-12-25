// ============================================================================
// File        : bmu_reset_seq.sv
// Description : Mid-test reset. Sends a valid operation, asserts reset for
//               `rst_cycles` cycles, then checks recovery with new traffic.
//               Expected (spec section 3): valid_o = 0 and rd_o = 0 while
//               rst_n = 0, normal 1-cycle latency afterwards.
// ============================================================================

class bmu_reset_seq extends bmu_base_seq;

  //1. Registration
  `uvm_object_utils(bmu_reset_seq)

  //2. Knobs
  int unsigned rst_cycles = 2;

  //3. Constructor
  function new(string name = "bmu_reset_seq");
    super.new(name);
  endfunction : new

  //4. Body
  task body();
    bmu_seq_item item;

    // a valid result in the output register before reset
    send_op(BMU_XNOR, 32'h1234_5678, 32'h0000_0000);

    // reset cycles (valid_i = 1 on purpose: must be ignored during reset)
    repeat (rst_cycles) begin
      item = bmu_seq_item::type_id::create("item");
      start_item(item);
      if (!item.randomize() with { rst_n == 1'b0; valid == 1'b1; })
        `uvm_error(get_type_name(), "randomize failed")
      finish_item(item);
    end

    // one more reset cycle, this time with valid_i = 0
    item = bmu_seq_item::type_id::create("item");
    start_item(item);
    if (!item.randomize() with { rst_n == 1'b0; valid == 1'b0; })
      `uvm_error(get_type_name(), "randomize failed")
    finish_item(item);

    // idle right after reset: rd_o must hold the reset value 0
    send_idle(2);

    // recovery
    send_op(BMU_SH1ADD, 32'h0000_0005, 32'h0000_0003);
    send_op(BMU_REV8,   32'h1234_5678, 32'h0000_0000);
    send_idle(1);
  endtask : body

endclass : bmu_reset_seq
