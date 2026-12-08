//------------------------------------------------------------------------------
// Component    : ddr5_rd_without_wr_bl16_seq
// Test Owner   : Parikshith
//
// Description  :
//   DDR5 BL16 READ sequence to perform a READ operation without
//   a preceding WRITE command after ACTIVATE.
//------------------------------------------------------------------------------

class ddr5_rd_without_wr_bl16_seq extends uvm_sequence #(ddr5_seq_item);

  `uvm_object_utils(ddr5_rd_without_wr_bl16_seq)

  ddr5_seq_item seq;

  rand bit [`BG_WIDTH-1:0]  target_bg;
  rand bit [`BA_WIDTH-1:0]  target_ba;
  rand bit [`ROW_WIDTH-1:0] target_row;
  rand bit [`COL_WIDTH-1:0] target_col;

  function new(string name = "ddr5_rd_without_wr_bl16_seq");
    super.new(name);
  endfunction

  task body();

    seq = ddr5_seq_item::type_id::create("seq");

    `uvm_info("SEQ", "Generating READ-only transaction", UVM_LOW)

    // Mode Register Configuration
    start_item(seq);

    if (!seq.randomize() with {cmd == MRW; bl == BL16; rl == RL22; wr_preamble == WR_PRE_4TCK; wr_postamble == WR_PSTBLE_0_5TCK;})
      `uvm_error("SEQ_MRW", "Randomization failed")

    finish_item(seq);

    `uvm_info("SEQ_MRW", $sformatf("MRW -> BL=%s RL=%s WR_PRE=%s WR_POST=%s", seq.bl.name(), seq.rl.name(), seq.wr_preamble.name(), seq.wr_postamble.name()), UVM_LOW)

    // Random Address Generation
    if (!this.randomize() with {target_col[2:0] == 3'b000;})
      `uvm_error("SEQ_RAND", "Address randomization failed")

    `uvm_info("SEQ_RAND", $sformatf("RANDOM_ADDR -> BG=%0d BA=%0d ROW=%0d COL=%0d", target_bg, target_ba, target_row, target_col), UVM_LOW)

    // ACTIVATE
    start_item(seq);

    if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_error("SEQ_ACTIVATE", "Randomization failed")

    finish_item(seq);

    `uvm_info("SEQ_ACTIVATE", $sformatf("ACTIVATE -> BG=%0d BA=%0d ROW=%0d", seq.bg, seq.ba, seq.row), UVM_LOW)

    // READ
    start_item(seq);

    if (!seq.randomize() with {cmd == READ; bl == BL16; rl == RL22; bg == target_bg; ba == target_ba; col == target_col; seq.ap_n == 1'b1;})
      `uvm_error("SEQ_READ", "Randomization failed")

    finish_item(seq);

    `uvm_info("SEQ_READ", $sformatf("READ -> BG=%0d BA=%0d COL=%0d BL=%s RL=%s", seq.bg, seq.ba, seq.col, seq.bl.name(), seq.rl.name()), UVM_LOW)

  endtask

endclass

