/*class ddr5_wr_bl16_otf_bl32_1600_seq extends uvm_sequence #(ddr5_seq_item);

  `uvm_object_utils(ddr5_wr_bl16_otf_bl32_1600_seq)

  ddr5_seq_item seq;
  ddr5_seq_item dummy_seq;

  rand bit [`BG_WIDTH-1:0]  target_bg;
  rand bit [`BA_WIDTH-1:0]  target_ba;
  rand bit [`ROW_WIDTH-1:0] target_row;
  rand bit [`COL_WIDTH-1:0] target_col;

  bit [`COL_WIDTH-1:0] col_addr[$];

  // CA5=1 : BL16 OTF
  // CA5=0 : BL32
  bit ca5_mode = 1'b0;

  // Used only for BL16 OTF:
  // 0 = lower half, 1 = upper half
  bit col_10 = 1'b1;

  // 0 = original base column
  // 1 = next base column (+16)
  bit next_column = 1'b0;

  function new(string name = "ddr5_wr_bl16_otf_bl32_1600_seq");
    super.new(name);
  endfunction

  task body();

    seq = ddr5_seq_item::type_id::create("seq");
    dummy_seq = ddr5_seq_item::type_id::create("dummy_seq");

    `uvm_info("SEQ", "GENERATING TRANSACTION", UVM_LOW)

    // 1. MRW - Always configure BL32_OTF
    start_item(seq);

    if (!seq.randomize() with {
      cmd == MRW;
      bl == BL32_OTF;
      rl == RL22;
      wr_preamble == WR_PRE_2TCK;
      wr_postamble == WR_PSTBLE_1_5TCK;
    })
      `uvm_fatal("SEQ_MRW", "MRW RANDOMIZATION FAILED")

    finish_item(seq);

    `uvm_info("SEQ_MRW",
      $sformatf("MRW -> BL=%s RL=%s",
        seq.bl.name(), seq.rl.name()), UVM_LOW)

    // 2. Randomize address
    if (!this.randomize() with {
      target_col[3:0] == 4'b0000;
      target_col[10] == 1'b0;
      target_col <= 960;
    })
      `uvm_fatal("SEQ_RAND", "ADDRESS RANDOMIZATION FAILED")

    // Select base column
    if (next_column)
      target_col = target_col + 16;

    col_addr.delete();

    // Lower half: C10=0
    col_addr.push_back(target_col);

    // Upper half: C10=1
    col_addr.push_back(target_col | (1 << 10));

    `uvm_info("SEQ_RAND",
      $sformatf("BG=%0d BA=%0d ROW=%0d LOWER_COL=%0d UPPER_COL=%0d",
        target_bg, target_ba, target_row,
        col_addr[0], col_addr[1]), UVM_LOW)

    // 3. ACTIVATE
    start_item(seq);

    if (!seq.randomize() with {
      cmd == ACTIVATE;
      bg == target_bg;
      ba == target_ba;
      row == target_row;
    })
      `uvm_fatal("SEQ_ACTIVATE", "ACTIVATE RANDOMIZATION FAILED")

    finish_item(seq);

    `uvm_info("SEQ_ACTIVATE",
      $sformatf("ACTIVATE BG=%0d BA=%0d ROW=%0d",
        seq.bg, seq.ba, seq.row), UVM_LOW)

    // 4. FIRST WRITE
    start_item(seq);

    if (!seq.randomize() with {
      cmd == WRITE;
      bl == BL32_OTF;
      bg == target_bg;
      ba == target_ba;

      col == ((ca5_mode == 1'b1) ?
               (col_10 ? col_addr[1] : col_addr[0]) :
               col_addr[0]);

      ca5 == ca5_mode;

      col[10] == ((ca5_mode == 1'b1) ? col_10 : 1'b0);
    })
      `uvm_fatal("SEQ_WRITE", "FIRST WRITE RANDOMIZATION FAILED")

    seq.bl32_second_write = 1'b0;

    finish_item(seq);

    `uvm_info("SEQ_WRITE",
      $sformatf("FIRST WRITE: BL=%s CA5=%0b COL=%0d C10=%0b",
        seq.bl.name(), seq.ca5, seq.col, seq.col[10]), UVM_LOW)

    // 5. SECOND WRITE - Only for BL32
    if (ca5_mode == 1'b0) begin

      start_item(dummy_seq);

      if (!dummy_seq.randomize() with {
        cmd == WRITE;
        bl == BL32_OTF;
        bg == target_bg;
        ba == target_ba;
        col == col_addr[1];
        ca5 == 1'b0;
        col[10] == 1'b1;
      })
        `uvm_fatal("SEQ_DUMMY_WRITE",
          "SECOND WRITE RANDOMIZATION FAILED")

      // Use the upper 16-beat payload
      dummy_seq.dq_burst = seq.dq_burst;
      dummy_seq.bl32_second_write = 1'b1;

      finish_item(dummy_seq);

      `uvm_info("SEQ_DUMMY_WRITE",
        $sformatf("SECOND WRITE: COL=%0d C10=%0b",
          dummy_seq.col, dummy_seq.col[10]), UVM_LOW)

    end

    // 6. FIRST READ
    start_item(seq);

    if (!seq.randomize() with {
      cmd == READ;
      bl == BL32_OTF;
      rl == RL22;
      bg == target_bg;
      ba == target_ba;

      col == ((ca5_mode == 1'b1) ?
               (col_10 ? col_addr[1] : col_addr[0]) :
               col_addr[0]);

      ca5 == ca5_mode;

      col[10] == ((ca5_mode == 1'b1) ? col_10 : 1'b0);
    })
      `uvm_fatal("SEQ_READ", "FIRST READ RANDOMIZATION FAILED")

    seq.bl32_second_read = 1'b0;

    finish_item(seq);

    `uvm_info("SEQ_READ",
      $sformatf("FIRST READ: BL=%s CA5=%0b COL=%0d C10=%0b",
        seq.bl.name(), seq.ca5, seq.col, seq.col[10]), UVM_LOW)

    // 7. SECOND READ - Only for BL32
    if (ca5_mode == 1'b0) begin

      start_item(dummy_seq);

      if (!dummy_seq.randomize() with {
        cmd == READ;
        bl == BL32_OTF;
        rl == RL22;
        bg == target_bg;
        ba == target_ba;
        col == col_addr[1];
        ca5 == 1'b0;
        col[10] == 1'b1;
      })
        `uvm_fatal("SEQ_DUMMY_READ",
          "SECOND READ RANDOMIZATION FAILED")

      dummy_seq.bl32_second_read = 1'b1;

      finish_item(dummy_seq);

      `uvm_info("SEQ_DUMMY_READ",
        $sformatf("SECOND READ: COL=%0d C10=%0b",
          dummy_seq.col, dummy_seq.col[10]), UVM_LOW)

    end

  endtask

endclass
*/



