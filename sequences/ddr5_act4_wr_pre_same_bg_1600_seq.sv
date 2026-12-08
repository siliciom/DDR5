//------------------------------------------------------------------------------
// Component    : ddr5_act4_wr_pre_same_bg_1600_seq
// Test Owner   : Saketh
//
// Description  :
//   DDR5 sequence to perform ACTIVATE, WRITE, READ, and PRECHARGE operations
//   on four banks within the same bank group at 1600 MHz.
//------------------------------------------------------------------------------

class ddr5_act4_wr_pre_same_bg_1600_seq extends uvm_sequence #(ddr5_seq_item);

  `uvm_object_utils(ddr5_act4_wr_pre_same_bg_1600_seq)

  ddr5_seq_item seq;

  rand bit [`BG_WIDTH-1:0]  target_bg;
  bit [`BA_WIDTH-1:0]       target_ba;
  rand bit [`ROW_WIDTH-1:0] target_row;
  rand bit [`COL_WIDTH-1:0] target_col;

  function new(string name = "ddr5_act4_wr_pre_same_bg_1600_seq");
    super.new(name);
  endfunction

  task body();

    seq = ddr5_seq_item::type_id::create("seq");

    // Randomize BG only once
    if (!this.randomize(target_bg))
      `uvm_fatal("SEQ_BG", "BG randomization failed")

    // Same BG, BA increments from 0 to 3
    for (int i = 0; i < 4; i++) begin

      target_ba = i;

      // Randomize ROW and COL for each bank
      if (!this.randomize(target_row, target_col) with { target_col[2:0] == 3'b000; })
        `uvm_fatal("SEQ_ADDR", "ROW/COL randomization failed")

      // ACTIVATE
      start_item(seq);
      if (!seq.randomize() with { cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row; })
        `uvm_fatal("SEQ_ACT", "ACTIVATE randomization failed")
      finish_item(seq);

      // WRITE
      start_item(seq);
      if (!seq.randomize() with { cmd == WRITE; bl == BL16; bg == target_bg; ba == target_ba; col == target_col; ap_n == 1'b1; foreach (dml_burst[j]) dml_burst[j] == 1'b1; foreach (dmu_burst[j]) dmu_burst[j] == 1'b1; })
        `uvm_fatal("SEQ_WR", "WRITE randomization failed")
      finish_item(seq);

      // READ
      start_item(seq);
      if (!seq.randomize() with { cmd == READ; bl == BL16; rl == RL22; bg == target_bg; ba == target_ba; col == target_col; ap_n == 1'b1; })
        `uvm_fatal("SEQ_RD", "READ randomization failed")
      finish_item(seq);

      // PRECHARGE
      start_item(seq);
      if (!seq.randomize() with { cmd == PRECHARGE; bg == target_bg; ba == target_ba; })
        `uvm_fatal("SEQ_PRE", "PRECHARGE randomization failed")
      finish_item(seq);

      `uvm_info("SEQ", $sformatf("ACT-WR-RD-PRE completed BG=%0d BA=%0d ROW=%0d COL=%0d", target_bg, target_ba, target_row, target_col), UVM_LOW)

    end

  endtask

endclass
