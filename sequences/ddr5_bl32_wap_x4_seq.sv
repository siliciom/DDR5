class ddr5_bl32_wap_x4_seq extends uvm_sequence #(ddr5_seq_item);
 
  `uvm_object_utils(ddr5_bl32_wap_x4_seq)
 
  ddr5_seq_item seq;

  ddr5_seq_item dummy_seq;
 
  rand bit [`BG_WIDTH-1:0]  target_bg;

  rand bit [`BA_WIDTH-1:0]  target_ba;

  rand bit [`ROW_WIDTH-1:0] target_row;

  rand bit [`COL_WIDTH-1:0] target_col;
 
  function new(string name = "ddr5_bl32_wap_x4_seq");

    super.new(name);

  endfunction
 
  task body();
 
    seq = ddr5_seq_item::type_id::create("seq");

    dummy_seq = ddr5_seq_item::type_id::create("dummy_seq");
 
    //---------------------------------------------------------

    // 1. MRW - BL32

    //---------------------------------------------------------
 
    start_item(seq);
 
    if (!seq.randomize() with {

      cmd == MRW;

      bl == BL32;

      rl == RL22;

      wr_preamble == WR_PRE_2TCK;

      wr_postamble == WR_PSTBLE_1_5TCK;

    })

      `uvm_fatal("SEQ_MRW", "MRW randomization failed")
 
    finish_item(seq);
 
    //---------------------------------------------------------

    // 2. RANDOM ADDRESS

    // Keep column address aligned to 16.

    //---------------------------------------------------------
 
    if (!this.randomize() with {

      target_col[3:0] == 4'b0000;

      target_col[10] == 1'b0;

    })

      `uvm_fatal("SEQ_RAND", "Address randomization failed")
 
    //---------------------------------------------------------

    // 3. ACTIVATE

    //---------------------------------------------------------
 
    start_item(seq);
 
    if (!seq.randomize() with {

      cmd == ACTIVATE;

      bg == target_bg;

      ba == target_ba;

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

    //---------------------------------------------------------
 
    start_item(seq);
 
    if (!seq.randomize() with {

      cmd == WRITE;

      bl == BL32;

      bg == target_bg;

      ba == target_ba;

      col == target_col;

      ap_n == 1'b1;

    })

      `uvm_fatal("SEQ_WRITE1", "First BL32 WRITE failed")
 
    seq.bl32_second_write = 1'b0;
 
    finish_item(seq);
 
    `uvm_info("SEQ_WR1",

      $sformatf("FIRST WRITE BG=%0d BA=%0d ROW=%0d COL=%0d",

        seq.bg, seq.ba, target_row, seq.col),

      UVM_LOW)
 
    //---------------------------------------------------------

    // 5. SECOND WRITE

    // Column = target_col + 16

    //---------------------------------------------------------
 
    start_item(dummy_seq);
 
    if (!dummy_seq.randomize() with {

      cmd == WRITE_AP;

      bl == BL32;

      bg == target_bg;

      ba == target_ba;

      col == {1'b1, target_col[9:0]};

 
    })

      `uvm_fatal("SEQ_WRITE2", "Second BL32 WRITE failed")
 
    dummy_seq.ap_n = 1'b0;
    dummy_seq.bl32_second_write = 1'b1;
 
    finish_item(dummy_seq);
 
    `uvm_info("SEQ_WR2",

      $sformatf("SECOND WRITE BG=%0d BA=%0d ROW=%0d COL=%0d",

        dummy_seq.bg, dummy_seq.ba, target_row, dummy_seq.col),

      UVM_LOW)
 
    //---------------------------------------------------------

    // 6. FIRST READ

    // Same column as first WRITE

    //---------------------------------------------------------
 
    start_item(seq);
 
    if (!seq.randomize() with {

      cmd == READ;

      bl == BL32;

      rl == RL22;

      bg == target_bg;

      ba == target_ba;

      col == target_col;

      ap_n == 1'b1;

    })

      `uvm_fatal("SEQ_READ1", "First BL32 READ failed")
 
    seq.bl32_second_read = 1'b0;
 
    finish_item(seq);
 
    `uvm_info("SEQ_RD1",

      $sformatf("FIRST READ BG=%0d BA=%0d ROW=%0d COL=%0d",

        seq.bg, seq.ba, target_row, seq.col),

      UVM_LOW)
 
    //---------------------------------------------------------

    // 7. SECOND READ

    // Same column as second WRITE

    //---------------------------------------------------------
 
    start_item(dummy_seq);
 
    if (!dummy_seq.randomize() with {

      cmd == READ;

      bl == BL32;

      rl == RL22;

      bg == target_bg;

      ba == target_ba;

      col == {1'b1, target_col[9:0]};


    })

      `uvm_fatal("SEQ_READ2", "Second BL32 READ failed")
 
    dummy_seq.ap_n = 1'b1;
    dummy_seq.bl32_second_read = 1'b1;
 
    finish_item(dummy_seq);
 
    `uvm_info("SEQ_RD2",

      $sformatf("SECOND READ BG=%0d BA=%0d ROW=%0d COL=%0d",

        dummy_seq.bg, dummy_seq.ba, target_row,

        dummy_seq.col),

      UVM_LOW)
 
  endtask
 
endclass

 
