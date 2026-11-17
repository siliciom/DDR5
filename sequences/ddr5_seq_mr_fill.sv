class ddr5_seq_mr_fill extends uvm_sequence #(ddr5_seq_item);
 
  `uvm_object_utils(ddr5_seq_mr_fill)
 
  ddr5_seq_item seq;
 
  rand bit [`BG_WIDTH-1:0] target_bg;

  rand bit [`BA_WIDTH-1:0] target_ba;
 
  int unsigned row_idx;

  int unsigned col_idx;
 
  localparam int unsigned ROW_LIMIT  = 500;

  localparam int unsigned COL_STRIDE = 16;
 
  function new(string name = "ddr5_seq_mr_fill");

    super.new(name);

  endfunction
 
  task body();
 
    seq = ddr5_seq_item::type_id::create("seq");
 
    `uvm_info("MEM_FILL",

              "Starting DDR5 memory filling for 500 rows",

              UVM_LOW)
 
    // ------------------------------------------------

    // Mode Register Write

    // ------------------------------------------------
 
    start_item(seq);
 
    if (!seq.randomize() with {

      cmd == MRW;

      bl == BL16;

      rl == RL22;

      wr_preamble == WR_PRE_4TCK;

      wr_postamble == WR_PSTBLE_1_5TCK;

    })

      `uvm_fatal("SEQ_MRW", "MRW randomization failed")
 
    finish_item(seq);
 
    // ------------------------------------------------

    // Select one bank group and bank

    // ------------------------------------------------
 
    if (!this.randomize())

      `uvm_fatal("SEQ_RAND", "BG/BA randomization failed")
 
    `uvm_info("MEM_FILL",

              $sformatf("Selected BG=%0d BA=%0d",

                        target_bg, target_ba),

              UVM_LOW)
 
    // ------------------------------------------------

    // Fill and read back 500 rows

    // ------------------------------------------------
 
    for (row_idx = 0;

         row_idx < ROW_LIMIT;

         row_idx++) begin
 
      // ACTIVATE
 
      start_item(seq);
 
      if (!seq.randomize() with {

        cmd == ACTIVATE;

        bg  == target_bg;

        ba  == target_ba;

        row == row_idx;

      })

        `uvm_fatal("SEQ_ACT", "ACTIVATE randomization failed")
 
      finish_item(seq);
 
      `uvm_info("MEM_FILL",

                $sformatf("ACTIVATE BG=%0d BA=%0d ROW=%0d",

                          target_bg, target_ba, row_idx),

                UVM_LOW)
 
      // WRITE all columns
 
      for (col_idx = 0;

           col_idx < (1 << `COL_WIDTH);

           col_idx += COL_STRIDE) begin
 
        start_item(seq);
 
        if (!seq.randomize() with {

          cmd == WRITE;

          bl  == BL16;

          bg  == target_bg;

          ba  == target_ba;

          col == col_idx;

        })

          `uvm_fatal("SEQ_WRITE", "WRITE randomization failed")
 
        finish_item(seq);
 
      end
 
      `uvm_info("MEM_FILL",

                $sformatf("WRITE completed for ROW=%0d", row_idx),

                UVM_LOW)
 
      // READ all columns
 
      for (col_idx = 0;

           col_idx < (1 << `COL_WIDTH);

           col_idx += COL_STRIDE) begin
 
        start_item(seq);
 
        if (!seq.randomize() with {

          cmd == READ;

          bl  == BL16;

          bg  == target_bg;

          ba  == target_ba;

          col == col_idx;

        })

          `uvm_fatal("SEQ_READ", "READ randomization failed")
 
        finish_item(seq);
 
      end
 
      `uvm_info("MEM_FILL",

                $sformatf("READ completed for ROW=%0d", row_idx),

                UVM_LOW)
 
      // PRECHARGE before next row
 
      start_item(seq);
 
      if (!seq.randomize() with {

        cmd == PRECHARGE;

        bg  == target_bg;

        ba  == target_ba;

      })

        `uvm_fatal("SEQ_PRE", "PRECHARGE randomization failed")
 
      finish_item(seq);
 
      `uvm_info("MEM_FILL",

                $sformatf("PRECHARGE completed for ROW=%0d", row_idx),

                UVM_HIGH)
 
    end
 
    `uvm_info("MEM_FILL",

              $sformatf("Memory filling and readback completed for BG=%0d BA=%0d ROWS=%0d",

                        target_bg, target_ba, ROW_LIMIT),

              UVM_LOW)
 
  endtask
 
endclass
 
 
