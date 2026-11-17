
 
class ddr5_seq_crc_m_wr extends uvm_sequence #(ddr5_seq_item);
 
  `uvm_object_utils(ddr5_seq_crc_m_wr)
 
  ddr5_seq_item seq;
 
  rand bit [`BG_WIDTH-1:0]  target_bg;

  rand bit [`BA_WIDTH-1:0]  target_ba;

  rand bit [`ROW_WIDTH-1:0] target_row;

  rand bit [`COL_WIDTH-1:0] target_col;
 
  rand int unsigned num;
 
  constraint counts {

    num == 4;

  }
 
  constraint col_alignment {

    target_col[3:0] == 4'b0000;

    target_col <= ((1 << `COL_WIDTH) - (num * 16));

  }
 
  function new(string name = "ddr5_seq_crc_m_wr");

    super.new(name);

  endfunction
 
  task body();
 
    int unsigned col_idx;
 
    seq = ddr5_seq_item::type_id::create("seq");
 
    // Configure BL16, RL22 and write pre/postamble.

    start_item(seq);

    if (!seq.randomize() with {

      cmd          == MRW;

      bl           == BL16;

      rl           == RL22;

      wr_preamble  == WR_PRE_2TCK;

      wr_postamble == WR_PSTBLE_0_5TCK;

    })

      `uvm_fatal("SEQ_MRW", "MRW randomization failed")
 
    finish_item(seq);
 
    `uvm_info("SEQ_MRW",

      $sformatf("BL=%s RL=%s WR_PRE=%s WR_POST=%s",

        seq.bl.name(), seq.rl.name(),

        seq.wr_preamble.name(), seq.wr_postamble.name()),

      UVM_LOW)
 
    // Enable CRC through MR50.

    seq.crc_en = 1'b1;
    

    start_item(seq);

    if (!seq.randomize() with {

      cmd          == MRW;

      mra          == 8'd50;

      mr_opcode[0] == 1'b1;

    })

      `uvm_fatal("SEQ_MR50", "MR50 CRC randomization failed")
 
    finish_item(seq);
 
    `uvm_info("SEQ_MR50",

      $sformatf("MR50 CRC_EN=%0b MR_OPCODE=%0h",

        seq.mr_opcode[0], seq.mr_opcode),

      UVM_LOW)
 
    // Randomize one bank, row and starting column.

    if (!this.randomize())

      `uvm_fatal("SEQ_RAND", "Address randomization failed")
 
    `uvm_info("SEQ_ADDR",

      $sformatf("BG=%0d BA=%0d ROW=%0d START_COL=%0d NUM=%0d",

        target_bg, target_ba, target_row, target_col, num),

      UVM_LOW)
 
    // ACTIVATE the selected bank and row.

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

        target_bg, target_ba, target_row),

      UVM_LOW)
 
    // Issue multiple WRITE commands to the same open row.

    for (int unsigned i = 0; i < num; i++) begin
 
      col_idx = target_col + (i * 16);
 
      start_item(seq);

      if (!seq.randomize() with {

        cmd == WRITE;

        bl  == BL16;

        bg  == target_bg;

        ba  == target_ba;

        col == col_idx;

        ap_n == 1'b1;
 
        foreach (dml_burst[j])

          dml_burst[j] == 1'b1;
 
        foreach (dmu_burst[j])

          dmu_burst[j] == 1'b1;

      })

        `uvm_fatal("SEQ_WR", "WRITE randomization failed")
 
      finish_item(seq);
 
      `uvm_info("SEQ_WR",

        $sformatf("WRITE[%0d] BG=%0d BA=%0d ROW=%0d COL=%0d",

          i, target_bg, target_ba, target_row, col_idx),

        UVM_LOW)
 
    end
 
    // Read back the same columns.

    for (int unsigned i = 0; i < num; i++) begin
 
      col_idx = target_col + (i * 16);
 
      start_item(seq);

      if (!seq.randomize() with {

        cmd == READ;

        bl  == BL16;

        rl  == RL22;

        bg  == target_bg;

        ba  == target_ba;

        col == col_idx;

        ap_n == 1'b1;

      })

        `uvm_fatal("SEQ_RD", "READ randomization failed")
 
      finish_item(seq);
 
      `uvm_info("SEQ_RD",

        $sformatf("READ[%0d] BG=%0d BA=%0d ROW=%0d COL=%0d",

          i, target_bg, target_ba, target_row, col_idx),

        UVM_LOW)
 
    end
 
    // Precharge after all WRITE and READ commands.

    start_item(seq);

    if (!seq.randomize() with {

      cmd == PRECHARGE;

      bg  == target_bg;

      ba  == target_ba;

    })

      `uvm_fatal("SEQ_PRE", "PRECHARGE randomization failed")
 
    finish_item(seq);
 
    `uvm_info("SEQ_DONE",

      $sformatf("CRC MULTIPLE WRITE/READ COMPLETED BG=%0d BA=%0d ROW=%0d",

        target_bg, target_ba, target_row),

      UVM_LOW)
 
  endtask
 
endclass

 
