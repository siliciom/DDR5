class ddr5_act4_wr_pre_same_bg_1600_test extends ddr5_test;
 
    `uvm_component_utils(ddr5_act4_wr_pre_same_bg_1600_test)
 
 
    ddr5_act4_wr_pre_same_bg_1600_seq seqh;

 
 
    function new(string name = "ddr5_act4_wr_pre_same_bg_1600_test",uvm_component parent = null);

        super.new(name,parent);

    endfunction

 
 
    task run_phase(uvm_phase phase);
 
        phase.raise_objection(this);
 
         seqh = ddr5_act4_wr_pre_same_bg_1600_seq::type_id::create("seqh");
 
        seqh.start(envh.agt.seqh);
 
        #60000;
 
        phase.drop_objection(this);
 
    endtask
 
 
endclass
 
 


 
