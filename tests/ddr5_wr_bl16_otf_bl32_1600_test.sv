//==============================================================================
// Component Name : ddr5_wr_bl16_otf_bl32_1600_test
// Type           : UVM Test
// Test Owner     : Rani
//==============================================================================

class ddr5_wr_bl16_otf_bl32_1600_test extends uvm_test;

  // Factory Registration
  `uvm_component_utils(ddr5_wr_bl16_otf_bl32_1600_test)

  ddr5_env envh;

  ddr5_wr_bl16_otf_bl32_1600_seq seqh;

  virtual ddr5_interface vif;

  // Constructor
  function new(string name = "ddr5_wr_bl16_otf_bl32_1600_test", uvm_component parent);
    super.new(name, parent);
  endfunction

  // Build Phase
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    // Get interface from top TB
    if (!uvm_config_db #(virtual ddr5_interface)::get(this, "", "ddr5_interface", vif))
      `uvm_fatal("TEST", "Did not get virtual interface")

    // Set interface for all components (driver + monitor)
    uvm_config_db #(virtual ddr5_interface)::set(this, "*", "ddr5_interface", vif);

    // Create environment
    envh = ddr5_env::type_id::create("envh", this);
  endfunction

  // End of Elaboration Phase
  function void end_of_elaboration_phase(uvm_phase phase);
    super.end_of_elaboration_phase(phase);
    uvm_top.print_topology();
  endfunction

  // Run Phase
  task run_phase(uvm_phase phase);

    // Raise objection to keep simulation alive
    phase.raise_objection(this);

    // Create and start sequence
    seqh = ddr5_wr_bl16_otf_bl32_1600_seq::type_id::create("seqh");
    seqh.start(envh.agt.seqh);
    #90000;

    // Drop objection to finish simulation
    phase.drop_objection(this);

  endtask

endclass
