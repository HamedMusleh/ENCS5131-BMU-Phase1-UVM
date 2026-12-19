// ============================================================================
// File        : bmu_agent.sv
// Description : BMU agent = sequencer + driver + monitor.
//               Active by default; set "is_active" to UVM_PASSIVE in the
//               config DB to build the monitor only.
// ============================================================================

class bmu_agent extends uvm_agent;

  //1. Registration
  `uvm_component_utils(bmu_agent)

  //2. Sub-components
  bmu_sequencer sequencer;
  bmu_driver    driver;
  bmu_monitor   monitor;

  //3. Constructor
  function new(string name = "bmu_agent", uvm_component parent);
    super.new(name, parent);
  endfunction : new

  //4. Build Phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    monitor = bmu_monitor::type_id::create("monitor", this);
    if (get_is_active() == UVM_ACTIVE) begin
      sequencer = bmu_sequencer::type_id::create("sequencer", this);
      driver    = bmu_driver::type_id::create("driver", this);
    end
  endfunction : build_phase

  //5. Connect Phase
  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (get_is_active() == UVM_ACTIVE) begin
      driver.seq_item_port.connect(sequencer.seq_item_export);
    end
  endfunction : connect_phase

endclass : bmu_agent
