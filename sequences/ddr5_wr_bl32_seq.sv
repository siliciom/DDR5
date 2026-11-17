
class ddr5_wr_bl32_seq extends uvm_sequence #(ddr5_seq_item);

  `uvm_object_utils(ddr5_wr_bl32_seq)

  ddr5_seq_item seq;
  ddr5_seq_item dummy_seq;

  rand bit [`BG_WIDTH-1:0]  target_bg;
  rand bit [`BA_WIDTH-1:0]  target_ba;
  rand bit [`ROW_WIDTH-1:0] target_row;
  rand bit [`COL_WIDTH-1:0] target_col;

  bit [9:0] second_col;

  function new(string name = "ddr5_wr_bl32_seq");
    super.new(name);
  endfunction

  task body();

    seq       = ddr5_seq_item::type_id::create("seq");
    dummy_seq = ddr5_seq_item::type_id::create("dummy_seq");

    // ------------------------------------------------
    // 1. MODE REGISTER WRITE : BL32
    // ------------------------------------------------

    start_item(seq);

    if (!seq.randomize() with {
      cmd == MRW;
      bl  == BL32;
      rl  == RL22;
      wr_preamble  == WR_PRE_4TCK;
      wr_postamble == WR_PSTBLE_1_5TCK;
    })
      `uvm_fatal("SEQ_MRW", "MRW randomization failed")

    finish_item(seq);

    `uvm_info("SEQ_MRW",
      $sformatf("MRW BL=%s RL=%s",
        seq.bl.name(), seq.rl.name()),
      UVM_LOW)


    // ------------------------------------------------
    // 2. RANDOMIZE BG, BA, ROW AND STARTING COLUMN
    // ------------------------------------------------

    if (!this.randomize() with {

      target_col[3:0] == 4'b0000;

      // Keep starting address within 10-bit column range
      target_col[9:4] inside {[0:62]};

      // First WRITE must have C10 = 0
      target_col[10] == 1'b0;

    })
      `uvm_fatal("SEQ_RAND", "Address randomization failed")

    // Calculate second WRITE column address
    second_col = target_col[9:0] + 10'd16;

    `uvm_info("SEQ_ADDR",
      $sformatf("RANDOM ADDRESS BG=%0d BA=%0d ROW=%0d FIRST_COL=%0d SECOND_COL=%0d",
        target_bg, target_ba, target_row,
        target_col[9:0], second_col),
      UVM_LOW)


    // ------------------------------------------------
    // 3. ACTIVATE
    // ------------------------------------------------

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
      $sformatf("ACTIVATE BG=%0d BA=%0d ROW=%0d",
        seq.bg, seq.ba, seq.row),
      UVM_LOW)


    // ------------------------------------------------
    // 4. FIRST WRITE
    // First 16 beats
    // COL = target_col
    // C10 = 0
    // ------------------------------------------------

    start_item(seq);

    if (!seq.randomize() with {
      cmd == WRITE;
      bl  == BL32;

      bg == target_bg;
      ba == target_ba;

      col[9:0] == target_col[9:0];
      col[10]  == 1'b0;
    })
      `uvm_fatal("SEQ_WRITE1", "First BL32 WRITE failed")

    seq.bl32_second_write = 1'b0;

    finish_item(seq);

    `uvm_info("SEQ_WR1",
      $sformatf("FIRST WRITE BG=%0d BA=%0d ROW=%0d COL=%0d C10=%0d",
        seq.bg, seq.ba, target_row,
        seq.col[9:0], seq.col[10]),
      UVM_LOW)


    // ------------------------------------------------
    // 5. SECOND DUMMY WRITE
    // Remaining 16 beats
    // COL = target_col + 16
    // C10 = 1
    // ------------------------------------------------

    start_item(dummy_seq);

    if (!dummy_seq.randomize() with {
      cmd == WRITE;
      bl  == BL32;

      bg == target_bg;
      ba == target_ba;

      col[9:0] == second_col;
      col[10]  == 1'b1;
    })
      `uvm_fatal("SEQ_WRITE2", "Second BL32 WRITE failed")

    dummy_seq.bl32_second_write = 1'b1;

    finish_item(dummy_seq);

    `uvm_info("SEQ_WR2",
      $sformatf("SECOND DUMMY WRITE BG=%0d BA=%0d ROW=%0d COL=%0d C10=%0d",
        dummy_seq.bg, dummy_seq.ba, target_row,
        dummy_seq.col[9:0], dummy_seq.col[10]),
      UVM_LOW)


    // ------------------------------------------------
    // 6. FIRST READ
    // Same address as FIRST WRITE
    // C10 = 0
    // ------------------------------------------------

    start_item(seq);

    if (!seq.randomize() with {
      cmd == READ;
      bl  == BL32;
      rl  == RL22;

      bg == target_bg;
      ba == target_ba;

      col[9:0] == target_col[9:0];
      col[10]  == 1'b0;
    })
      `uvm_fatal("SEQ_READ1", "First BL32 READ failed")

    seq.bl32_second_read = 1'b0;

    finish_item(seq);

    `uvm_info("SEQ_RD1",
      $sformatf("FIRST READ BG=%0d BA=%0d ROW=%0d COL=%0d C10=%0d",
        seq.bg, seq.ba, target_row,
        seq.col[9:0], seq.col[10]),
      UVM_LOW)


    // ------------------------------------------------
    // 7. SECOND DUMMY READ
    // Same address as SECOND WRITE
    // C10 = 1
    // ------------------------------------------------

    start_item(dummy_seq);

    if (!dummy_seq.randomize() with {
      cmd == READ;
      bl  == BL32;
      rl  == RL22;

      bg == target_bg;
      ba == target_ba;

      col[9:0] == second_col;
      col[10]  == 1'b1;
    })
      `uvm_fatal("SEQ_READ2", "Second BL32 READ failed")

    dummy_seq.bl32_second_read = 1'b1;

    finish_item(dummy_seq);

    `uvm_info("SEQ_RD2",
      $sformatf("SECOND DUMMY READ BG=%0d BA=%0d ROW=%0d COL=%0d C10=%0d",
        dummy_seq.bg, dummy_seq.ba, target_row,
        dummy_seq.col[9:0], dummy_seq.col[10]),
      UVM_LOW)


    // ------------------------------------------------
    // 8. PRECHARGE
    // ------------------------------------------------

    start_item(seq);

    if (!seq.randomize() with {
      cmd == PRECHARGE;
      bg  == target_bg;
      ba  == target_ba;
    })
      `uvm_fatal("SEQ_PRE", "PRECHARGE randomization failed")

    finish_item(seq);

    `uvm_info("SEQ_PRE",
      $sformatf("PRECHARGE BG=%0d BA=%0d",
        target_bg, target_ba),
      UVM_LOW)


    // ------------------------------------------------
    // 9. SEQUENCE COMPLETED
    // ------------------------------------------------

    `uvm_info("MEM_FILL",
      $sformatf("BL32 WRITE AND READ COMPLETED BG=%0d BA=%0d ROW=%0d FIRST_COL=%0d SECOND_COL=%0d",
        target_bg, target_ba, target_row,
        target_col[9:0], second_col),
      UVM_LOW)

  endtask

endclass

