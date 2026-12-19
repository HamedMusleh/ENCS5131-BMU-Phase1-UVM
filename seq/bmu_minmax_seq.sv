// ============================================================================
// File        : bmu_minmax_seq.sv
// Description : MIN / MAX / MINU / MAXU directed cases:
//                 - every sign combination (+,+) (+,-) (-,+) (-,-)
//                 - rs1 == rs2
//                 - signed vs unsigned disagreement (0x80000000 vs 0x7FFFFFFF,
//                   0xFFFFFFFF vs 0x00000000)
//                 - swapped operand order for every pair
// ============================================================================

class bmu_minmax_seq extends bmu_base_seq;

  //1. Registration
  `uvm_object_utils(bmu_minmax_seq)

  //2. Constructor
  function new(string name = "bmu_minmax_seq");
    super.new(name);
  endfunction : new

  //3. Body
  task body();
    bmu_op_e   ops[]  = '{BMU_MIN, BMU_MAX, BMU_MINU, BMU_MAXU};
    bit [31:0] a[]    = '{32'h0000_0001, 32'h0000_0005, 32'hFFFF_FFFF, 32'h8000_0000,
                          32'h7FFF_FFFF, 32'h0000_0000, 32'hFFFF_FFFB, 32'h1234_5678};
    bit [31:0] b[]    = '{32'h0000_0002, 32'hFFFF_FFFB, 32'h0000_0005, 32'h7FFF_FFFF,
                          32'h8000_0000, 32'hFFFF_FFFF, 32'hFFFF_FFFE, 32'h1234_5678};
    bit [31:0] r;

    foreach (ops[k]) begin
      foreach (a[i]) begin
        send_op(ops[k], a[i], b[i]);   // listed order
        send_op(ops[k], b[i], a[i]);   // swapped order
      end
      // equal operands
      r = $urandom();
      send_op(ops[k], r, r);
      // random signed pairs
      repeat (20) send_rand_op(ops[k]);
    end
  endtask : body

endclass : bmu_minmax_seq
