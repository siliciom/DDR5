class ddr5_all_cmd_fsm_test extends ddr5_test;

    `uvm_component_utils(ddr5_all_cmd_fsm_test)

   
    ddr5_all_cmd_fsm_seq seq;
   

    function new(string name = "ddr5_all_cmd_fsm_test",uvm_component parent = null);
        super.new(name,parent);
    endfunction
 

    task run_phase(uvm_phase phase);

        phase.raise_objection(this);

         seq = ddr5_all_cmd_fsm_seq::type_id::create("seq");

        seq.start(envh.agt.seqh);

        #60000;

        phase.drop_objection(this);

    endtask


endclass : ddr5_all_cmd_fsm_test



        

