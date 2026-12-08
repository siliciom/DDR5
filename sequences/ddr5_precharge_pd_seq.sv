//------------------------------------------------------------------------------
// Component    : ddr5_precharge_pd_seq
// Test Owner   : Parikshith
//
// Description  :
//   DDR5 sequence to perform ACTIVATE, WRITE, and PRECHARGE operations,
//   followed by Precharged Power-Down entry and exit at 1600 MHz.
//------------------------------------------------------------------------------

class ddr5_precharge_pd_seq extends uvm_sequence #(ddr5_seq_item);

  `uvm_object_utils(ddr5_precharge_pd_seq)

  ddr5_seq_item seq;

  rand bit [`BG_WIDTH-1:0]  target_bg;
  rand bit [`BA_WIDTH-1:0]  target_ba;
  rand bit [`ROW_WIDTH-1:0] target_row;
  rand bit [`COL_WIDTH-1:0] target_col;

  function new(string name = "ddr5_precharge_pd_seq");
    super.new(name);
  endfunction

  task body();

    seq = ddr5_seq_item::type_id::create("seq");

    `uvm_info("SEQ", "Generating Precharged Power-Down sequence", UVM_LOW)

    // MRW
    start_item(seq);
    if (!seq.randomize() with { cmd == MRW; bl == BL16; rl == RL22; wr_preamble == WR_PRE_4TCK; wr_postamble == WR_PSTBLE_0_5TCK; })
      `uvm_fatal("SEQ_MRW", "MRW randomization failed")
    finish_item(seq);

    // RANDOMIZATION
    if (!this.randomize() with { target_col[2:0] == 3'b000; })
      `uvm_fatal("SEQ_RAND", "Address randomization failed")

    `uvm_info("SEQ_RAND", $sformatf("BG=%0d BA=%0d ROW=%0d COL=%0d", target_bg, target_ba, target_row, target_col), UVM_LOW)

    // ACTIVATE
    start_item(seq);
    if (!seq.randomize() with { cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row; })
      `uvm_fatal("SEQ_ACT", "ACTIVATE randomization failed")
    finish_item(seq);

    // WRITE
    start_item(seq);
    if (!seq.randomize() with { cmd == WRITE; bl == BL16; bg == target_bg; ba == target_ba; col == target_col; ap_n == 1'b1; foreach (dml_burst[i]) dml_burst[i] == ((i % 2) == 1); foreach (dmu_burst[i]) dmu_burst[i] == ((i % 2) == 1); })
      `uvm_fatal("SEQ_WRITE", "WRITE randomization failed")
    finish_item(seq);

    // PRECHARGE
    start_item(seq);
    if (!seq.randomize() with { cmd == PRECHARGE; bg == target_bg; ba == target_ba; })
      `uvm_fatal("SEQ_PRE", "PRECHARGE randomization failed")
    finish_item(seq);

    // POWER-DOWN ENTRY
    start_item(seq);
    if (!seq.randomize() with { cmd == PD_E; })
      `uvm_fatal("SEQ_PD_E", "Power-Down entry randomization failed")
    finish_item(seq);

    // POWER-DOWN EXIT
    start_item(seq);
    if (!seq.randomize() with { cmd == PD_X; })
      `uvm_fatal("SEQ_PD_X", "Power-Down exit randomization failed")
    finish_item(seq);

    `uvm_info("SEQ", "Precharged Power-Down sequence completed", UVM_LOW)

  endtask

endclass