class ddr5_wr_bl16_otf_bl32_1600_seq extends uvm_sequence #(ddr5_seq_item);

  `uvm_object_utils(ddr5_wr_bl16_otf_bl32_1600_seq)

  ddr5_seq_item seq;

  rand bit [`BG_WIDTH-1:0]  target_bg;
  rand bit [`BA_WIDTH-1:0]  target_ba;
  rand bit [`ROW_WIDTH-1:0] target_row;
  rand bit [`COL_WIDTH-1:0] target_col;

  // 0 = BL16 OTF lower half
  // 1 = BL16 OTF upper half
  bit select_upper_half = 1'b1;

  function new(string name = "ddr5_wr_bl16_otf_bl32_1600_seq");
    super.new(name);
  endfunction

  task body();

    seq = ddr5_seq_item::type_id::create("seq");

    `uvm_info("SEQ", "GENERATING BL16 OTF TRANSACTION", UVM_LOW)

    // 1. MRW - Configure BL32 OTF

    start_item(seq);

    if (!seq.randomize() with {
      cmd == MRW;
      bl == BL32_OTF;
      rl == RL22;
      wr_preamble == WR_PRE_2TCK;
      wr_postamble == WR_PSTBLE_1_5TCK;
    })
      `uvm_fatal("SEQ_MRW", "MRW RANDOMIZATION FAILED")

    finish_item(seq);

    `uvm_info("SEQ_MRW",
      $sformatf("MRW BL=%s RL=%s",
        seq.bl.name(), seq.rl.name()), UVM_LOW)


    // 2. Randomize address

    if (!this.randomize() with {
      target_col[2:0] == 3'b000;
      target_col[10] == 1'b0;
    })
      `uvm_fatal("SEQ_RAND", "ADDRESS RANDOMIZATION FAILED")

    `uvm_info("SEQ_RAND",
      $sformatf("BG=%0d BA=%0d ROW=%0d BASE_COL=%0d",
        target_bg, target_ba, target_row, target_col), UVM_LOW)


    // 3. ACTIVATE

    start_item(seq);

    if (!seq.randomize() with {
      cmd == ACTIVATE;
      bg == target_bg;
      ba == target_ba;
      row == target_row;
    })
      `uvm_fatal("SEQ_ACTIVATE", "ACTIVATE RANDOMIZATION FAILED")

    finish_item(seq);

    `uvm_info("SEQ_ACTIVATE",
      $sformatf("ACTIVATE BG=%0d BA=%0d ROW=%0d",
        seq.bg, seq.ba, seq.row), UVM_LOW)


    // 4. WRITE - BL16 OTF

    start_item(seq);

    if (!seq.randomize() with {
      cmd == WRITE;
      bl == BL32_OTF;
      bg == target_bg;
      ba == target_ba;

      col[9:0] == target_col[9:0];

      ca5 == 1'b1;
      col[10] == select_upper_half;
    })
      `uvm_fatal("SEQ_WRITE", "BL16 OTF WRITE RANDOMIZATION FAILED")

    seq.bl32_second_write = 1'b0;

    finish_item(seq);

    `uvm_info("SEQ_WRITE",
      $sformatf("BL16 OTF WRITE BG=%0d BA=%0d ROW=%0d COL=%0d CA5=%0b C10=%0b",
        seq.bg, seq.ba, target_row, seq.col,
        seq.ca5, seq.col[10]), UVM_LOW)


    // 5. READ - Same address and same half

    start_item(seq);

    if (!seq.randomize() with {
      cmd == READ;
      bl == BL32_OTF;
      rl == RL22;
      bg == target_bg;
      ba == target_ba;

      col[9:0] == target_col[9:0];

      ca5 == 1'b1;
      col[10] == select_upper_half;
    })
      `uvm_fatal("SEQ_READ", "BL16 OTF READ RANDOMIZATION FAILED")

    seq.bl32_second_read = 1'b0;

    finish_item(seq);

    `uvm_info("SEQ_READ",
      $sformatf("BL16 OTF READ BG=%0d BA=%0d COL=%0d CA5=%0b C10=%0b",
        seq.bg, seq.ba, seq.col,
        seq.ca5, seq.col[10]), UVM_LOW)

  endtask

endclass

