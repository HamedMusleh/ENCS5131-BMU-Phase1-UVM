// ============================================================================
// File        : bmu_corner_seq.sv
// Description : Directed corner cases: EVERY operation is applied to EVERY
//               pair of corner values (rs1 x rs2), back-to-back.
//               23 ops x 11 x 11 = 2783 transactions.
// ============================================================================

class bmu_corner_seq extends bmu_base_seq;

  //1. Registration
  `uvm_object_utils(bmu_corner_seq)

  //2. Constructor
  function new(string name = "bmu_corner_seq");
    super.new(name);
  endfunction : new

  //3. Body
  task body();
    bmu_op_e op;
    op = op.first();
    forever begin
      foreach (corner_vals[i])
        foreach (corner_vals[j])
          send_op(op, corner_vals[i], corner_vals[j]);
      if (op == op.last()) break;
      op = op.next();
    end
  endtask : body

endclass : bmu_corner_seq
