//==============================================================================
// Component Name : ddr5_wr_rd_test_x4
// Type           : UVM Test
// Test Owner     : Bhaskar
//==============================================================================

class ddr5_wr_rd_test_x4 extends ddr5_test;

  // Factory Registration
  `uvm_component_utils(ddr5_wr_rd_test_x4)

  ddr5_wr_rd_seq_x4 seq;

  // Constructor
  function new(string name = "ddr5_wr_rd_test_x4",
               uvm_component parent);
    super.new(name, parent);
  endfunction

  // Run Phase
  task run_phase(uvm_phase phase);

    // Raise objection to keep simulation alive
    phase.raise_objection(this);

    // Create sequence
    seq = ddr5_wr_rd_seq_x4::type_id::create("seq");

    // Start sequence using inherited environment
    seq.start(envh.agt.seqh);

    #50000;

    // Drop objection to finish simulation
    phase.drop_objection(this);

  endtask

endclass
