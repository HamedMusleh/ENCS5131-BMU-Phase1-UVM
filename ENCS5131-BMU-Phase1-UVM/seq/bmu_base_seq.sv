// ============================================================================
// File        : bmu_base_seq.sv
// Description : Base class for all BMU sequences. Provides small helper
//               tasks so directed sequences stay short and readable.
// ============================================================================

class bmu_base_seq extends uvm_sequence #(bmu_seq_item);

  //1. Registration
  `uvm_object_utils(bmu_base_seq)

  //2. Corner values used by many sequences (spec section 5 + lab 6)
  bit [31:0] corner_vals[] = '{32'h0000_0000, 32'h0000_0001, 32'h0000_00FF,
                               32'h0000_FFFF, 32'h7FFF_FFFF, 32'h8000_0000,
                               32'h8000_0001, 32'hFFFF_FFFE, 32'hFFFF_FFFF,
                               32'hAAAA_AAAA, 32'h5555_5555};

  //3. Constructor
  function new(string name = "bmu_base_seq");
    super.new(name);
  endfunction : new

  //4. Send one valid operation with fixed operands
  task send_op(bmu_op_e op, bit [31:0] rs1, bit [31:0] rs2);
    bmu_seq_item item = bmu_seq_item::type_id::create("item");
    start_item(item);
    if (!item.randomize() with { rst_n == 1'b1; valid == 1'b1; })
      `uvm_error(get_type_name(), "randomize failed")
    item.op  = op;
    item.rs1 = rs1;
    item.rs2 = rs2;
    finish_item(item);
  endtask : send_op

  //5. Send N idle cycles (valid_i = 0, random operands on the bus)
  task send_idle(int unsigned n = 1);
    repeat (n) begin
      bmu_seq_item item = bmu_seq_item::type_id::create("item");
      start_item(item);
      if (!item.randomize() with { rst_n == 1'b1; valid == 1'b0; })
        `uvm_error(get_type_name(), "randomize failed")
      finish_item(item);
    end
  endtask : send_idle

  //6. Send one fully random valid operation of a given type
  task send_rand_op(bmu_op_e op);
    bmu_seq_item item = bmu_seq_item::type_id::create("item");
    start_item(item);
    if (!item.randomize() with { rst_n == 1'b1; valid == 1'b1; op == local::op; })
      `uvm_error(get_type_name(), "randomize failed")
    finish_item(item);
  endtask : send_rand_op

endclass : bmu_base_seq
