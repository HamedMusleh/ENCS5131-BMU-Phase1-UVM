// ============================================================================
// File        : bmu_pipeline_seq.sv
// Description : Pipeline / handshake transitions (Task 4):
//                 - long back-to-back burst (1 op per cycle)
//                 - valid -> idle -> valid  (single-cycle bubble)
//                 - valid -> long idle      (rd_o must hold for many cycles)
//                 - alternating valid / idle
//                 - idle cycles with changing operands on the bus
//                   (DUT must ignore them while valid_i = 0)
// ============================================================================

class bmu_pipeline_seq extends bmu_base_seq;

  //1. Registration
  `uvm_object_utils(bmu_pipeline_seq)

  //2. Constructor
  function new(string name = "bmu_pipeline_seq");
    super.new(name);
  endfunction : new

  //3. Body
  task body();
    bmu_op_e op;

    // a) back-to-back burst through every operation
    op = op.first();
    forever begin
      send_rand_op(op);
      if (op == op.last()) break;
      op = op.next();
    end

    // b) single-cycle bubbles
    repeat (10) begin
      send_op(BMU_REV8, $urandom(), 32'h0);
      send_idle(1);
    end

    // c) long idle: rd_o must keep the last result
    send_op(BMU_XNOR, 32'hDEAD_BEEF, 32'h0000_0000);
    send_idle(20);

    // d) alternating valid / idle with random ops
    repeat (30) begin
      send_rand_op(bmu_op_e'($urandom_range(21, 0)));
      send_idle($urandom_range(3, 1));
    end

    // e) burst -> idle -> burst
    repeat (3) begin
      repeat ($urandom_range(8, 2)) send_rand_op(bmu_op_e'($urandom_range(21, 0)));
      send_idle($urandom_range(5, 1));
    end

    // f) valid -> 10 idle -> valid
    send_rand_op(bmu_op_e'($urandom_range(21, 0)));
    send_idle(10);
    send_rand_op(bmu_op_e'($urandom_range(21, 0)));
  endtask : body

endclass : bmu_pipeline_seq
