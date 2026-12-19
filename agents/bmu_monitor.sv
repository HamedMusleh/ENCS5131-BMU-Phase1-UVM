// ============================================================================
// File        : bmu_monitor.sv
// Description : Passive monitor. Every clock cycle (after power-on reset) it
//               publishes ONE bmu_seq_item on monitor_port that contains:
//                 - the inputs the DUT captured on rising edge T
//                 - the outputs sampled on rising edge T+1 (1-cycle latency)
//
//   Items are published also when valid_i = 0, so the scoreboard can check
//   valid_o = 0 and the hold behaviour of rd_o (spec section 3).
//
//   rst_n in the published item is 0 when reset was active at edge T or at
//   edge T+1; in that case the expected outputs are the reset values.
// ============================================================================

class bmu_monitor extends uvm_monitor;

  //1. Registration
  `uvm_component_utils(bmu_monitor)

  //2. Virtual interface and analysis port
  virtual bmu_if                     vif;
  uvm_analysis_port #(bmu_seq_item)  monitor_port;

  //3. Constructor
  function new(string name = "bmu_monitor", uvm_component parent);
    super.new(name, parent);
  endfunction : new

  //4. Build Phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    monitor_port = new("monitor_port", this);
    if (!uvm_config_db#(virtual bmu_if)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_type_name(), "Failed to get VIF from config DB!")
    end
  endfunction : build_phase

  //5. Run Phase
  task run_phase(uvm_phase phase);
    // inputs captured on the previous edge
    bit       prev_seen;
    bit       prev_rst_n;
    bit       prev_valid;
    bmu_op_e  prev_op;
    bit [31:0] prev_rs1;
    bit [31:0] prev_rs2;
    bmu_seq_item item;

    super.run_phase(phase);
    prev_seen = 0;

    forever begin
      @(vif.mon_cb);

      // a) outputs on this edge belong to the inputs of the previous edge
      if (prev_seen) begin
        item = bmu_seq_item::type_id::create("item");
        item.rst_n   = prev_rst_n & vif.mon_cb.rst_n;
        item.valid   = prev_valid;
        item.op      = prev_op;
        item.rs1     = prev_rs1;
        item.rs2     = prev_rs2;
        item.valid_o = vif.mon_cb.valid_o;
        item.rd      = vif.mon_cb.rd_o;
        `uvm_info(get_type_name(), $sformatf("Monitor: %s", item.convert2string()), UVM_MEDIUM)
        monitor_port.write(item);
      end

      // b) remember the inputs captured on this edge
      prev_rst_n = vif.mon_cb.rst_n;
      prev_valid = vif.mon_cb.valid_i;
      prev_op    = vif.mon_cb.op_i;
      prev_rs1   = vif.mon_cb.rs1_i;
      prev_rs2   = vif.mon_cb.rs2_i;

      // start publishing once the first reset has been released
      if (vif.mon_cb.rst_n === 1'b1) prev_seen = 1;
    end
  endtask : run_phase

endclass : bmu_monitor
