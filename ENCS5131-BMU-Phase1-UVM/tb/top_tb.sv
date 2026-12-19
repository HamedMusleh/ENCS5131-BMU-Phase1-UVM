// ============================================================================
// File        : top_tb.sv
// Description : Top-level testbench.
//   - 100 MHz clock (10 ns period), rising edges at 10, 20, 30 ... ns
//   - reset is driven by the driver (low from t=0, released at 25 ns)
//   - DUT bmu_top connected through bmu_if
//   - test selected with +UVM_TESTNAME=<test>
// ============================================================================

`timescale 1ns/1ps

`include "uvm_macros.svh"
import uvm_pkg::*;
import bmu_pkg::*;

// Agent
`include "agents/bmu_seq_item.sv"
`include "agents/bmu_sequencer.sv"
`include "agents/bmu_driver.sv"
`include "agents/bmu_monitor.sv"
`include "agents/bmu_agent.sv"

// Sequences
`include "seq/bmu_base_seq.sv"
`include "seq/bmu_sanity_seq.sv"
`include "seq/bmu_random_seq.sv"
`include "seq/bmu_corner_seq.sv"
`include "seq/bmu_shamt_sweep_seq.sv"
`include "seq/bmu_count_seq.sv"
`include "seq/bmu_minmax_seq.sv"
`include "seq/bmu_ext_addr_seq.sv"
`include "seq/bmu_pipeline_seq.sv"
`include "seq/bmu_reset_seq.sv"
`include "seq/bmu_regression_seq.sv"

// Environment (scoreboard / coverage are added here)
`include "env/bmu_env.sv"

// Tests
`include "tests/bmu_test.sv"
`include "tests/bmu_sanity_test.sv"


module top_tb;

  //1. Clock: starts high so the first rising edge after t=0 is at 10 ns
  logic clk;
  initial begin
    clk = 1'b1;
    forever #5ns clk = ~clk;
  end

  //2. Interface
  bmu_if intf (.clk(clk));

  //3. DUT
  bmu_top dut (
    .clk     (intf.clk),
    .rst_n   (intf.rst_n),
    .valid_i (intf.valid_i),
    .op_i    (intf.op_i),
    .rs1_i   (intf.rs1_i),
    .rs2_i   (intf.rs2_i),
    .valid_o (intf.valid_o),
    .rd_o    (intf.rd_o)
  );

  //4. Pass the interface to the UVM components
  initial begin
    uvm_config_db#(virtual bmu_if)::set(null, "*", "vif", intf);
  end

  //5. Start the test (+UVM_TESTNAME selects it, sanity by default)
  initial begin
    run_test("bmu_sanity_test");
  end

  //6. Safety timeout
  initial begin
    #5ms;
    `uvm_fatal("TOP_TB", "Simulation timeout")
  end

  //7. Waveforms for Verdi (compile with +define+DUMP_FSDB)
`ifdef DUMP_FSDB
  initial begin
    $fsdbDumpfile("bmu.fsdb");
    $fsdbDumpvars(0, top_tb);
  end
`endif

endmodule : top_tb
