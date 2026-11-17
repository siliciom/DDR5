

class ddr5_mul_wr_bl16_1600_x16_seq extends uvm_sequence #(ddr5_seq_item);
 
  `uvm_object_utils(ddr5_mul_wr_bl16_1600_x16_seq)
 
  ddr5_seq_item seq;
 
  rand bit [`BG_WIDTH-1:0]  target_bg;

  rand bit [`BA_WIDTH-1:0]  target_ba;

  rand bit [`ROW_WIDTH-1:0] target_row;

  rand bit [`COL_WIDTH-1:0] target_col;
 
  rand int num;
 
  constraint counts {

//   num inside {[2:3]};

    num == 4;

  }
 
  function new(string name = "ddr5_mul_wr_bl16_1600_x16_seq");

    super.new(name);

  endfunction
 
  task body();
 
    seq = ddr5_seq_item::type_id::create("seq");
 
    //=========================================================

    // MRW

    //=========================================================
 
    start_item(seq);
 
    if (!seq.randomize() with {

      cmd == MRW;

      bl == BL16;

      rl == RL22;

      wr_preamble == WR_PRE_2TCK;

      wr_postamble == WR_PSTBLE_0_5TCK;

    })

      `uvm_fatal("SEQ_MRW", "MRW randomization failed")
 
    finish_item(seq);
 
    // Randomize number of repetitions

    if (!this.randomize() with {

      target_col[2:0] == 3'b000;

    })

      `uvm_fatal("SEQ_RAND", "Sequence randomization failed")
 
    `uvm_info("SEQ",

      $sformatf("Number of ACT-WR-RD-PRE repetitions = %0d", num),

      UVM_LOW)
 
    //=========================================================

    // ACT -> WRITE -> READ -> PRECHARGE

    //=========================================================
 
    repeat (num) begin
 
      // New random address for each repetition

      if (!this.randomize(target_bg, target_ba,

                           target_row, target_col) with {

        target_col[2:0] == 3'b000;

      })

        `uvm_fatal("SEQ_ADDR", "Address randomization failed")
 
      // ACTIVATE

      start_item(seq);
 
      if (!seq.randomize() with {

        cmd == ACTIVATE;

        bg  == target_bg;

        ba  == target_ba;

        row == target_row;

      })

        `uvm_fatal("SEQ_ACT", "ACTIVATE randomization failed")
 
      finish_item(seq);
 
      // WRITE

      start_item(seq);
 
      if (!seq.randomize() with {

        cmd == WRITE;

        bl  == BL16;

        bg  == target_bg;

        ba  == target_ba;

        col == target_col;

        ap_n == 1'b1;
 
        foreach (dml_burst[i])

          dml_burst[i] == 1'b1;
 
  	foreach(dmu_burst[i])

		dmu_burst[i] == 1'b1;

      })

        `uvm_fatal("SEQ_WR", "WRITE randomization failed")
 
      finish_item(seq);
 
      // READ

      start_item(seq);
 
      if (!seq.randomize() with {

        cmd == READ;

        bl  == BL16;

        rl  == RL22;

        bg  == target_bg;

        ba  == target_ba;

        col == target_col;

        ap_n == 1'b1;

      })

        `uvm_fatal("SEQ_RD", "READ randomization failed")
 
      finish_item(seq);
 
      // PRECHARGE

      start_item(seq);
 
      if (!seq.randomize() with {

        cmd == PRECHARGE;

        bg  == target_bg;

        ba  == target_ba;

      })

        `uvm_fatal("SEQ_PRE", "PRECHARGE randomization failed")
 
      finish_item(seq);
 
      `uvm_info("SEQ",

        $sformatf(

          "ACT-WR-RD-PRE completed BG=%0d BA=%0d ROW=%0d COL=%0d",

          target_bg, target_ba, target_row, target_col

        ),

        UVM_LOW)
 
    end
 
  endtask
 
endclass

 
