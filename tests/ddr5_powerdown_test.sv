class ddr5_powerdown_test extends ddr5_test;
 
  `uvm_component_utils(ddr5_powerdown_test)

 
  ddr5_powerdown_seq seq;


  function new(string name ="ddr5_powerdown_test",uvm_component parent);

    super.new(name,parent);

  endfunction

 


     task run_phase (uvm_phase phase);

    phase.raise_objection(this);


       seq=ddr5_powerdown_seq::type_id::create("seq");
 


       seq.start(envh.agt.seqh);

       #5000000;

       phase.drop_objection(this);

  endtask

endclass
 
 
 

