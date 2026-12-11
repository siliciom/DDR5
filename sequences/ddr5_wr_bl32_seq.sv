//------------------------------------------------------------------------------
// Component    : ddr5_wr_bl32_seq
// Test Owner   : Rani
//
// Description  :
//   Generates DDR5 BL32 write and read transactions for an x4 device.
//   Performs two WRITE and two READ commands using C10 = 0 and C10 = 1.
//------------------------------------------------------------------------------

class ddr5_wr_bl32_seq extends uvm_sequence #(ddr5_seq_item);

  `uvm_object_utils(ddr5_wr_bl32_seq)

  ddr5_seq_item seq;
  ddr5_seq_item second_seq;

  rand bit [`BG_WIDTH-1:0]  target_bg;
  rand bit [`BA_WIDTH-1:0]  target_ba;
  rand bit [`ROW_WIDTH-1:0] target_row;
  rand bit [9:0]            target_col;

  bit [9:0] first_col;
  bit [9:0] second_col;

  function new(string name = "ddr5_wr_bl32_seq");
    super.new(name);
  endfunction

  task body();

    seq        = ddr5_seq_item::type_id::create("seq");
    second_seq = ddr5_seq_item::type_id::create("second_seq");

    // 1. MRW - Configure BL32
    start_item(seq);
    if (!seq.randomize() with {cmd == MRW; bl == BL32; rl == RL22; wr_preamble == WR_PRE_4TCK; wr_postamble == WR_PSTBLE_1_5TCK;})
      `uvm_fatal("SEQ_MRW", "MRW RANDOMIZATION FAILED")
    finish_item(seq);

    // 2. Generate random column address
    if (!this.randomize() with {target_col[2:0] == 3'b000; target_col <= 10'd1000;})
      `uvm_fatal("SEQ_ADDR", "ADDRESS RANDOMIZATION FAILED")

    first_col  = target_col;
    second_col = first_col + 10'd16;

    `uvm_info("SEQ_ADDR", $sformatf("FIRST COL=%0d SECOND COL=%0d", first_col, second_col), UVM_LOW)

    // 3. ACTIVATE
    start_item(seq);
    if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_fatal("SEQ_ACT", "ACTIVATE RANDOMIZATION FAILED")
    finish_item(seq);

    // 4. FIRST WRITE
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE; bl == BL32; bg == target_bg; ba == target_ba; row == target_row; col[9:0] == first_col; col[10] == 1'b0;})
      `uvm_fatal("SEQ_WR1", "FIRST WRITE RANDOMIZATION FAILED")

    seq.bl32_second_write = 1'b0;
    seq.bl32_second_read  = 1'b0;

    finish_item(seq);

    `uvm_info("SEQ_WR1", $sformatf("FIRST WRITE C10=%0b COL_LOW=%0d", seq.col[10], seq.col[9:0]), UVM_LOW)

    // 5. SECOND WRITE
    start_item(second_seq);
    if (!second_seq.randomize() with {cmd == WRITE; bl == BL32; bg == target_bg; ba == target_ba; row == target_row; col[9:0] == second_col; col[10] == 1'b1;})
      `uvm_fatal("SEQ_WR2", "SECOND WRITE RANDOMIZATION FAILED")

    // Use the same payload for the second half
    second_seq.dq_burst = seq.dq_burst;

    second_seq.bl32_second_write = 1'b1;
    second_seq.bl32_second_read  = 1'b0;

    finish_item(second_seq);

    `uvm_info("SEQ_WR2", $sformatf("SECOND WRITE C10=%0b COL_LOW=%0d", second_seq.col[10], second_seq.col[9:0]), UVM_LOW)

    // 6. FIRST READ
    start_item(seq);
    if (!seq.randomize() with {cmd == READ; bl == BL32; rl == RL22; bg == target_bg; ba == target_ba; row == target_row; col[9:0] == first_col; col[10] == 1'b0;})
      `uvm_fatal("SEQ_RD1", "FIRST READ RANDOMIZATION FAILED")

    seq.bl32_second_write = 1'b0;
    seq.bl32_second_read  = 1'b0;

    finish_item(seq);

    // 7. SECOND READ
    start_item(second_seq);
    if (!second_seq.randomize() with {cmd == READ; bl == BL32; rl == RL22; bg == target_bg; ba == target_ba; row == target_row; col[9:0] == second_col; col[10] == 1'b1;})
      `uvm_fatal("SEQ_RD2", "SECOND READ RANDOMIZATION FAILED")

    second_seq.bl32_second_write = 1'b0;
    second_seq.bl32_second_read  = 1'b1;

    finish_item(second_seq);

    `uvm_info("SEQ_RD2", $sformatf("SECOND READ C10=%0b COL_LOW=%0d", second_seq.col[10], second_seq.col[9:0]), UVM_LOW)

  endtask

endclass
