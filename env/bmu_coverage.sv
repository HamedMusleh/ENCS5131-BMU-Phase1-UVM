// ============================================================================
// File        : bmu_coverage.sv
// Description : Functional coverage subscriber (Task 4 of the assignment).
//
//   Receives one bmu_seq_item per clock cycle from the monitor. The fields
//   are copied into t_* members first, then each covergroup is sampled:
//
//   cg_reset  : every cycle            reset asserted / released, valid during reset
//   cg_op     : valid, not in reset    all 22 operations + NOP
//   cg_shamt  : valid, not in reset    shift amount 0..31 x {ROL,ROR,BSET,BCLR,BINV,BEXT}
//   cg_corner : valid, not in reset    corner values of rs1 x all ops,
//                                      corner values of rs2 x ops that use rs2
//   cg_sign   : valid, not in reset    {MIN,MAX,MINU,MAXU} x sign(rs1) x sign(rs2),
//                                      and {MIN,MAX,MINU,MAXU} x (rs1 == rs2)
//   cg_pipe   : every non-reset cycle  back-to-back, idle between valids,
//                                      idle run lengths (long idle)
// ============================================================================

class bmu_coverage extends uvm_subscriber #(bmu_seq_item);

  //1. Registration
  `uvm_component_utils(bmu_coverage)

  //2. Current sample (copied from the item in write())
  bit          t_rst_n;
  bit          t_valid;
  bmu_op_e     t_op;
  bit [31:0]   t_rs1;
  bit [31:0]   t_rs2;
  bit [4:0]    t_shamt;
  bit          t_rs1_neg;
  bit          t_rs2_neg;
  bit          t_eq;            // rs1 == rs2

  //3. Pipeline state
  bit          prev_valid;      // valid_i of the previous non-reset cycle
  int          idle_run;        // consecutive idle cycles so far
  int          gap_len;         // idle cycles between the last two valids
  bit          reset_seen;

  //4. Covergroups (instantiated in the constructor)

  // Reset
  covergroup cg_reset;
    cp_rst : coverpoint t_rst_n {
      bins in_reset = {0};
      bins running  = {1};
    }
    cp_rst_valid : coverpoint t_valid {
      bins valid_1 = {1};
      bins valid_0 = {0};
    }
    x_rst_valid : cross cp_rst, cp_rst_valid;
  endgroup

  // All operations
  covergroup cg_op;
    cp_op : coverpoint t_op {
      bins ops[] = {[BMU_SH1ADD:BMU_BEXT], BMU_NOP};
    }
  endgroup

  // Shift amount 0..31 for rotate and single-bit operations
  covergroup cg_shamt;
    cp_shamt : coverpoint t_shamt {
      bins sh[] = {[0:31]};
    }
    cp_shop : coverpoint t_op {
      bins shift_ops[] = {BMU_ROL, BMU_ROR, BMU_BSET, BMU_BCLR, BMU_BINV, BMU_BEXT};
    }
    x_shamt_op : cross cp_shamt, cp_shop;
  endgroup

  // Corner values
  covergroup cg_corner;
    cp_rs1c : coverpoint t_rs1 {
      bins zero    = {32'h0000_0000};
      bins one     = {32'h0000_0001};
      bins max_pos = {32'h7FFF_FFFF};
      bins min_neg = {32'h8000_0000};
      bins all_1s  = {32'hFFFF_FFFF};
      bins others[] = {32'h0000_00FF, 32'h0000_FFFF, 32'hFFFF_FFFE,
                       32'h8000_0001, 32'hAAAA_AAAA, 32'h5555_5555};
    }
    cp_rs2c : coverpoint t_rs2 {
      bins zero    = {32'h0000_0000};
      bins one     = {32'h0000_0001};
      bins max_pos = {32'h7FFF_FFFF};
      bins min_neg = {32'h8000_0000};
      bins all_1s  = {32'hFFFF_FFFF};
      bins others[] = {32'h0000_00FF, 32'h0000_FFFF, 32'hFFFF_FFFE,
                       32'h8000_0001, 32'hAAAA_AAAA, 32'h5555_5555};
    }
    cp_op_all : coverpoint t_op {
      bins ops[] = {[BMU_SH1ADD:BMU_BEXT], BMU_NOP};
    }
    // only the operations that read rs2 (rs2 corners are not meaningful for the others)
    cp_op_rs2 : coverpoint t_op {
      bins rs2_ops[] = {BMU_SH1ADD, BMU_SH2ADD, BMU_SH3ADD, BMU_ANDN, BMU_ORN,
                        BMU_XNOR, BMU_MIN, BMU_MAX, BMU_MINU, BMU_MAXU,
                        BMU_ROL, BMU_ROR, BMU_BSET, BMU_BCLR, BMU_BINV, BMU_BEXT};
    }
    x_rs1_op : cross cp_rs1c, cp_op_all;
    x_rs2_op : cross cp_rs2c, cp_op_rs2;
  endgroup

  // Signs of the MIN / MAX / MINU / MAXU operands, and equal operands
  covergroup cg_sign;
    cp_minmax : coverpoint t_op {
      bins min_op  = {BMU_MIN};
      bins max_op  = {BMU_MAX};
      bins minu_op = {BMU_MINU};
      bins maxu_op = {BMU_MAXU};
    }
    cp_s1 : coverpoint t_rs1_neg {
      bins pos = {0};
      bins neg = {1};
    }
    cp_s2 : coverpoint t_rs2_neg {
      bins pos = {0};
      bins neg = {1};
    }
    x_signs : cross cp_minmax, cp_s1, cp_s2;
    cp_eq : coverpoint t_eq {
      bins equal     = {1};
      bins different = {0};
    }
    x_eq : cross cp_minmax, cp_eq;
  endgroup

  // Pipeline transitions (sampled on every non-reset cycle)
  covergroup cg_pipe;
    cp_trans : coverpoint {prev_valid, t_valid} {
      bins back_to_back  = {2'b11};
      bins valid_to_idle = {2'b10};
      bins idle_to_valid = {2'b01};
      bins idle_idle     = {2'b00};
    }
    cp_gap : coverpoint gap_len iff (t_valid) {
      bins b2b      = {0};
      bins gap_1    = {1};
      bins gap_2_4  = {[2:4]};
      bins gap_5_19 = {[5:19]};
      bins gap_long = {[20:$]};
    }
    cp_idle : coverpoint idle_run iff (!t_valid) {
      bins idle_1     = {1};
      bins idle_2_19  = {[2:19]};
      bins idle_long  = {[20:$]};
    }
  endgroup

  //5. Constructor
  function new(string name = "bmu_coverage", uvm_component parent);
    super.new(name, parent);
    cg_reset = new();
    cg_op    = new();
    cg_shamt = new();
    cg_corner = new();
    cg_sign  = new();
    cg_pipe  = new();
  endfunction : new

  //6. Sample one monitor item (called by the monitor for every cycle)
  function void write(bmu_seq_item t);
    t_rst_n   = t.rst_n;
    t_valid   = t.valid;
    t_op      = t.op;
    t_rs1     = t.rs1;
    t_rs2     = t.rs2;
    t_shamt   = t.rs2[4:0];
    t_rs1_neg = t.rs1[31];
    t_rs2_neg = t.rs2[31];
    t_eq      = (t.rs1 == t.rs2);

    cg_reset.sample();

    // reset cycle: no operation coverage, pipeline state restarts
    if (!t.rst_n) begin
      reset_seen = 1;
      prev_valid = 0;
      idle_run   = 0;
      return;
    end

    if (t.valid) begin
      cg_op.sample();
      cg_shamt.sample();
      cg_corner.sample();
      cg_sign.sample();
      gap_len  = idle_run;     // idle cycles before this valid
      idle_run = 0;
    end
    else begin
      idle_run++;
    end

    cg_pipe.sample();
    prev_valid = t.valid;
  endfunction : write

  //7. Report: coverage percentages
  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info(get_type_name(), "==================== Functional coverage ====================", UVM_NONE)
    `uvm_info(get_type_name(), $sformatf("  reset (rst_n, valid)        : %6.2f %%", cg_reset.get_coverage()),  UVM_NONE)
    `uvm_info(get_type_name(), $sformatf("  opcodes (22 ops + NOP)      : %6.2f %%", cg_op.get_coverage()),     UVM_NONE)
    `uvm_info(get_type_name(), $sformatf("  shift amount x rot/bit ops  : %6.2f %%", cg_shamt.get_coverage()),  UVM_NONE)
    `uvm_info(get_type_name(), $sformatf("  corner values                : %6.2f %%", cg_corner.get_coverage()), UVM_NONE)
    `uvm_info(get_type_name(), $sformatf("  MIN/MAX/MINU/MAXU sign+eq  : %6.2f %%", cg_sign.get_coverage()),   UVM_NONE)
    `uvm_info(get_type_name(), $sformatf("  pipeline transitions        : %6.2f %%", cg_pipe.get_coverage()),   UVM_NONE)
    `uvm_info(get_type_name(), $sformatf("  TOTAL                       : %6.2f %%", $get_coverage()),          UVM_NONE)
    `uvm_info(get_type_name(), $sformatf("  reset seen                  : %s", reset_seen ? "YES" : "NO"),      UVM_NONE)
    `uvm_info(get_type_name(), "=============================================================", UVM_NONE)
  endfunction : report_phase

endclass : bmu_coverage
