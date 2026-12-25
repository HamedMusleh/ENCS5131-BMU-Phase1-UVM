// ============================================================================
// File        : bmu_scoreboard.sv
// Description : Scoreboard with a golden predictor written from the BMU
//               specification (docs/BMU_Phase1_Specification.md).
//
//   Receives one bmu_seq_item per clock cycle from the monitor and checks:
//     - reset cycle   (rst_n = 0)  : valid_o = 0, rd = 0, held value cleared
//     - valid cycle   (valid = 1)  : valid_o = 1, rd = predict(op, rs1, rs2),
//                                    held value updated to that result
//     - idle cycle    (valid = 0)  : valid_o = 0, rd = held value (hold rule)
//
//   Errors are counted per kind (an op name, "HOLD" or "RESET"). Only the
//   first MAX_PRINT errors of each kind are printed; every error is counted.
// ============================================================================

class bmu_scoreboard extends uvm_scoreboard;

  //1. Registration
  `uvm_component_utils(bmu_scoreboard)

  //2. Analysis port (receives the monitor items)
  uvm_analysis_imp #(bmu_seq_item, bmu_scoreboard) scoreboard_port;

  //3. Settings
  localparam int MAX_PRINT = 5;

  //4. State
  bit [31:0]        held;                    // expected rd_o while valid_i = 0
  int unsigned      n_checked = 0;
  int unsigned      n_pass    = 0;
  int unsigned      n_fail    = 0;
  int unsigned      n_fail_kind [string];    // failures per kind (all of them)
  int unsigned      n_print_kind[string];    // errors printed per kind

  //5. Constructor
  function new(string name = "bmu_scoreboard", uvm_component parent);
    super.new(name, parent);
  endfunction : new

  //6. Build Phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    scoreboard_port = new("scoreboard_port", this);
  endfunction : build_phase

  //7. Golden predictor: result of one valid operation (spec section 4 and 5)
  function bit [31:0] predict(bmu_op_e op, bit [31:0] rs1, bit [31:0] rs2);
    bit [4:0]  sh;
    bit [31:0] mask;
    sh   = rs2[4:0];
    mask = 32'h1 << sh;

    case (op)
      // Zba: (rs1 << n) + rs2, wraps modulo 2^32
      BMU_SH1ADD: return (rs1 << 1) + rs2;
      BMU_SH2ADD: return (rs1 << 2) + rs2;
      BMU_SH3ADD: return (rs1 << 3) + rs2;

      // Zbb: logical with inverted operand
      BMU_ANDN:   return rs1 & ~rs2;
      BMU_ORN:    return rs1 | ~rs2;
      BMU_XNOR:   return ~(rs1 ^ rs2);

      // Zbb: counts (CLZ/CTZ of zero = 32)
      BMU_CLZ:    return count_leading_zeros(rs1);
      BMU_CTZ:    return count_trailing_zeros(rs1);
      BMU_CPOP:   return 32'($countones(rs1));

      // Zbb: sign extension
      BMU_SEXT_B: return {{24{rs1[7]}},  rs1[7:0]};
      BMU_SEXT_H: return {{16{rs1[15]}}, rs1[15:0]};

      // Zbb: signed and unsigned min / max
      BMU_MIN:    return ($signed(rs1) < $signed(rs2)) ? rs1 : rs2;
      BMU_MAX:    return ($signed(rs1) > $signed(rs2)) ? rs1 : rs2;
      BMU_MINU:   return (rs1 < rs2) ? rs1 : rs2;
      BMU_MAXU:   return (rs1 > rs2) ? rs1 : rs2;

      // Zbb: rotates (shift amount = rs2[4:0]; shamt 0 returns rs1)
      BMU_ROL:    return (sh == 0) ? rs1 : ((rs1 << sh) | (rs1 >> (32 - sh)));
      BMU_ROR:    return (sh == 0) ? rs1 : ((rs1 >> sh) | (rs1 << (32 - sh)));

      // Zbb: byte reverse
      BMU_REV8:   return {rs1[7:0], rs1[15:8], rs1[23:16], rs1[31:24]};

      // Zbs: single bit at index rs2[4:0]
      BMU_BSET:   return rs1 | mask;
      BMU_BCLR:   return rs1 & ~mask;
      BMU_BINV:   return rs1 ^ mask;
      BMU_BEXT:   return 32'(rs1[sh]);

      // Control
      BMU_NOP:    return 32'h0;

      default:    return 32'h0;
    endcase
  endfunction : predict

  //8. Helpers for CLZ / CTZ
  function bit [31:0] count_leading_zeros(bit [31:0] v);
    bit [31:0] n = 0;
    for (int i = 31; i >= 0; i--) begin
      if (v[i]) return n;
      n++;
    end
    return 32;
  endfunction : count_leading_zeros

  function bit [31:0] count_trailing_zeros(bit [31:0] v);
    bit [31:0] n = 0;
    for (int i = 0; i < 32; i++) begin
      if (v[i]) return n;
      n++;
    end
    return 32;
  endfunction : count_trailing_zeros

  //9. Check one monitor item (called by the monitor for every cycle)
  function void write(bmu_seq_item t);
    bit        exp_valid;
    bit [31:0] exp_rd;
    string     kind;

    if (!t.rst_n) begin
      exp_valid = 1'b0;
      exp_rd    = 32'h0;
      kind      = "RESET";
      held      = 32'h0;
    end
    else if (t.valid) begin
      exp_valid = 1'b1;
      exp_rd    = predict(t.op, t.rs1, t.rs2);
      kind      = t.op.name();
      held      = exp_rd;
    end
    else begin
      exp_valid = 1'b0;
      exp_rd    = held;
      kind      = "HOLD";
    end

    n_checked++;
    if (t.valid_o === exp_valid && t.rd === exp_rd) begin
      n_pass++;
    end
    else begin
      n_fail++;
      n_fail_kind[kind]++;
      if (n_print_kind[kind] < MAX_PRINT) begin
        n_print_kind[kind]++;
        `uvm_error(get_type_name(), $sformatf(
          "[%s] op=%s rs1=0x%08h rs2=0x%08h valid_i=%0b | expected valid_o=%0b rd=0x%08h, actual valid_o=%0b rd=0x%08h",
          kind, t.op.name(), t.rs1, t.rs2, t.valid,
          exp_valid, exp_rd, t.valid_o, t.rd))
      end
    end
  endfunction : write

  //10. Report Phase
  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    if (n_checked == 0)
      `uvm_error(get_type_name(), "Nothing was checked: the scoreboard received no transactions")

    `uvm_info(get_type_name(), $sformatf(
      "Scoreboard: %0d checked, %0d passed, %0d failed",
      n_checked, n_pass, n_fail), UVM_NONE)

    if (n_fail > 0) begin
      `uvm_info(get_type_name(), "Failures per kind:", UVM_NONE)
      foreach (n_fail_kind[k])
        `uvm_info(get_type_name(), $sformatf("  %-10s %0d failed (%0d printed)",
          k, n_fail_kind[k], n_print_kind[k]), UVM_NONE)
    end
  endfunction : report_phase

endclass : bmu_scoreboard
