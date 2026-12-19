// ============================================================================
// File        : bmu_driver.sv
// Description : Drives bmu_seq_item onto the DUT through bmu_if.drv_cb.
//
// Protocol (spec section 3):
//   * One transaction per clock cycle (back-to-back streaming supported).
//   * When the sequencer has nothing to send, the driver drives an idle
//     cycle (valid_i = 0) so the DUT is never left with a stale valid_i = 1.
//   * Power-on reset: rst_n = 0 from t = 0, released at t = RST_RELEASE_NS
//     (25 ns, as in sanity_sequence_expected.txt).
//   * An item with rst_n = 0 asserts reset for that cycle (mid-test reset).
// ============================================================================

class bmu_driver extends uvm_driver #(bmu_seq_item);

  //1. Registration
  `uvm_component_utils(bmu_driver)

  //2. Virtual interface and settings
  virtual bmu_if vif;
  int unsigned   RST_RELEASE_NS = 25;

  //3. Constructor
  function new(string name = "bmu_driver", uvm_component parent);
    super.new(name, parent);
  endfunction : new

  //4. Build Phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual bmu_if)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_type_name(), "Failed to get VIF from config DB!")
    end
    void'(uvm_config_db#(int unsigned)::get(this, "", "RST_RELEASE_NS", RST_RELEASE_NS));
  endfunction : build_phase

  //5. Run Phase
  task run_phase(uvm_phase phase);
    bmu_seq_item item;
    super.run_phase(phase);

    power_on_reset();

    forever begin
      // wait for the rising edge first, so the sequence has a whole cycle
      // to produce the next item (keeps back-to-back traffic gap-free)
      @(vif.drv_cb);
      seq_item_port.try_next_item(item);
      if (item == null) begin
        drive_idle();
      end else begin
        drive(item);
        seq_item_port.item_done();
      end
    end
  endtask : run_phase

  //6. Power-on reset: rst_n low from t=0, released at RST_RELEASE_NS
  task power_on_reset();
    vif.rst_n   <= 1'b0;
    vif.valid_i <= 1'b0;
    vif.op_i    <= BMU_NOP;
    vif.rs1_i   <= '0;
    vif.rs2_i   <= '0;
    #(RST_RELEASE_NS * 1ns);
    vif.rst_n   <= 1'b1;
    `uvm_info(get_type_name(), $sformatf("Power-on reset released at %0t", $time), UVM_LOW)
  endtask : power_on_reset

  //7. Drive one transaction (called right after a rising edge)
  task drive(bmu_seq_item item);
    `uvm_info(get_type_name(), $sformatf("Driver: %s", item.convert2string()), UVM_HIGH)
    vif.drv_cb.rst_n   <= item.rst_n;
    vif.drv_cb.valid_i <= item.valid;
    vif.drv_cb.op_i    <= item.op;
    vif.drv_cb.rs1_i   <= item.rs1;
    vif.drv_cb.rs2_i   <= item.rs2;
  endtask : drive

  //8. Idle cycle: valid_i low, operands left unchanged
  task drive_idle();
    vif.drv_cb.rst_n   <= 1'b1;
    vif.drv_cb.valid_i <= 1'b0;
  endtask : drive_idle

endclass : bmu_driver
