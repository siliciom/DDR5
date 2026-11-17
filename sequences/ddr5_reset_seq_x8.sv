
class ddr5_reset_seq_x8 extends uvm_sequence #(ddr5_seq_item);

  `uvm_object_utils(ddr5_reset_seq_x8)

  ddr5_seq_item seq;

  rand bit [`BG_WIDTH-1:0]  bg[3];
  rand bit [`BA_WIDTH-1:0]  ba[3];
  rand bit [`ROW_WIDTH-1:0] row[3];
  rand bit [`COL_WIDTH-1:0] col[3];

  // Address saved for post-reset reads
  bit [`BG_WIDTH-1:0]  saved_bg;
  bit [`BA_WIDTH-1:0]  saved_ba;
  bit [`ROW_WIDTH-1:0] saved_row;
  bit [`COL_WIDTH-1:0] saved_col;

  constraint unique_bg_c {
    unique {bg};
  }

  function new(string name = "ddr5_reset_seq_x8");
    super.new(name);
  endfunction


  task body();

    bit [`BG_WIDTH-1:0]  bg_tmp;
    bit [`BA_WIDTH-1:0]  ba_tmp;
    bit [`ROW_WIDTH-1:0] row_tmp;
    bit [`COL_WIDTH-1:0] col_tmp;


        // 0. RANDOMIZE ADDRESSES
        `uvm_info("RESET_SEQ", "Starting DDR5 stable-power reset sequence", UVM_LOW)

    if (!randomize()) begin
      `uvm_fatal("RESET_SEQ", "Failed to randomize target addresses")
    end


        // 1. PRE-RESET MR8 CONFIGURATION
       seq = ddr5_seq_item::type_id::create("pre_reset_mrw");

    start_item(seq);

    if (!seq.randomize() with {
      cmd          == MRW;
      mra          == 8'd8;
      bl           == BL16;
      rl           == RL22;
      wr_preamble  == WR_PRE_3TCK;
      wr_postamble == WR_PSTBLE_0_5TCK;
    }) begin

      `uvm_fatal("RESET_SEQ", "Pre-reset MR8 randomization failed")

    end

    finish_item(seq);

    `uvm_info("SEQ_MRW", $sformatf("PRE-RESET MR8: MRA=%0d BL=%s RL=%s WR_PRE=%s WR_POST=%s", seq.mra, seq.bl.name(), seq.rl.name(), seq.wr_preamble.name(), seq.wr_postamble.name()), UVM_LOW)


        // 2. PRE-RESET ACTIVATE
    
    for (int i = 0; i < 3; i++) begin

      bg_tmp  = bg[i];
      ba_tmp  = ba[i];
      row_tmp = row[i];

      `uvm_do_with(seq, {
        cmd == ACTIVATE;
        bg  == bg_tmp;
        ba  == ba_tmp;
        row == row_tmp;
      })

      `uvm_info("SEQ_ACT",$sformatf("PRE-RESET ACTIVATE[%0d]: BG=%0d BA=%0d ROW=%0h", i, bg_tmp, ba_tmp, row_tmp),UVM_LOW)

    end


    
    // 3. PRE-RESET WRITE
       for (int i = 0; i < 3; i++) begin

      bg_tmp  = bg[i];
      ba_tmp  = ba[i];
      row_tmp = row[i];
      col_tmp = col[i];

      `uvm_do_with(seq, {
        cmd  == WRITE;
        bg   == bg_tmp;
        ba   == ba_tmp;
        col  == col_tmp;
        bl   == BL16;
		dm   == 1'b1;
        ap_n == 1'b1;
		
		
    foreach(dm_burst[i])
        dm_burst[i] == 1;
      })

      // Save the third write's exact address
      if (i == 2) begin
        saved_bg  = bg_tmp;
        saved_ba  = ba_tmp;
        saved_row = row_tmp;
        saved_col = col_tmp;

        `uvm_info("SAVED_ADDR", $sformatf("Saved address: BG=%0d BA=%0d ROW=%0h COL=%0h",saved_bg, saved_ba, saved_row, saved_col), UVM_LOW)

      end

      `uvm_info("SEQ_WR",$sformatf("PRE-RESET WRITE[%0d]: BG=%0d BA=%0d ROW=%0h COL=%0h", i, bg_tmp, ba_tmp, row_tmp, col_tmp), UVM_LOW)

    end


       // RESET
   
    `uvm_info("RESET_SEQ", "reset request", UVM_LOW)

    `uvm_do_with(seq, { reset_n == 1'b0; })


    
    // 5. POST-RESET MR8 CONFIGURATION
    
  /*  seq = ddr5_seq_item::type_id::create("post_reset_mrw");

    start_item(seq);

    if (!seq.randomize() with {
      cmd          == MRW;
      mra          == 8'd8;
      wr_preamble  == WR_PRE_4TCK;
      wr_postamble == WR_PSTBLE_0_5TCK;
    }) begin
      `uvm_fatal("RESET_SEQ","Post-reset MR8 randomization failed")
    end

    `uvm_info("POST_RESET_MRW", $sformatf("Post-reset MR8: WR_PRE=%s WR_POST=%s",seq.wr_preamble.name(), seq.wr_postamble.name()), UVM_LOW)

    finish_item(seq); */

     
    
    //  ACTIVATE THE SAME BANK AGAIN

        `uvm_info("POST_RESET_ACT", $sformatf("ACTIVATE : BG=%0d BA=%0d ROW=%0h",saved_bg, saved_ba, saved_row), UVM_LOW)

    `uvm_do_with(seq, {
      cmd     == ACTIVATE;
      bg      == saved_bg;
      ba      == saved_ba;
      row     == saved_row;
    }) 


    `uvm_info("POST_RESET_WRITE", $sformatf("WRITE : BG=%0d BA=%0d ROW=%0h COL=%0h",saved_bg, saved_ba, saved_row, saved_col),UVM_LOW)

    `uvm_do_with(seq, {
      cmd     == WRITE;
      bg      == saved_bg;
      ba      == saved_ba;
      row     == saved_row;
      col     == saved_col;
      bl      == BL16;
      ap_n    == 1'b1;
    }) 


        //  READ THE SAME ADDRESS AFTER ACTIVATE

        `uvm_info("POST_RESET_READ", $sformatf("READ_AP : BG=%0d BA=%0d ROW=%0h COL=%0h",saved_bg, saved_ba, saved_row, saved_col),UVM_LOW)

    `uvm_do_with(seq, {
      cmd     == READ_AP;
      bg      == saved_bg;
      ba      == saved_ba;
      row     == saved_row;
      col     == saved_col;
      bl      == BL16;
      ap_n    == 1'b0;
    }) 


        `uvm_info("RESET_SEQ", "DDR5 STABLE-POWER RESET TESTCASE COMPLETED", UVM_LOW)

  endtask

endclass

