//------------------------------------------------------------------------------
// Component    : ddr5_all_cmd_fsm_seq
// Test Owner   : jyothi
//
// Description  : Verifies DDR5 command FSM operations including NOP, MRW,
//                ACTIVATE, WRITE, READ, PRECHARGE, auto-precharge, and BL32.
//------------------------------------------------------------------------------

class ddr5_all_cmd_fsm_seq extends uvm_sequence #(ddr5_seq_item);

  `uvm_object_utils(ddr5_all_cmd_fsm_seq)

  ddr5_seq_item seq;
  ddr5_seq_item second_seq;

  randc bit [`BG_WIDTH-1:0]  target_bg;
  rand  bit [`BA_WIDTH-1:0]  target_ba;
  rand  bit [`ROW_WIDTH-1:0] target_row;
  rand  bit [`COL_WIDTH-1:0] target_col;

  bit [`COL_WIDTH-1:0] col_addr[$];
  bit [`COL_WIDTH-1:0] pop_addr;

  bit [9:0] first_col;
  bit [9:0] second_col;

  function new(string name = "ddr5_all_cmd_fsm_seq");
    super.new(name);
  endfunction

  task body();

    seq        = ddr5_seq_item::type_id::create("seq");
    second_seq = ddr5_seq_item::type_id::create("second_seq");

    `uvm_info("SEQ", "Generating transaction", UVM_LOW)

    // NOP
    start_item(seq);
    if (!seq.randomize() with {cmd == NOP;})
      `uvm_error("SEQ_NOP", "Randomization failed")
    finish_item(seq);

    // MRW
    start_item(seq);
    if (!seq.randomize() with {cmd == MRW; bl == BL16; rl == RL22; wr_preamble == WR_PRE_4TCK; wr_postamble == WR_PSTBLE_1_5TCK;})
      `uvm_error("SEQ_MRW", "Randomization failed")
    finish_item(seq);

    `uvm_info("SEQ_MRW", $sformatf("MRW -> BL=%s RL=%s WR_PRE=%s WR_POST=%s", seq.bl.name(), seq.rl.name(), seq.wr_preamble.name(), seq.wr_postamble.name()), UVM_LOW)

    // Randomization

    /*
    $display("**********************1...ACT>>WR>>RD>>PRE****************");

    if (!this.randomize() with {target_col[2:0] == 3'b000;})
      `uvm_error("SEQ_RAND", "Address randomization failed")

    `uvm_info("SEQ_RAND", $sformatf("RANDOM_ADDR -> BG=%0d BA=%0d ROW=%0d COL=%0d", target_bg, target_ba, target_row, target_col), UVM_LOW)

    // ACTIVATE
    start_item(seq);
    if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_error("SEQ_ACTIVATE", "Randomization failed")
    finish_item(seq);

    `uvm_info("SEQ_ACTIVATE", $sformatf("ACTIVATE -> BG=%0d BA=%0d ROW=%0d", seq.bg, seq.ba, seq.row), UVM_LOW)

    // WRITE
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE; bl == BL16; bg == target_bg; ba == target_ba; col == target_col; ap_n == 1'b1;})
      `uvm_error("SEQ_WRITE", "Randomization failed")

    col_addr.push_back(seq.col);

    finish_item(seq);

    `uvm_info("SEQ_WRITE", $sformatf("WRITE -> BG=%0d BA=%0d ROW=%0d COL=%0d BL=%s", seq.bg, seq.ba, target_row, seq.col, seq.bl.name()), UVM_LOW)

    // READ
    if (col_addr.size() > 0) begin

      start_item(seq);
      pop_addr = col_addr.pop_front();

      if (!seq.randomize() with {cmd == READ; bl == BL16; rl == RL22; bg == target_bg; ba == target_ba; col == pop_addr; ap_n == 1'b1;})
        `uvm_error("SEQ_READ", "Randomization failed")

      finish_item(seq);

      `uvm_info("SEQ_READ", $sformatf("READ -> BG=%0d BA=%0d COL=%0d BL=%s RL=%s", seq.bg, seq.ba, seq.col, seq.bl.name(), seq.rl.name()), UVM_LOW)

    end
    else begin
      `uvm_error("SEQ_READ", "Address queue is empty")
    end

    // PRECHARGE
    start_item(seq);
    if (!seq.randomize() with {cmd == PRECHARGE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_error("SEQ_PRE", "random failed")
    finish_item(seq);
    */

    // ACT -> WR -> RD_AP
    $display("**********************2...ACT>>WR>>RD_AP****************");

    if (!this.randomize() with {target_col[2:0] == 3'b000;})
      `uvm_error("SEQ_RAND", "Address randomization failed")

    `uvm_info("SEQ_RAND", $sformatf("RANDOM_ADDR -> BG=%0d BA=%0d ROW=%0d COL=%0d", target_bg, target_ba, target_row, target_col), UVM_LOW)

    // ACTIVATE
    start_item(seq);
    if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_error("SEQ_ACTIVATE", "Randomization failed")
    finish_item(seq);

    `uvm_info("SEQ_ACTIVATE", $sformatf("ACTIVATE -> BG=%0d BA=%0d ROW=%0d", seq.bg, seq.ba, seq.row), UVM_LOW)

    // WRITE
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE; bl == BL16; bg == target_bg; ba == target_ba; col == target_col; ap_n == 1'b1; foreach(dm_burst[i]) dm_burst[i] == 1;})
      `uvm_error("SEQ_WRITE", "Randomization failed")

    col_addr.push_back(seq.col);

    finish_item(seq);

    `uvm_info("SEQ_WRITE", $sformatf("WRITE -> BG=%0d BA=%0d ROW=%0d COL=%0d BL=%s", seq.bg, seq.ba, target_row, seq.col, seq.bl.name()), UVM_LOW)

    // READ_AP
    if (col_addr.size() > 0) begin

      start_item(seq);
      pop_addr = col_addr.pop_front();

      if (!seq.randomize() with {cmd == READ; bl == BL16; rl == RL22; bg == target_bg; ba == target_ba; col == pop_addr; ap_n == 1'b1;})
        `uvm_error("SEQ_READ_AP", "Randomization failed")

      finish_item(seq);

      `uvm_info("SEQ_READ_AP", $sformatf("READ_AP -> BG=%0d BA=%0d COL=%0d BL=%s RL=%s", seq.bg, seq.ba, seq.col, seq.bl.name(), seq.rl.name()), UVM_LOW)

    end
    else begin
      `uvm_error("SEQ_READ_AP", "Address queue is empty")
    end

    // WRITE
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE; bl == BL16; bg == target_bg; ba == target_ba; col == target_col; ap_n == 1'b1; foreach(dm_burst[i]) dm_burst[i] == 1;})
      `uvm_error("SEQ_WRITE", "Randomization failed")

    col_addr.push_back(seq.col);

    finish_item(seq);

    `uvm_info("SEQ_WRITE", $sformatf("WRITE -> BG=%0d BA=%0d ROW=%0d COL=%0d BL=%s", seq.bg, seq.ba, target_row, seq.col, seq.bl.name()), UVM_LOW)

    // PRECHARGE
    start_item(seq);
    if (!seq.randomize() with {cmd == PRECHARGE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_error("SEQ_PRE", "random failed")
    finish_item(seq);

    /*
    // ACT -> WRITE -> PRE
    $display("**********************3...ACT>>WRITE>>PRE****************");

    if (!this.randomize() with {target_col[2:0] == 3'b000;})
      `uvm_error("SEQ_RAND", "Address randomization failed")

    `uvm_info("SEQ_RAND", $sformatf("RANDOM_ADDR -> BG=%0d BA=%0d ROW=%0d COL=%0d", target_bg, target_ba, target_row, target_col), UVM_LOW)

    // ACTIVATE
    start_item(seq);
    if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_error("SEQ_ACTIVATE", "Randomization failed")
    finish_item(seq);

    `uvm_info("SEQ_ACTIVATE", $sformatf("ACTIVATE -> BG=%0d BA=%0d ROW=%0d", seq.bg, seq.ba, seq.row), UVM_LOW)

    // WRITE
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE; bl == BL16; bg == target_bg; ba == target_ba; col == target_col; ap_n == 1'b1;})
      `uvm_error("SEQ_WRITE", "Randomization failed")

    col_addr.push_back(seq.col);

    finish_item(seq);

    `uvm_info("SEQ_WRITE", $sformatf("WRITE -> BG=%0d BA=%0d ROW=%0d COL=%0d BL=%s", seq.bg, seq.ba, target_row, seq.col, seq.bl.name()), UVM_LOW)

    // PRECHARGE
    start_item(seq);
    if (!seq.randomize() with {cmd == PRECHARGE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_error("SEQ_PRE", "random failed")
    finish_item(seq);

    // ACT -> WR_AP
    $display("**********************4...ACT>>WR>AP****************");

    if (!this.randomize() with {target_col[2:0] == 3'b000;})
      `uvm_error("SEQ_RAND", "Address randomization failed")

    `uvm_info("SEQ_RAND", $sformatf("RANDOM_ADDR -> BG=%0d BA=%0d ROW=%0d COL=%0d", target_bg, target_ba, target_row, target_col), UVM_LOW)

    // ACTIVATE
    start_item(seq);
    if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_error("SEQ_ACTIVATE", "Randomization failed")
    finish_item(seq);

    `uvm_info("SEQ_ACTIVATE", $sformatf("ACTIVATE -> BG=%0d BA=%0d ROW=%0d", seq.bg, seq.ba, seq.row), UVM_LOW)

    // WRITE_AP
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE_AP; bl == BL16; bg == target_bg; ba == target_ba; col == target_col; ap_n == 1'b0;})
      `uvm_error("SEQ_WRITE", "Randomization failed")

    col_addr.push_back(seq.col);

    finish_item(seq);

    `uvm_info("SEQ_WRITE", $sformatf("WRITE -> BG=%0d BA=%0d ROW=%0d COL=%0d BL=%s", seq.bg, seq.ba, target_row, seq.col, seq.bl.name()), UVM_LOW)

    // Remaining commented-out command flows are preserved here in the original source.
    */

    // ACT -> BL32 WR/DWR -> RD/DRD -> PRE

    // Generate random column address
    if (!this.randomize() with {target_col[2:0] == 3'b000; target_col <= 10'd1000;})
      `uvm_fatal("SEQ_ADDR", "ADDRESS RANDOMIZATION FAILED")

    first_col  = target_col;
    second_col = first_col + 10'd16;

    `uvm_info("SEQ_ADDR", $sformatf("FIRST COL=%0d SECOND COL=%0d", first_col, second_col), UVM_LOW)

    // ACTIVATE
    start_item(seq);
    if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_fatal("SEQ_ACT", "ACTIVATE RANDOMIZATION FAILED")
    finish_item(seq);

    // FIRST WRITE
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE; bl == BL32; bg == target_bg; ba == target_ba; row == target_row; col[9:0] == first_col; col[10] == 1'b0;})
      `uvm_fatal("SEQ_WR1", "FIRST WRITE RANDOMIZATION FAILED")

    seq.bl32_second_write = 1'b0;
    seq.bl32_second_read  = 1'b0;

    finish_item(seq);

    `uvm_info("SEQ_WR1", $sformatf("FIRST WRITE C10=%0b COL_LOW=%0d", seq.col[10], seq.col[9:0]), UVM_LOW)

    // SECOND WRITE
    start_item(second_seq);
    if (!second_seq.randomize() with {cmd == WRITE; bl == BL32; bg == target_bg; ba == target_ba; row == target_row; col[9:0] == second_col; col[10] == 1'b1;})
      `uvm_fatal("SEQ_WR2", "SECOND WRITE RANDOMIZATION FAILED")

    // Use the same payload for the second half
    second_seq.dq_burst = seq.dq_burst;

    second_seq.bl32_second_write = 1'b1;
    second_seq.bl32_second_read  = 1'b0;

    finish_item(second_seq);

    `uvm_info("SEQ_WR2", $sformatf("SECOND WRITE C10=%0b COL_LOW=%0d", second_seq.col[10], second_seq.col[9:0]), UVM_LOW)

    // FIRST READ
    start_item(seq);
    if (!seq.randomize() with {cmd == READ; bl == BL32; rl == RL22; bg == target_bg; ba == target_ba; row == target_row; col[9:0] == first_col; col[10] == 1'b0;})
      `uvm_fatal("SEQ_RD1", "FIRST READ RANDOMIZATION FAILED")

    seq.bl32_second_write = 1'b0;
    seq.bl32_second_read  = 1'b0;

    finish_item(seq);

    // SECOND READ
    start_item(second_seq);
    if (!second_seq.randomize() with {cmd == READ; bl == BL32; rl == RL22; bg == target_bg; ba == target_ba; row == target_row; col[9:0] == second_col; col[10] == 1'b1;})
      `uvm_fatal("SEQ_RD2", "SECOND READ RANDOMIZATION FAILED")

    second_seq.bl32_second_write = 1'b0;
    second_seq.bl32_second_read  = 1'b1;

    finish_item(second_seq);

    `uvm_info("SEQ_RD2", $sformatf("SECOND READ C10=%0b COL_LOW=%0d", second_seq.col[10], second_seq.col[9:0]), UVM_LOW)

    // PRECHARGE
    start_item(seq);
    if (!seq.randomize() with {cmd == PRECHARGE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_error("SEQ_PRE", "random failed")
    finish_item(seq);

    // ACT -> BL32 WR -> DWR + AP

    // Random address, column aligned to 16
    if (!this.randomize() with {target_col[3:0] == 4'b0000; target_col[10] == 1'b0;})
      `uvm_fatal("SEQ_RAND", "Address randomization failed")

    // ACTIVATE
    start_item(seq);
    if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_fatal("SEQ_ACT", "ACTIVATE randomization failed")
    finish_item(seq);

    `uvm_info("SEQ_ACT", $sformatf("ACT BG=%0d BA=%0d ROW=%0d", seq.bg, seq.ba, seq.row), UVM_LOW)

    // FIRST WRITE - Column = target_col
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE; bl == BL32; bg == target_bg; ba == target_ba; col == target_col; ap_n == 1'b1;})
      `uvm_fatal("SEQ_WRITE1", "First BL32 WRITE failed")

    seq.bl32_second_write = 1'b0;

    finish_item(seq);

    `uvm_info("SEQ_WR1", $sformatf("FIRST WRITE BG=%0d BA=%0d ROW=%0d COL=%0d", seq.bg, seq.ba, target_row, seq.col), UVM_LOW)

    // SECOND WRITE (auto-precharge) - C10 = 1
    start_item(second_seq);
    if (!second_seq.randomize() with {cmd == WRITE_AP; bl == BL32; bg == target_bg; ba == target_ba; col == {1'b1, target_col[9:0]};})
      `uvm_fatal("SEQ_WRITE2", "Second BL32 WRITE failed")

    second_seq.ap_n = 1'b0;
    second_seq.bl32_second_write = 1'b1;

    finish_item(second_seq);

    `uvm_info("SEQ_WR2", $sformatf("SECOND WRITE BG=%0d BA=%0d ROW=%0d COL=%0d", second_seq.bg, second_seq.ba, target_row, second_seq.col), UVM_LOW)

  endtask

endclass
