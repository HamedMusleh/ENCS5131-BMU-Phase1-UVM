// ============================================================================
// File        : bmu_env.sv
// Description : BMU environment: agent + scoreboard.
//               The coverage subscriber is still to be added (see the TODO
//               lines). Both checkers listen to agent.monitor.monitor_port.
// ============================================================================

`include "env/bmu_scoreboard.sv"

class bmu_env extends uvm_env;

  //1. Registration
  `uvm_component_utils(bmu_env)

  //2. Components
  bmu_agent      agent;
  bmu_scoreboard scb;
  // TODO: bmu_coverage   cov;

  //3. Constructor
  function new(string name = "bmu_env", uvm_component parent);
    super.new(name, parent);
  endfunction : new

  //4. Build Phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = bmu_agent::type_id::create("agent", this);
    scb   = bmu_scoreboard::type_id::create("scb", this);
    // TODO: cov = bmu_coverage  ::type_id::create("cov", this);
  endfunction : build_phase

  //5. Connect Phase
  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.monitor.monitor_port.connect(scb.scoreboard_port);
    // TODO: agent.monitor.monitor_port.connect(cov.analysis_export);
  endfunction : connect_phase

endclass : bmu_env
