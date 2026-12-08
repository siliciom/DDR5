//==============================================================================
// Component Name : ddr5_act4_wr_pre_same_bg_1600_test
// Type           : UVM Test
// Test Owner     : Saketh
//==============================================================================

class ddr5_act4_wr_pre_same_bg_1600_test extends ddr5_test;

  // Factory Registration
  `uvm_component_utils(ddr5_act4_wr_pre_same_bg_1600_test)

  ddr5_act4_wr_pre_same_bg_1600_seq seqh;

  // Constructor
  function new(string name = "ddr5_act4_wr_pre_same_bg_1600_test",
               uvm_component parent = null);
    super.new(name, parent);
  endfunction

  // Run Phase
  task run_phase(uvm_phase phase);

    // Raise objection to keep simulation alive
    phase.raise_objection(this);

    seqh = ddr5_act4_wr_pre_same_bg_1600_seq::type_id::create("seqh");

    // Start sequence using inherited environment
    seqh.start(envh.agt.seqh);

    #60000;

    // Drop objection to finish simulation
    phase.drop_objection(this);

  endtask

endclass
