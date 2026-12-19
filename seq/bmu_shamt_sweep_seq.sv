// ============================================================================
// File        : bmu_shamt_sweep_seq.sv
// Description : Shift-amount / bit-index sweep (Task 4: 100% shamt coverage).
//               For ROL, ROR, BSET, BCLR, BINV, BEXT and every shamt 0..31:
//                 - several rs1 patterns (all ones, all zeros, single bits,
//                   alternating, random)
//                 - rs2[31:5] filled with random garbage, because the spec
//                   says only rs2[4:0] may be used
// ============================================================================

class bmu_shamt_sweep_seq extends bmu_base_seq;

  //1. Registration
  `uvm_object_utils(bmu_shamt_sweep_seq)

  //2. Constructor
  function new(string name = "bmu_shamt_sweep_seq");
    super.new(name);
  endfunction : new

  //3. Body
  task body();
    bmu_op_e   ops[]  = '{BMU_ROL, BMU_ROR, BMU_BSET, BMU_BCLR, BMU_BINV, BMU_BEXT};
    bit [31:0] pats[] = '{32'hFFFF_FFFF, 32'h0000_0000, 32'h8000_0001,
                          32'hAAAA_AAAA, 32'h5555_5555, 32'h1234_5678};
    bit [31:0] rs2;

    foreach (ops[k]) begin
      for (int s = 0; s < 32; s++) begin
        // clean index (upper bits zero)
        foreach (pats[p]) send_op(ops[k], pats[p], 32'(s));

        // same index with garbage in rs2[31:5]
        rs2 = {27'($urandom_range(32'h07FF_FFFF, 1)), 5'(s)};
        send_op(ops[k], $urandom(), rs2);

        // single bit at exactly the selected position (and its inverse)
        send_op(ops[k], 32'h1 << s,    32'(s));
        send_op(ops[k], ~(32'h1 << s), 32'(s));
      end
    end
  endtask : body

endclass : bmu_shamt_sweep_seq
