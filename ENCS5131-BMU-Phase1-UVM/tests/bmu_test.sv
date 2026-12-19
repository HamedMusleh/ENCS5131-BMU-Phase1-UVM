// ============================================================================
// File        : bmu_test.sv
// Description : Base test + one test per sequence.
//
//   Run with:  make run TEST=<test name>
//     bmu_sanity_test      (see bmu_sanity_test.sv)
//     bmu_random_test      +BMU_NUM_TXN=<n> to change the length
//     bmu_corner_test
//     bmu_shamt_test
//     bmu_count_test
//     bmu_minmax_test
//     bmu_ext_addr_test
//     bmu_pipeline_test
//     bmu_reset_test
//     bmu_regression_test  (everything, used for coverage closure)
// ============================================================================

class bmu_base_test extends uvm_test;

  //1. Registration
  `uvm_component_utils(bmu_base_test)

  //2. Environment
  bmu_env env;

  //3. Constructor
  function new(string name = "bmu_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction : new

  //4. Build Phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = bmu_env::type_id::create("env", this);
  endfunction : build_phase

  //5. End of elaboration: print the topology
  function void end_of_elaboration_phase(uvm_phase phase);
    super.end_of_elaboration_phase(phase);
    uvm_top.print_topology();
  endfunction : end_of_elaboration_phase

  //6. Sequence to run (overridden by each test)
  virtual function uvm_sequence_base get_seq();
    return null;
  endfunction : get_seq

  //7. Run Phase
  task run_phase(uvm_phase phase);
    uvm_sequence_base seq;
    phase.raise_objection(this);
    seq = get_seq();
    if (seq != null) begin
      `uvm_info(get_type_name(), $sformatf("Starting %s", seq.get_type_name()), UVM_LOW)
      seq.start(env.agent.sequencer);
    end
    // let the last result reach the monitor and some idle cycles pass
    #100ns;
    phase.drop_objection(this);
  endtask : run_phase

  //8. Report Phase
  function void report_phase(uvm_phase phase);
    uvm_report_server svr;
    super.report_phase(phase);
    svr = uvm_report_server::get_server();
    if (svr.get_severity_count(UVM_FATAL) + svr.get_severity_count(UVM_ERROR) > 0) begin
      `uvm_info(get_type_name(), "---------------------------------------------", UVM_NONE)
      `uvm_info(get_type_name(), "                TEST FAILED                  ", UVM_NONE)
      `uvm_info(get_type_name(), "   Fatal or Error messages were detected     ", UVM_NONE)
      `uvm_info(get_type_name(), "---------------------------------------------", UVM_NONE)
    end else begin
      `uvm_info(get_type_name(), "---------------------------------------------", UVM_NONE)
      `uvm_info(get_type_name(), "                TEST PASSED                  ", UVM_NONE)
      `uvm_info(get_type_name(), "     No fatal or error messages reported     ", UVM_NONE)
      `uvm_info(get_type_name(), "---------------------------------------------", UVM_NONE)
    end
  endfunction : report_phase

endclass : bmu_base_test


// ----------------------------------------------------------------------------
// One test per sequence
// ----------------------------------------------------------------------------
`define BMU_SEQ_TEST(TEST_NAME, SEQ_TYPE)                                  \
class TEST_NAME extends bmu_base_test;                                     \
  `uvm_component_utils(TEST_NAME)                                          \
  function new(string name = `"TEST_NAME`", uvm_component parent = null);  \
    super.new(name, parent);                                               \
  endfunction                                                              \
  virtual function uvm_sequence_base get_seq();                            \
    return SEQ_TYPE::type_id::create(`"SEQ_TYPE`");                        \
  endfunction                                                              \
endclass

`BMU_SEQ_TEST(bmu_random_test,     bmu_random_seq)
`BMU_SEQ_TEST(bmu_corner_test,     bmu_corner_seq)
`BMU_SEQ_TEST(bmu_shamt_test,      bmu_shamt_sweep_seq)
`BMU_SEQ_TEST(bmu_count_test,      bmu_count_seq)
`BMU_SEQ_TEST(bmu_minmax_test,     bmu_minmax_seq)
`BMU_SEQ_TEST(bmu_ext_addr_test,   bmu_ext_addr_seq)
`BMU_SEQ_TEST(bmu_pipeline_test,   bmu_pipeline_seq)
`BMU_SEQ_TEST(bmu_reset_test,      bmu_reset_seq)
`BMU_SEQ_TEST(bmu_regression_test, bmu_regression_seq)
