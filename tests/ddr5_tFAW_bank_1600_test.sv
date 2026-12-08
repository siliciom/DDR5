
//==============================================================================
// Component Name : ddr5_tFAW_bank_1600_test
// Type           : UVM Test
// Test Owner     : jyothi
//==============================================================================

class ddr5_tFAW_bank_1600_test extends ddr5_test;

    // Factory Registration
    `uvm_component_utils(ddr5_tFAW_bank_1600_test)

    ddr5_tFAW_bank_1600_seq seqh;

    // Constructor
    function new(string name = "ddr5_tFAW_bank_1600_test", uvm_component parent);
        super.new(name, parent);
    endfunction

    // Run Phase
    task run_phase(uvm_phase phase);

        phase.raise_objection(this);

        // Create sequence
        seqh = ddr5_tFAW_bank_1600_seq::type_id::create("seqh");

        // Start sequence on sequencer
        seqh.start(envh.agt.seqh);

        #90000;

        phase.drop_objection(this);

    endtask

endclass

