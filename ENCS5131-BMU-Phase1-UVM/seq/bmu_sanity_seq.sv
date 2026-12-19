// ============================================================================
// File        : bmu_sanity_seq.sv
// Description : Task 3 - the fixed sanity sequence from
//               docs/sanity_sequence_expected.txt (10 operations + 1 idle).
// ============================================================================

class bmu_sanity_seq extends bmu_base_seq;

  //1. Registration
  `uvm_object_utils(bmu_sanity_seq)

  //2. Constructor
  function new(string name = "bmu_sanity_seq");
    super.new(name);
  endfunction : new

  //3. Body
  task body();
    send_op(BMU_SH1ADD, 32'h0000_0005, 32'h0000_0003); //  1: (5<<1)+3   -> 0x0000000D
    send_op(BMU_SH2ADD, 32'h0000_0005, 32'h0000_0003); //  2: (5<<2)+3   -> 0x00000017
    send_op(BMU_ANDN,   32'hFFFF_0000, 32'hFF00_FF00); //  3: a & ~b     -> 0x00FF0000
    send_op(BMU_ORN,    32'h0000_00FF, 32'h0000_FF00); //  4: a | ~b     -> 0xFFFF00FF
    send_op(BMU_XNOR,   32'hAA55_AA55, 32'hAA55_AA55); //  5: ~(a ^ b)   -> 0xFFFFFFFF
    send_op(BMU_CLZ,    32'h0008_0000, 32'h0000_0000); //  6: bit 19     -> 0x0000000C
    send_op(BMU_CPOP,   32'h0F0F_0F0F, 32'h0000_0000); //  7: 16 ones    -> 0x00000010
    send_op(BMU_BSET,   32'h0000_0000, 32'h0000_0005); //  8: set bit 5  -> 0x00000020
    send_op(BMU_BINV,   32'h0000_0020, 32'h0000_0005); //  9: inv bit 5  -> 0x00000000
    send_op(BMU_REV8,   32'h1234_5678, 32'h0000_0000); // 10: byte swap  -> 0x78563412

    // 11: idle -> valid_o = 0, rd_o holds 0x78563412
    begin
      bmu_seq_item item = bmu_seq_item::type_id::create("item");
      start_item(item);
      item.rst_n = 1'b1;
      item.valid = 1'b0;
      item.op    = BMU_NOP;
      item.rs1   = 32'h0;
      item.rs2   = 32'h0;
      finish_item(item);
    end
  endtask : body

endclass : bmu_sanity_seq
