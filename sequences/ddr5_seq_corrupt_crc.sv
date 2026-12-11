//------------------------------------------------------------------------------
// Component    : ddr5_seq_corrupt_crc
// Test Owner   : Parikshith
//
// Description  :
//   DDR5 CRC corruption sequence to enable CRC through MR50 and perform
//   WRITE with CRC corruption followed by a READ operation.
//------------------------------------------------------------------------------

class ddr5_seq_corrupt_crc extends uvm_sequence #(ddr5_seq_item);

  `uvm_object_utils(ddr5_seq_corrupt_crc)

  ddr5_seq_item seq;

  rand bit [`BG_WIDTH-1:0]  target_bg;
  rand bit [`BA_WIDTH-1:0]  target_ba;
  rand bit [`ROW_WIDTH-1:0] target_row;
  rand bit [`COL_WIDTH-1:0] target_col;

  bit [`COL_WIDTH-1:0] col_addr[$];
  bit [`COL_WIDTH-1:0] pop_addr;

  function new(string name = "ddr5_seq_corrupt_crc");
    super.new(name);
  endfunction

  task body();

    seq = ddr5_seq_item::type_id::create("seq");
    `uvm_info("SEQ", "Generating transaction", UVM_LOW)

    // MRW
    start_item(seq);

    if (!seq.randomize() with {cmd == MRW; bl == BL16; rl == RL22; wr_preamble == WR_PRE_4TCK; wr_postamble == WR_PSTBLE_1_5TCK;})
      `uvm_error("SEQ_MRW", "Randomization failed")

    finish_item(seq);

    `uvm_info("SEQ_MRW", $sformatf("MRW -> BL=%s RL=%s WR_PRE=%s WR_POST=%s", seq.bl.name(), seq.rl.name(), seq.wr_preamble.name(), seq.wr_postamble.name()), UVM_LOW)

    // MR50 - Enable CRC
    seq.crc_en = 1'b1;
    start_item(seq);

    if (!seq.randomize() with {cmd == MRW; mra == 8'd50; mr_opcode[0] == 1'b1;})
      `uvm_error("SEQ_MR50", "MR50 CRC randomization failed")

    finish_item(seq);

    `uvm_info("SEQ_MR50", $sformatf("MR50 -> MRA=%0d DATA=%0h CRC_EN=%0b", seq.mra, seq.mr_opcode, seq.mr_opcode[0]), UVM_LOW)

    // Randomization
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

    seq.crc_corrupt_en = 1'b1;

    if (!seq.randomize() with {cmd == WRITE; bl == BL16; bg == target_bg; ba == target_ba; col == target_col;})
      `uvm_error("SEQ_WRITE", "Randomization failed")

    col_addr.push_back(seq.col);
    finish_item(seq);

    `uvm_info("SEQ_WRITE", $sformatf("WRITE -> BG=%0d BA=%0d ROW=%0d COL=%0d BL=%s", seq.bg, seq.ba, target_row, seq.col, seq.bl.name()), UVM_LOW)

    // READ
    if (col_addr.size() > 0) begin

      start_item(seq);

      pop_addr = col_addr.pop_front();

      if (!seq.randomize() with {cmd == READ; bl == BL16; rl == RL22; bg == target_bg; ba == target_ba; col == pop_addr;})
        `uvm_error("SEQ_READ", "Randomization failed")

      finish_item(seq);

      `uvm_info("SEQ_READ", $sformatf("READ -> BG=%0d BA=%0d COL=%0d BL=%s RL=%s", seq.bg, seq.ba, seq.col, seq.bl.name(), seq.rl.name()), UVM_LOW)

    end
    else begin
      `uvm_error("SEQ_READ", "Address queue is empty")
    end

  endtask

endclass

