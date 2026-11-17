class ddr5_mul_wr_bl32otf_x4_test extends ddr5_test;
 
    `uvm_component_utils(ddr5_mul_wr_bl32otf_x4_test)
 
 
    ddr5_mul_wr_bl32otf_x4_seq seqh;

 
 
    function new(string name = "ddr5_mul_wr_bl32otf_x4_test",uvm_component parent = null);

        super.new(name,parent);

    endfunction

 
 
    task run_phase(uvm_phase phase);
 
        phase.raise_objection(this);
 
         seqh = ddr5_mul_wr_bl32otf_x4_seq::type_id::create("seqh");
 
        seqh.start(envh.agt.seqh);
 
        #60000;
 
        phase.drop_objection(this);
 
    endtask
 
 
endclass
 
 
 
