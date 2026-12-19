// ============================================================================
// File        : bmu_if.sv
// Description : Interface between the UVM testbench and the BMU DUT.
//               - drv_cb : clocking block used by the driver  (drives inputs)
//               - mon_cb : clocking block used by the monitor (samples all)
//
// Timing notes:
//   * Inputs are sampled with #1step, i.e. the value just before the rising
//     edge, which is exactly the value the DUT flops capture on that edge.
//   * Outputs are driven 2ns after the rising edge (same skew as the lab).
// ============================================================================

interface bmu_if (input logic clk);

  import bmu_pkg::*;

  // Reset (driven by the driver, active-low, asynchronous)
  logic         rst_n;

  // DUT inputs
  logic         valid_i;
  bmu_op_e      op_i;
  logic [31:0]  rs1_i;
  logic [31:0]  rs2_i;

  // DUT outputs
  logic         valid_o;
  logic [31:0]  rd_o;

  // 1. Driver clocking block
  clocking drv_cb @(posedge clk);
    default input #1step output #2ns;
    output rst_n;
    output valid_i;
    output op_i;
    output rs1_i;
    output rs2_i;
    input  valid_o;
    input  rd_o;
  endclocking : drv_cb

  // 2. Monitor clocking block (passive: inputs only)
  clocking mon_cb @(posedge clk);
    default input #1step;
    input rst_n;
    input valid_i;
    input op_i;
    input rs1_i;
    input rs2_i;
    input valid_o;
    input rd_o;
  endclocking : mon_cb

  // 3. Modports
  modport DRV (clocking drv_cb, input clk, output rst_n);
  modport MON (clocking mon_cb, input clk);
  modport DUT (input clk, rst_n, valid_i, op_i, rs1_i, rs2_i,
               output valid_o, rd_o);

endinterface : bmu_if
