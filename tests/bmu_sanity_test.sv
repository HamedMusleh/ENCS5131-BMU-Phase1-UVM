// ============================================================================
// File        : bmu_sanity_test.sv
// Description : Task 3 - Sanity sequence check.
//
//   Runs bmu_sanity_seq and compares what the MONITOR captured, cycle by
//   cycle, with the table in docs/sanity_sequence_expected.txt.
//   This checks the interface / clocking blocks / driver / monitor timing,
//   independently of the scoreboard.
// ============================================================================

class bmu_sanity_checker extends uvm_subscriber #(bmu_seq_item);

  //1. Registration
  `uvm_component_utils(bmu_sanity_checker)

  //2. Expected table (valid_o, rd_o) for the 11 sanity cycles
  bit        exp_valid[11] = '{1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0};
  bit [31:0] exp_rd[11]    = '{32'h0000_000D, 32'h0000_0017, 32'h00FF_0000, 32'hFFFF_00FF,
                               32'hFFFF_FFFF, 32'h0000_000C, 32'h0000_0010, 32'h0000_0020,
                               32'h0000_0000, 32'h7856_3412, 32'h7856_3412};
  string     note[11]      = '{"SH1ADD (5<<1)+3", "SH2ADD (5<<2)+3", "ANDN a&~b", "ORN a|~b",
                               "XNOR ~(a^b)", "CLZ bit 19", "CPOP 16 ones", "BSET bit 5",
                               "BINV bit 5", "REV8 byte swap", "idle (hold)"};

  int  idx      = 0;
  bit  started  = 0;
  int  n_pass   = 0;
  int  n_fail   = 0;

  //3. Constructor
  function new(string name = "bmu_sanity_checker", uvm_component parent);
    super.new(name, parent);
  endfunction : new

  //4. Called by the monitor for every cycle
  function void write(bmu_seq_item t);
    bit ok;
    // skip the idle cycles before the first sanity transaction
    if (!started) begin
      if (!(t.rst_n && t.valid)) return;
      started = 1;
    end
    if (idx >= 11) return;

    ok = (t.valid_o == exp_valid[idx]) && (t.rd == exp_rd[idx]);
    if (ok) n_pass++; else n_fail++;

    if (ok)
      `uvm_info("SANITY", $sformatf("Cycle %2d | %-16s | %s | expected valid_o=%0b rd=0x%08h -> MATCH",
                idx + 1, note[idx], t.convert2string(), exp_valid[idx], exp_rd[idx]), UVM_NONE)
    else
      `uvm_error("SANITY", $sformatf("Cycle %2d | %-16s | %s | expected valid_o=%0b rd=0x%08h -> MISMATCH",
                idx + 1, note[idx], t.convert2string(), exp_valid[idx], exp_rd[idx]))
    idx++;
  endfunction : write

  //5. Summary
  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    if (idx < 11)
      `uvm_error("SANITY", $sformatf("Only %0d of 11 sanity cycles were observed", idx))
    `uvm_info("SANITY", $sformatf("Sanity summary: %0d match, %0d mismatch (of 11)", n_pass, n_fail), UVM_NONE)
  endfunction : report_phase

endclass : bmu_sanity_checker


class bmu_sanity_test extends bmu_base_test;

  //1. Registration
  `uvm_component_utils(bmu_sanity_test)

  //2. Sanity checker
  bmu_sanity_checker sanity_chk;

  //3. Constructor
  function new(string name = "bmu_sanity_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction : new

  //4. Build Phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sanity_chk = bmu_sanity_checker::type_id::create("sanity_chk", this);
  endfunction : build_phase

  //5. Connect Phase
  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    env.agent.monitor.monitor_port.connect(sanity_chk.analysis_export);
  endfunction : connect_phase

  //6. Sequence
  virtual function uvm_sequence_base get_seq();
    return bmu_sanity_seq::type_id::create("sanity_seq");
  endfunction : get_seq

endclass : bmu_sanity_test
