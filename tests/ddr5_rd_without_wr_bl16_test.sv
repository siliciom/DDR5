//==============================================================================
// Component Name : ddr5_rd_without_wr_bl16_test
// Type           : UVM Test
// Test Owner     : Parikshith
//==============================================================================

class ddr5_rd_without_wr_bl16_test extends ddr5_test;

  // Factory Registration
  `uvm_component_utils(ddr5_rd_without_wr_bl16_test)

  ddr5_rd_without_wr_bl16_seq seq;

  // Constructor
  function new(string name = "ddr5_rd_without_wr_bl16_test",
               uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // Run Phase
  task run_phase(uvm_phase phase);

    // Raise objection to keep simulation alive
    phase.raise_objection(this);

    seq = ddr5_rd_without_wr_bl16_seq::type_id::create("seq");

    // Start sequence using inherited environment
    seq.start(envh.agt.seqh);

    #60000;

    // Drop objection to finish simulation
    phase.drop_objection(this);

  endtask

endclass : ddr5_rd_without_wr_bl16_test
