//------------------------------------------------------------------------------
// Component    : ddr5_time_par_seq
// Test Owner   : Rani
//
// Description  :
//   DDR5 timing-parameter sequence. Only commands decoded by the monitor are
//   used: MRW, ACT, PRE, WRITE (BL16), READ (BL16).
//   Violations are injected by the driver (error timing file), not here.
//------------------------------------------------------------------------------

class ddr5_time_par_seq extends uvm_sequence #(ddr5_seq_item);

  `uvm_object_utils(ddr5_time_par_seq)

  ddr5_seq_item seq;

  randc bit [`BG_WIDTH-1:0]  target_bg;
  rand  bit [`BA_WIDTH-1:0]  target_ba;
  rand  bit [`ROW_WIDTH-1:0] target_row;
  rand  bit [`COL_WIDTH-1:0] target_col;

  constraint c_col { target_col[2:0] == 3'b000; target_col < (1 << `COL_WIDTH) - 16; }

  function new(string name = "ddr5_time_par_seq");
    super.new(name);
  endfunction

  // First item: the driver programs MR0/5/6/8/50 from this item's fields.
  task automatic issue_init_mrw();
    start_item(seq);
    if (!seq.randomize() with {
      cmd == MRW;
      bl == BL16;
      rl == RL40;                       // matches monitor TCL=40
      wr_preamble == WR_PRE_2TCK;
      wr_postamble == WR_PSTBLE_1_5TCK;
      crc_en == 1'b0;
      // add: rd_preamble == <your 1tCK read preamble enum>;
    })
      `uvm_fatal("SEQ_MRW", "Init MRW randomization failed")
    finish_item(seq);
  endtask

  task automatic issue_mrw(input bit [7:0] mra_i, input bit [7:0] opcode_i);
    start_item(seq);
    if (!seq.randomize() with {
      cmd == MRW; mra == mra_i; mr_opcode == opcode_i;
      bl == BL16; rl == RL40; crc_en == 1'b0;
    })
      `uvm_error("SEQ_MRW", "MRW randomization failed")
    finish_item(seq);
  endtask

  task automatic issue_act(input bit [`BG_WIDTH-1:0] bg_i, input bit [`BA_WIDTH-1:0] ba_i, input bit [`ROW_WIDTH-1:0] row_i);
    start_item(seq);
    if (!seq.randomize() with {cmd == ACTIVATE; bg == bg_i; ba == ba_i; row == row_i;})
      `uvm_error("SEQ_ACT", "ACTIVATE randomization failed")
    finish_item(seq);
  endtask

  task automatic issue_pre(input bit [`BG_WIDTH-1:0] bg_i, input bit [`BA_WIDTH-1:0] ba_i);
    start_item(seq);
    if (!seq.randomize() with {cmd == PRECHARGE; bg == bg_i; ba == ba_i;})
      `uvm_error("SEQ_PRE", "PRECHARGE randomization failed")
    finish_item(seq);
  endtask

  task automatic issue_write(input bit [`BG_WIDTH-1:0] bg_i, input bit [`BA_WIDTH-1:0] ba_i, input bit [`COL_WIDTH-1:0] col_i);
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE; bl == BL16; bg == bg_i; ba == ba_i; col == col_i; ap_n == 1'b1;})
      `uvm_error("SEQ_WR", "WRITE randomization failed")
    finish_item(seq);
  endtask

  task automatic issue_read(input bit [`BG_WIDTH-1:0] bg_i, input bit [`BA_WIDTH-1:0] ba_i, input bit [`COL_WIDTH-1:0] col_i);
    start_item(seq);
    if (!seq.randomize() with {cmd == READ; bl == BL16; rl == RL40; bg == bg_i; ba == ba_i; col == col_i; ap_n == 1'b1;})
      `uvm_error("SEQ_RD", "READ randomization failed")
    finish_item(seq);
  endtask

  task body();

    bit [`BG_WIDTH-1:0]  other_bg;
    bit [`BA_WIDTH-1:0]  other_ba;
    bit [`ROW_WIDTH-1:0] other_row;

    seq = ddr5_seq_item::type_id::create("seq");

    if (!this.randomize())
      `uvm_fatal("SEQ_RAND", "Address randomization failed")

    other_bg  = (target_bg == '1) ? '0 : target_bg + 1'b1;
    other_ba  = (target_ba == '1) ? '0 : target_ba + 1'b1;
    other_row = target_row ^ 1'b1;

    `uvm_info("SEQ_RAND", $sformatf("BG=%0d BA=%0d ROW=%0d COL=%0d", target_bg, target_ba, target_row, target_col), UVM_LOW)

    // 0. Mode registers (fixed values, not random)
    issue_init_mrw();

    // 1. tRCD : ACT -> WRITE
    $display("******** TRCD : ACT -> WRITE ********");
    issue_act(target_bg, target_ba, target_row);
    issue_write(target_bg, target_ba, target_col);
    issue_pre(target_bg, target_ba);

    // 2. tRCD : ACT -> READ
    $display("******** TRCD : ACT -> READ ********");
    issue_act(target_bg, target_ba, target_row);
    issue_read(target_bg, target_ba, target_col);
    issue_pre(target_bg, target_ba);

    // 3. tRAS : ACT -> PRE
    $display("******** TRAS : ACT -> PRE ********");
    issue_act(target_bg, target_ba, target_row);
    issue_pre(target_bg, target_ba);

    // 4. tRP : PRE -> ACT
    $display("******** TRP : PRE -> ACT ********");
    issue_act(target_bg, target_ba, target_row);
    issue_pre(target_bg, target_ba);
    issue_act(target_bg, target_ba, target_row);
    issue_pre(target_bg, target_ba);

    // 5. tRC : ACT -> PRE -> ACT
    $display("******** TRC : ACT -> PRE -> ACT ********");
    issue_act(target_bg, target_ba, target_row);
    issue_pre(target_bg, target_ba);
    issue_act(target_bg, target_ba, other_row);
    issue_pre(target_bg, target_ba);

    // 6. tRRD_S : ACT -> ACT different BG
    $display("******** TRRD_S : ACT -> ACT DIFFERENT BG ********");
    issue_act(target_bg, target_ba, target_row);
    issue_act(other_bg, target_ba, target_row);
    issue_pre(target_bg, target_ba);
    issue_pre(other_bg, target_ba);

    // 7. tRRD_L : ACT -> ACT same BG
    $display("******** TRRD_L : ACT -> ACT SAME BG ********");
    issue_act(target_bg, target_ba, target_row);
    issue_act(target_bg, other_ba, target_row);
    issue_pre(target_bg, target_ba);
    issue_pre(target_bg, other_ba);

    // 8. tWTR_S : WRITE -> READ different BG
    $display("******** TWTR_S : WRITE -> READ DIFFERENT BG ********");
    issue_act(target_bg, target_ba, target_row);
    issue_act(other_bg, target_ba, target_row);
    issue_write(target_bg, target_ba, target_col);
    issue_read(other_bg, target_ba, target_col);
    issue_pre(target_bg, target_ba);
    issue_pre(other_bg, target_ba);

    // 9. tWTR_L : WRITE -> READ same BG
    $display("******** TWTR_L : WRITE -> READ SAME BG ********");
    issue_act(target_bg, target_ba, target_row);
    issue_act(target_bg, other_ba, target_row);
    issue_write(target_bg, target_ba, target_col);
    issue_read(target_bg, other_ba, target_col);
    issue_pre(target_bg, target_ba);
    issue_pre(target_bg, other_ba);

    // 10. tRTW : READ -> WRITE
    $display("******** TRTW : READ -> WRITE ********");
    issue_act(target_bg, target_ba, target_row);
    issue_read(target_bg, target_ba, target_col);
    issue_write(target_bg, target_ba, target_col);
    issue_pre(target_bg, target_ba);

    // 11. tCCD_L : READ -> READ same BG
    $display("******** TCCD_L : READ -> READ SAME BG ********");
    issue_act(target_bg, target_ba, target_row);
    issue_read(target_bg, target_ba, target_col);
    issue_read(target_bg, target_ba, target_col + 8);
    issue_pre(target_bg, target_ba);

    // 12. tCCD_S : READ -> READ different BG
    $display("******** TCCD_S : READ -> READ DIFFERENT BG ********");
    issue_act(target_bg, target_ba, target_row);
    issue_act(other_bg, target_ba, target_row);
    issue_read(target_bg, target_ba, target_col);
    issue_read(other_bg, target_ba, target_col);
    issue_pre(target_bg, target_ba);
    issue_pre(other_bg, target_ba);

    // 13. tCCD_L_WR : WRITE -> WRITE same BG
    $display("******** TCCD_L_WR : WRITE -> WRITE SAME BG ********");
    issue_act(target_bg, target_ba, target_row);
    issue_write(target_bg, target_ba, target_col);
    issue_write(target_bg, target_ba, target_col + 8);
    issue_pre(target_bg, target_ba);

    // 14. tRTP : READ -> PRE
    $display("******** TRTP : READ -> PRE ********");
    issue_act(target_bg, target_ba, target_row);
    issue_read(target_bg, target_ba, target_col);
    issue_pre(target_bg, target_ba);

    // 15. tWR : WRITE -> PRE
    $display("******** TWR : WRITE -> PRE ********");
    issue_act(target_bg, target_ba, target_row);
    issue_write(target_bg, target_ba, target_col);
    issue_pre(target_bg, target_ba);

    // 16. tFAW : five ACT commands
    $display("******** TFAW : FIVE ACTIVATE COMMANDS ********");
    issue_act(target_bg, 0, target_row);
    issue_act(target_bg, 1, target_row);
    issue_act(target_bg, 2, target_row);
    issue_act(target_bg, 3, target_row);
    issue_act(other_bg, target_ba, target_row);
    issue_pre(target_bg, 0);
    issue_pre(target_bg, 1);
    issue_pre(target_bg, 2);
    issue_pre(target_bg, 3);
    issue_pre(other_bg, target_ba);

    /*// 17. tPPD : PRE -> PRE
    $display("******** TPPD : PRE -> PRE ********");
    issue_act(target_bg, 0, target_row);
    issue_act(target_bg, 1, target_row);
    issue_pre(target_bg, 0);
    issue_pre(target_bg, 1);
*/

    // 17. tPPD : PRE -> PRE

$display("******** TPPD : PRE -> PRE ********");
 
// Activate two banks in the same bank group.

issue_act(target_bg, 0, target_row);

issue_act(target_bg, 1, target_row);
 
// Enable tPPD injection only for these two PRE commands.

uvm_config_db#(bit)::set(

    null,

    "uvm_test_top.envi.agt.drvh",

    "inject_tppd_violation",

    1'b1

);
 
// First PRE command.

issue_pre(target_bg, 0);
 
// Second PRE command: immediately after the first.

issue_pre(target_bg, 1);
 
// Disable injection for all subsequent timing tests.

uvm_config_db#(bit)::set(

    null,

    "uvm_test_top.envi.agt.drvh",

    "inject_tppd_violation",

    1'b0

);

    // 18. tCCD_S (write) : WRITE -> WRITE different BG
    $display("******** TCCD_S_WR : WRITE -> WRITE DIFFERENT BG ********");
    issue_act(target_bg, target_ba, target_row);
    issue_act(other_bg, target_ba, target_row);
    issue_write(target_bg, target_ba, target_col);
    issue_write(other_bg, target_ba, target_col);
    issue_pre(target_bg, target_ba);
    issue_pre(other_bg, target_ba);

    // 19. tMRD : MRW -> MRW (values that do not change BL/RL/preamble)
    $display("******** TMRD : MRW -> MRW ********");
    issue_mrw(8'd5,  8'h00);
    issue_mrw(8'd50, 8'h00);

    `uvm_info("TIMING_SEQ", "DDR5 timing parameter command sequence completed", UVM_LOW)

  endtask

endclass
