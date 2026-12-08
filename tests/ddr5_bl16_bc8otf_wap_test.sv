
//==============================================================================
// Component Name : ddr5_bl16_bc8otf_wap_test
// Type           : UVM Test
// Test Owner     : jyothi
//==============================================================================

class ddr5_bl16_bc8otf_wap_test extends ddr5_test;

    // Factory Registration
    `uvm_component_utils(ddr5_bl16_bc8otf_wap_test)

    ddr5_bl16_bc8otf_wap_seq seqh;

    // Constructor
    function new(string name = "ddr5_bl16_bc8otf_wap_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // Run Phase
    task run_phase(uvm_phase phase);

        phase.raise_objection(this);

        seqh = ddr5_bl16_bc8otf_wap_seq::type_id::create("seqh");
        seqh.start(envh.agt.seqh);

        #60000;

        phase.drop_objection(this);

    endtask

endclass

