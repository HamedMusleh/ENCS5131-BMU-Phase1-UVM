// ============================================================================
// File        : bmu_seq_item.sv
// Description : BMU transaction.
//
//   Stimulus fields (randomized):
//     rst_n  : 0 -> the driver asserts reset for this cycle
//     valid  : value driven on valid_i
//     op     : value driven on op_i
//     rs1    : value driven on rs1_i
//     rs2    : value driven on rs2_i
//
//   Response fields (filled by the monitor, one cycle later):
//     valid_o : DUT valid_o sampled 1 cycle after the inputs
//     rd      : DUT rd_o    sampled 1 cycle after the inputs
//
//   Monitor convention: rst_n = 0 in a monitored item means the outputs were
//   sampled while reset was active (expected valid_o = 0, rd = 0).
// ============================================================================

class bmu_seq_item extends uvm_sequence_item;

  //1. Registration
  `uvm_object_utils(bmu_seq_item)

  //2. Stimulus fields
  rand bit          rst_n;
  rand bit          valid;
  rand bmu_op_e     op;
  rand bit [31:0]   rs1;
  rand bit [31:0]   rs2;

  //3. Response fields (4-state, so X / Z on the DUT outputs is not hidden)
  logic             valid_o;
  logic [31:0]      rd;

  //4. Constructor
  function new(string name = "bmu_seq_item");
    super.new(name);
  endfunction : new

  //5. Constraints (each one can be switched off with constraint_mode(0))

  // No reset unless a sequence asks for it
  constraint c_no_reset { soft rst_n == 1'b1; }

  // Mostly valid transactions, some idle cycles
  constraint c_valid    { valid dist {1'b1 := 9, 1'b0 := 1}; }

  // All real operations equally likely, NOP rarely
  constraint c_op       { op dist { [BMU_SH1ADD:BMU_BEXT] :/ 95, BMU_NOP := 5 }; }

  // Bias operands towards the boundary values from the specification.
  // The ranges cover the full 32-bit space, so inline constraints never fail.
  constraint c_rs1_corner {
    rs1 dist {
      32'h0000_0000                 := 8,
      32'h0000_0001                 := 6,
      32'h7FFF_FFFF                 := 6,
      32'h8000_0000                 := 6,
      32'hFFFF_FFFF                 := 8,
      [32'h0000_0002:32'h7FFF_FFFE] :/ 33,
      [32'h8000_0001:32'hFFFF_FFFE] :/ 33
    };
  }

  constraint c_rs2_corner {
    rs2 dist {
      32'h0000_0000                 := 8,
      32'h0000_0001                 := 6,
      32'h7FFF_FFFF                 := 6,
      32'h8000_0000                 := 6,
      32'hFFFF_FFFF                 := 8,
      [32'h0000_0002:32'h7FFF_FFFE] :/ 33,
      [32'h8000_0001:32'hFFFF_FFFE] :/ 33
    };
  }

  //6. Shift amount helper (bits [4:0] of rs2)
  function bit [4:0] shamt();
    return rs2[4:0];
  endfunction : shamt

  //7. do_copy
  virtual function void do_copy(uvm_object rhs);
    bmu_seq_item rhs_;
    if (!$cast(rhs_, rhs)) begin
      `uvm_fatal(get_type_name(), "do_copy: cast failed")
    end
    super.do_copy(rhs);
    rst_n   = rhs_.rst_n;
    valid   = rhs_.valid;
    op      = rhs_.op;
    rs1     = rhs_.rs1;
    rs2     = rhs_.rs2;
    valid_o = rhs_.valid_o;
    rd      = rhs_.rd;
  endfunction : do_copy

  //8. do_compare
  virtual function bit do_compare(uvm_object rhs, uvm_comparer comparer);
    bmu_seq_item rhs_;
    if (!$cast(rhs_, rhs)) begin
      `uvm_error(get_type_name(), "do_compare: cast failed")
      return 0;
    end
    return super.do_compare(rhs, comparer) &&
           (rst_n   == rhs_.rst_n)   &&
           (valid   == rhs_.valid)   &&
           (op      == rhs_.op)      &&
           (rs1     == rhs_.rs1)     &&
           (rs2     == rhs_.rs2)     &&
           (valid_o === rhs_.valid_o) &&
           (rd      === rhs_.rd);
  endfunction : do_compare

  //9. convert2string
  virtual function string convert2string();
    return $sformatf("rst_n=%0b valid_i=%0b op=%-10s rs1=0x%08h rs2=0x%08h | valid_o=%0b rd=0x%08h",
                     rst_n, valid, op.name(), rs1, rs2, valid_o, rd);
  endfunction : convert2string

  //10. do_print (so item.print() / sprint() also work)
  virtual function void do_print(uvm_printer printer);
    super.do_print(printer);
    printer.print_field_int("rst_n",   rst_n,   1,  UVM_BIN);
    printer.print_field_int("valid",   valid,   1,  UVM_BIN);
    printer.print_string   ("op",      op.name());
    printer.print_field_int("rs1",     rs1,     32, UVM_HEX);
    printer.print_field_int("rs2",     rs2,     32, UVM_HEX);
    printer.print_field_int("valid_o", valid_o, 1,  UVM_BIN);
    printer.print_field_int("rd",      rd,      32, UVM_HEX);
  endfunction : do_print

endclass : bmu_seq_item
