// ============================================================================
// File        : bmu_sequencer.sv
// Description : Sequencer for bmu_seq_item.
// ============================================================================

class bmu_sequencer extends uvm_sequencer #(bmu_seq_item);

  //1. Registration
  `uvm_component_utils(bmu_sequencer)

  //2. Constructor
  function new(string name = "bmu_sequencer", uvm_component parent);
    super.new(name, parent);
  endfunction : new

endclass : bmu_sequencer
