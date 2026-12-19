// ============================================================================
// File        : bmu_ext_addr_seq.sv
// Description : Sign-extension, byte-reverse, address-generation and logic
//               directed cases.
//                 SEXT_B : sign bit (bit 7) 0/1, bit 6 set/clear, garbage in
//                          the upper 24 bits
//                 SEXT_H : sign bit (bit 15) 0/1, bit 14 set/clear, garbage
//                          in the upper 16 bits
//                 SHxADD : small values, overflow / wrap-around mod 2^32,
//                          upper bits of rs1 shifted out
//                 REV8   : distinct byte patterns
//                 ANDN / ORN / XNOR : all zeros / all ones / alternating
// ============================================================================

class bmu_ext_addr_seq extends bmu_base_seq;

  //1. Registration
  `uvm_object_utils(bmu_ext_addr_seq)

  //2. Constructor
  function new(string name = "bmu_ext_addr_seq");
    super.new(name);
  endfunction : new

  //3. Body
  task body();
    bit [31:0] sext_b_vals[] = '{32'h0000_007F, 32'h0000_0080, 32'h0000_0040, 32'h0000_00C0,
                                 32'h0000_00FF, 32'h0000_0000, 32'hFFFF_FF7F, 32'hFFFF_FF40,
                                 32'h1234_5680, 32'hABCD_EF01};
    bit [31:0] sext_h_vals[] = '{32'h0000_7FFF, 32'h0000_8000, 32'h0000_4000, 32'h0000_C000,
                                 32'h0000_FFFF, 32'h0000_0000, 32'hFFFF_7FFF, 32'hFFFF_4000,
                                 32'h1234_8001, 32'hABCD_0123};
    bit [31:0] add_vals[]    = '{32'h0000_0000, 32'h0000_0001, 32'h0000_0005, 32'h1FFF_FFFF,
                                 32'h2000_0000, 32'h4000_0000, 32'h8000_0000, 32'hFFFF_FFFF,
                                 32'hE000_0001};
    bit [31:0] logic_vals[]  = '{32'h0000_0000, 32'hFFFF_FFFF, 32'hAAAA_AAAA, 32'h5555_5555,
                                 32'hFFFF_0000, 32'h00FF_FF00};

    // Sign extension
    foreach (sext_b_vals[i]) send_op(BMU_SEXT_B, sext_b_vals[i], $urandom());
    foreach (sext_h_vals[i]) send_op(BMU_SEXT_H, sext_h_vals[i], $urandom());

    // Address generation (every pair, all three shift amounts)
    foreach (add_vals[i])
      foreach (add_vals[j]) begin
        send_op(BMU_SH1ADD, add_vals[i], add_vals[j]);
        send_op(BMU_SH2ADD, add_vals[i], add_vals[j]);
        send_op(BMU_SH3ADD, add_vals[i], add_vals[j]);
      end

    // Byte reverse
    send_op(BMU_REV8, 32'h1234_5678, 32'h0);
    send_op(BMU_REV8, 32'h0000_00FF, 32'h0);
    send_op(BMU_REV8, 32'hFF00_0000, 32'h0);
    send_op(BMU_REV8, 32'h0102_0304, $urandom());
    repeat (10) send_rand_op(BMU_REV8);

    // Logic with inverted operand
    foreach (logic_vals[i])
      foreach (logic_vals[j]) begin
        send_op(BMU_ANDN, logic_vals[i], logic_vals[j]);
        send_op(BMU_ORN,  logic_vals[i], logic_vals[j]);
        send_op(BMU_XNOR, logic_vals[i], logic_vals[j]);
      end

    // NOP must return 0
    send_op(BMU_NOP, 32'hFFFF_FFFF, 32'hFFFF_FFFF);
    send_op(BMU_NOP, $urandom(), $urandom());
  endtask : body

endclass : bmu_ext_addr_seq
