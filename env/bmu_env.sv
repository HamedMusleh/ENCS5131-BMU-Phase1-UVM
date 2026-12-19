// ============================================================================
// File        : bmu_env.sv
// Description : BMU environment.
//
//   NOTE (temporary version): contains the agent only, so the stimulus side
//   (agent + sequences + sanity check) can be run on its own.
//   The scoreboard and coverage subscriber are connected to
//   agent.monitor.monitor_port in connect_phase (see the TODO lines).
// ============================================================================

class bmu_env extends uvm_env;

  //1. Registration
  `uvm_component_utils(bmu_env)

  //2. Components
  bmu_agent agent;
  // TODO: bmu_scoreboard scb;
  // TODO: bmu_coverage   cov;

  //3. Constructor
  function new(string name = "bmu_env", uvm_component parent);
    super.new(name, parent);
  endfunction : new

  //4. Build Phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = bmu_agent::type_id::create("agent", this);
    // TODO: scb = bmu_scoreboard::type_id::create("scb", this);
    // TODO: cov = bmu_coverage  ::type_id::create("cov", this);
  endfunction : build_phase

  //5. Connect Phase
  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    // TODO: agent.monitor.monitor_port.connect(scb.scoreboard_port);
    // TODO: agent.monitor.monitor_port.connect(cov.analysis_export);
  endfunction : connect_phase

endclass : bmu_env
