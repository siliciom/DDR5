
//==============================================================================
// Component Name : ddr5_mul_wr_bl16_otf_bc8_test
// Type           : UVM Test
// Test Owner     : jyothi
//==============================================================================

class ddr5_mul_wr_bl16_otf_bc8_test extends ddr5_test;

    // Factory Registration
    `uvm_component_utils(ddr5_mul_wr_bl16_otf_bc8_test)

    ddr5_mul_wr_bl16_otf_bc8_seq seqh;

    // Constructor
    function new(string name = "ddr5_mul_wr_bl16_otf_bc8_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // Run Phase
    task run_phase(uvm_phase phase);

        phase.raise_objection(this);

        seqh = ddr5_mul_wr_bl16_otf_bc8_seq::type_id::create("seqh");

        seqh.start(envh.agt.seqh);

        #60000;

        phase.drop_objection(this);

    endtask

endclass

