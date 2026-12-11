//==============================================================================
// Component Name : ddr5_write_AP_test_x8
// Type           : UVM Test
// Test Owner     : Bhaskar
//==============================================================================

class ddr5_write_AP_test_x8 extends ddr5_test;

  // Factory Registration
  `uvm_component_utils(ddr5_write_AP_test_x8)

  ddr5_write_AP_seq_x8 seq;

  // Constructor
  function new(string name = "ddr5_write_AP_test_x8",
               uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // Run Phase
  task run_phase(uvm_phase phase);

    // Raise objection to keep simulation alive
    phase.raise_objection(this);

    seq = ddr5_write_AP_seq_x8::type_id::create("seq");

    // Start sequence using inherited environment
    seq.start(envh.agt.seqh);

    #80000;

    // Drop objection to finish simulation
    phase.drop_objection(this);

  endtask

endclass : ddr5_write_AP_test_x8
