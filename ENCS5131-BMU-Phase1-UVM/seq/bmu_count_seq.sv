// ============================================================================
// File        : bmu_count_seq.sv
// Description : CLZ / CTZ / CPOP directed patterns:
//                 - zero (result must be 32 for CLZ and CTZ)
//                 - all ones
//                 - walking one  (1 << i)   for i = 0..31
//                 - walking zero (~(1 << i)) for i = 0..31
//                 - thermometer codes (low i bits set / high i bits set)
// ============================================================================

class bmu_count_seq extends bmu_base_seq;

  //1. Registration
  `uvm_object_utils(bmu_count_seq)

  //2. Constructor
  function new(string name = "bmu_count_seq");
    super.new(name);
  endfunction : new

  //3. Body
  task body();
    bmu_op_e ops[] = '{BMU_CLZ, BMU_CTZ, BMU_CPOP};

    foreach (ops[k]) begin
      send_op(ops[k], 32'h0000_0000, $urandom());
      send_op(ops[k], 32'hFFFF_FFFF, $urandom());
      for (int i = 0; i < 32; i++) begin
        send_op(ops[k],   32'h1 << i,        $urandom()); // walking one
        send_op(ops[k], ~(32'h1 << i),       $urandom()); // walking zero
        send_op(ops[k],  (32'h1 << i) - 1,   $urandom()); // low i bits set
        send_op(ops[k], ~((32'h1 << i) - 1), $urandom()); // high 32-i bits set
      end
    end
  endtask : body

endclass : bmu_count_seq
