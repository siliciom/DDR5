//------------------------------------------------------------------------------
// Component    : ddr5_bl16_bc8otf_wap_seq
// Test Owner   : jyothi
//
// Description  : Configures BC8 OTF mode, performs ACTIVATE, and issues
//                a BC8 OTF WRITE_AP command.
//------------------------------------------------------------------------------

class ddr5_bl16_bc8otf_wap_seq extends uvm_sequence #(ddr5_seq_item);

  `uvm_object_utils(ddr5_bl16_bc8otf_wap_seq)

  ddr5_seq_item seq;

  rand bit [`BG_WIDTH-1:0]  target_bg;
  rand bit [`BA_WIDTH-1:0]  target_ba;
  rand bit [`ROW_WIDTH-1:0] target_row;
  rand bit [`COL_WIDTH-1:0] target_col;

  bit [`COL_WIDTH-1:0] col_addr[$];
  bit [`COL_WIDTH-1:0] pop_addr;

  function new(string name = "ddr5_bl16_bc8otf_wap_seq");
    super.new(name);
  endfunction

  task body();

    seq = ddr5_seq_item::type_id::create("seq");

    `uvm_info("SEQ", "GENERATING TRANSACTION", UVM_LOW)

    // 1. MRW - Configure BC8 OTF

    start_item(seq);
    if (!seq.randomize() with {cmd == MRW; bl == BC8_OTF; rl == RL22; wr_preamble == WR_PRE_2TCK; wr_postamble == WR_PSTBLE_1_5TCK;})
      `uvm_error("SEQ_MRW", "MRW RANDOMIZATION FAILED")
    finish_item(seq);

    `uvm_info("SEQ_MRW", $sformatf("MRW -> BL=%s RL=%s WR_PRE=%s WR_POST=%s", seq.bl.name(), seq.rl.name(), seq.wr_preamble.name(), seq.wr_postamble.name()), UVM_LOW)

    // 2. Randomization

    if (!this.randomize() with {target_col[3] == 1'b0; target_col[2:0] == 3'b000;})
      `uvm_error("SEQ_RAND", "Address randomization failed")

    `uvm_info("SEQ_RAND", $sformatf("BC8 RANDOM_ADDR -> BG=%0d BA=%0d ROW=%0d TARGET_COL=%0d C3=%0d", target_bg, target_ba, target_row, target_col, target_col[3]), UVM_LOW)

    // 3. ACTIVATE

    start_item(seq);
    if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_error("SEQ_ACTIVATE", "ACTIVATE RANDOMIZATION FAILED")
    finish_item(seq);

    `uvm_info("SEQ_ACTIVATE", $sformatf("ACTIVATE BG %0d BA %0d ROW %0d", seq.bg, seq.ba, seq.row), UVM_LOW)

    // 4. WRITE_AP - BC8 OTF

    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE_AP; bl == BC8_OTF; bg == target_bg; ba == target_ba; col == target_col; ca5 == 0;})
      `uvm_error("SEQ_WRITE_AP", "BC8 WRITE_AP RANDOMIZATION FAILED")

    seq.ap_n = 1'b0;

    `uvm_info("SEQ_DEBUG", $sformatf("BEFORE finish_item: target_col=%0d seq.col=%0d seq.ca5=%0d", target_col, seq.col, seq.ca5), UVM_LOW)

    col_addr.push_back(seq.col);

    finish_item(seq);

    `uvm_info("SEQ_WRITE_AP", $sformatf("BC8 OTF WRITE_AP BL=%s CA5=%0d COL=%0d C3=%0d", seq.bl.name(), seq.ca5, seq.col, seq.col[3]), UVM_LOW)

  endtask

endclass

