// ============================================================================
// File        : bmu_regression_seq.sv
// Description : Runs every directed sequence, a mid-test reset and a
//               constrained-random block, one after the other on the same
//               sequencer. Used by bmu_regression_test for coverage closure.
// ============================================================================

class bmu_regression_seq extends bmu_base_seq;

  //1. Registration
  `uvm_object_utils(bmu_regression_seq)

  //2. Constructor
  function new(string name = "bmu_regression_seq");
    super.new(name);
  endfunction : new

  //3. Body
  task body();
    bmu_sanity_seq      sanity_seq   = bmu_sanity_seq     ::type_id::create("sanity_seq");
    bmu_corner_seq      corner_seq   = bmu_corner_seq     ::type_id::create("corner_seq");
    bmu_shamt_sweep_seq shamt_seq    = bmu_shamt_sweep_seq::type_id::create("shamt_seq");
    bmu_count_seq       count_seq    = bmu_count_seq      ::type_id::create("count_seq");
    bmu_minmax_seq      minmax_seq   = bmu_minmax_seq     ::type_id::create("minmax_seq");
    bmu_ext_addr_seq    ext_seq      = bmu_ext_addr_seq   ::type_id::create("ext_seq");
    bmu_pipeline_seq    pipe_seq     = bmu_pipeline_seq   ::type_id::create("pipe_seq");
    bmu_reset_seq       reset_seq    = bmu_reset_seq      ::type_id::create("reset_seq");
    bmu_random_seq      random_seq   = bmu_random_seq     ::type_id::create("random_seq");

    sanity_seq.start(m_sequencer, this);
    corner_seq.start(m_sequencer, this);
    shamt_seq .start(m_sequencer, this);
    count_seq .start(m_sequencer, this);
    minmax_seq.start(m_sequencer, this);
    ext_seq   .start(m_sequencer, this);
    pipe_seq  .start(m_sequencer, this);
    reset_seq .start(m_sequencer, this);
    random_seq.start(m_sequencer, this);
  endtask : body

endclass : bmu_regression_seq
