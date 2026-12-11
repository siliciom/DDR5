//==============================================================================
// Component Name : ddr5_mul_wr_bl16_1600_x16_test
// Type           : UVM Test
// Test Owner     : Saketh
//==============================================================================

class ddr5_mul_wr_bl16_1600_x16_test extends ddr5_test;

  // Factory Registration
  `uvm_component_utils(ddr5_mul_wr_bl16_1600_x16_test)

  ddr5_mul_wr_bl16_1600_x16_seq seqh;

  // Constructor
  function new(string name = "ddr5_mul_wr_bl16_1600_x16_test",
               uvm_component parent);
    super.new(name, parent);
  endfunction

  // Run Phase
  task run_phase(uvm_phase phase);

    // Raise objection to keep simulation alive
    phase.raise_objection(this);

    seqh = ddr5_mul_wr_bl16_1600_x16_seq::type_id::create("seqh");

    // Start sequence using inherited environment
    seqh.start(envh.agt.seqh);

    #1000000;

    // Drop objection to finish simulation
    phase.drop_objection(this);

  endtask

endclass
