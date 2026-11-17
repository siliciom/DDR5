class ddr5_mul_wr_bl32_x4_seq extends uvm_sequence #(ddr5_seq_item);
 
  `uvm_object_utils(ddr5_mul_wr_bl32_x4_seq)
 
  ddr5_seq_item seq;

  ddr5_seq_item dummy_seq;
 
  rand bit [`BG_WIDTH-1:0]  target_bg;

  rand bit [`BA_WIDTH-1:0]  target_ba;

  rand bit [`ROW_WIDTH-1:0] target_row;

  rand bit [`COL_WIDTH-1:0] target_col;
 
  bit [`COL_WIDTH-1:0] col_addr[$];

  bit [`COL_WIDTH-1:0] pop_addr;
 
  function new(string name = "ddr5_mul_wr_bl32_x4_seq");

    super.new(name);

  endfunction
 
  task body();
 
    col_addr.delete();
 
    seq = ddr5_seq_item::type_id::create("seq");
 
    //---------------------------------------------------------

    // 1. MRW : BL32

    //---------------------------------------------------------
 
    start_item(seq);
 
    if (!seq.randomize() with {

      cmd == MRW;

      bl  == BL32;

      rl  == RL22;

      wr_preamble  == WR_PRE_2TCK;

      wr_postamble == WR_PSTBLE_1_5TCK;

    })

      `uvm_fatal("SEQ_MRW", "MRW randomization failed")
 
    finish_item(seq);
 
    `uvm_info("SEQ_MRW",

      $sformatf("MRW BL=%s RL=%s WR_PRE=%s WR_POST=%s",

        seq.bl.name(),

        seq.rl.name(),

        seq.wr_preamble.name(),

        seq.wr_postamble.name()),

      UVM_LOW)
 
 
    //---------------------------------------------------------

    // 2. RANDOM ADDRESS

    // C10 MUST BE ZERO FOR FIRST WRITE.

    //---------------------------------------------------------
 
    if (!this.randomize() with {

      target_col[3:0] == 4'b0000;

    //  target_col[10]  == 1'b0;

    })

      `uvm_fatal("SEQ_RAND", "Address randomization failed")
 
   
 
    //---------------------------------------------------------

    // 3. ACTIVATE

    //---------------------------------------------------------
 
    start_item(seq);
 
    if (!seq.randomize() with {

      cmd == ACTIVATE;

      bg  == target_bg;

      ba  == target_ba;

      row == target_row;

    })

      `uvm_fatal("SEQ_ACT", "ACTIVATE randomization failed")
 
    finish_item(seq);
 
    `uvm_info("SEQ_ACT",

      $sformatf("ACT BG=%0d BA=%0d ROW=%0d",

        seq.bg, seq.ba, seq.row),

      UVM_LOW)
 
 
    //---------------------------------------------------------

    // 4. FIRST WRITE

    // Column = target_col

    // C10 = 0 MANDATORY

    //---------------------------------------------------------

    repeat(4) begin

    	start_item(seq);
 
    	if (!seq.randomize() with {

      	cmd == WRITE;

      	bl  == BL32;
 
      	bg  == target_bg;

      	ba  == target_ba;
 
      	col[9:0] == target_col[9:0];

      	col[10] == 1'b0;

    	})

      `uvm_fatal("SEQ_WRITE", "First BL32 WRITE failed")
 
    seq.bl32_second_write = 1'b0;
 
    finish_item(seq);
 
    `uvm_info("SEQ_WR1",

      $sformatf("FIRST WRITE BG=%0d BA=%0d ROW=%0d COL=%0d C10=%0d",

        seq.bg, seq.ba, target_row, seq.col, seq.col[10]),

      UVM_LOW)
 
 
    //---------------------------------------------------------

    // 5. SECOND WRITE

    // Column = target_col + 16

    //---------------------------------------------------------
 
    dummy_seq = ddr5_seq_item::type_id::create("dummy_seq");
 
    start_item(dummy_seq);
 
    if (!dummy_seq.randomize() with {

      cmd == WRITE;

      bl  == BL32;
 
      bg  == target_bg;

      ba  == target_ba;
 
      col[9:0] == target_col[9:0];

      col[10] == 1'b1;

    })

      `uvm_fatal("SEQ_WRITE2", "Second BL32 WRITE failed")
 
    dummy_seq.bl32_second_write = 1'b1;
 
    finish_item(dummy_seq);
 
    `uvm_info("SEQ_WR2",

      $sformatf("SECOND WRITE BG=%0d BA=%0d ROW=%0d COL=%0d C10=%0d",

        dummy_seq.bg, dummy_seq.ba, target_row,

        dummy_seq.col, dummy_seq.col[10]),

      UVM_LOW)
 
      target_col[9:0] = target_col[9:0] + 16;

   end
 
    //---------------------------------------------------------

    // 6. FIRST READ

    // Same column as FIRST WRITE

    //---------------------------------------------------------
 
    pop_addr = col_addr[0];
 
    start_item(seq);
 
    if (!seq.randomize() with {

      cmd == READ;

      bl  == BL32;

      rl  == RL22;
 
      bg  == target_bg;

      ba  == target_ba;
 
      col == pop_addr;

    })

      `uvm_fatal("SEQ_READ1", "First BL32 READ failed")
 
      seq.bl32_second_read = 1'b0;
 
    finish_item(seq);
 
    `uvm_info("SEQ_RD1",

      $sformatf("FIRST READ BG=%0d BA=%0d ROW=%0d COL=%0d C10=%0d",

        seq.bg, seq.ba, target_row, seq.col, seq.col[10]),

      UVM_LOW)
 
 
    //---------------------------------------------------------

    // 7. SECOND READ

    // Same column as SECOND WRITE

    //---------------------------------------------------------
 
    pop_addr = col_addr[1];
 
    start_item(dummy_seq);
 
    if (!dummy_seq.randomize() with {

      cmd == READ;

      bl  == BL32;

      rl  == RL22;
 
      bg  == target_bg;

      ba  == target_ba;
 
      col == pop_addr;

    })

      `uvm_fatal("SEQ_READ2", "Second BL32 READ failed")
 
      dummy_seq.bl32_second_read = 1'b1;
 
    finish_item(dummy_seq);
 
    `uvm_info("SEQ_RD2",

      $sformatf("SECOND READ BG=%0d BA=%0d ROW=%0d COL=%0d C10=%0d",

        dummy_seq.bg, dummy_seq.ba, target_row,

        dummy_seq.col, dummy_seq.col[10]),

      UVM_LOW)
 
  endtask
 
endclass
 
 
 
 

