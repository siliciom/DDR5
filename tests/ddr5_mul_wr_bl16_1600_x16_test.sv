class ddr5_mul_wr_bl16_1600_x16_test extends ddr5_test;

  `uvm_component_utils(ddr5_mul_wr_bl16_1600_x16_test)

  ddr5_mul_wr_bl16_1600_x16_seq seqh;

  function new(string name = "ddr5_mul_wr_bl16_1600_x16_test",
               uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);

    phase.raise_objection(this);

    seqh = ddr5_mul_wr_bl16_1600_x16_seq::type_id::create("seqh");

    // Start sequence using inherited environment
    seqh.start(envh.agt.seqh);

    #1000000;

    phase.drop_objection(this);

  endtask

endclass
