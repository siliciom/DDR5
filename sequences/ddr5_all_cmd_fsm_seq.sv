class ddr5_all_cmd_fsm_seq extends uvm_sequence #(ddr5_seq_item);

  `uvm_object_utils(ddr5_all_cmd_fsm_seq)

  ddr5_seq_item seq;
  randc bit [`BG_WIDTH-1:0]  target_bg;
 
  rand bit [`BA_WIDTH-1:0]  target_ba;
 
  rand bit [`ROW_WIDTH-1:0] target_row;
 
  rand bit [`COL_WIDTH-1:0] target_col;
  bit [`COL_WIDTH-1:0] col_addr[$];
 
  bit [`COL_WIDTH-1:0] pop_addr;
  function new(string name = "ddr5_all_cmd_fsm_seq");
 
    super.new(name);
 
  endfunction
  task body();
    seq = ddr5_seq_item::type_id::create("seq");
    `uvm_info("SEQ", "Generating transaction", UVM_LOW)
// nop
 
    start_item(seq);
    if (!seq.randomize() with {cmd == NOP;})
      `uvm_error("SEQ_NOP", "Randomization failed")
    finish_item(seq);
// mrw
 
    start_item(seq);
    if (!seq.randomize() with {cmd == MRW; bl == BL16; rl == RL22; wr_preamble == WR_PRE_4TCK; wr_postamble == WR_PSTBLE_1_5TCK;})
      `uvm_error("SEQ_MRW", "Randomization failed")
    finish_item(seq);
    `uvm_info("SEQ_MRW", $sformatf("MRW -> BL=%s RL=%s WR_PRE=%s WR_POST=%s", seq.bl.name(), seq.rl.name(), seq.wr_preamble.name(), seq.wr_postamble.name()), UVM_LOW)
 
//randomization
 
/*	$display("**********************1...ACT>>WR>>RD>>PRE****************");
	if (!this.randomize() with {target_col[2:0] == 3'b000;})
      `uvm_error("SEQ_RAND", "Address randomization failed")
    `uvm_info("SEQ_RAND", $sformatf("RANDOM_ADDR -> BG=%0d BA=%0d ROW=%0d COL=%0d", target_bg, target_ba, target_row, target_col), UVM_LOW)
 
//activate
 
    start_item(seq);
    if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_error("SEQ_ACTIVATE", "Randomization failed")
    finish_item(seq);
    `uvm_info("SEQ_ACTIVATE", $sformatf("ACTIVATE -> BG=%0d BA=%0d ROW=%0d", seq.bg, seq.ba, seq.row), UVM_LOW)
 
//write
 
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE; bl == BL16; bg == target_bg; ba == target_ba; col == target_col;ap_n==1'b1;})
      `uvm_error("SEQ_WRITE", "Randomization failed")
    col_addr.push_back(seq.col);
    finish_item(seq);
    `uvm_info("SEQ_WRITE", $sformatf("WRITE -> BG=%0d BA=%0d ROW=%0d COL=%0d BL=%s", seq.bg, seq.ba, target_row, seq.col, seq.bl.name()), UVM_LOW)
 
//read
 
    if (col_addr.size() > 0) begin
     start_item(seq);
pop_addr = col_addr.pop_front();
if (!seq.randomize() with {cmd == READ; bl == BL16; rl == RL22; bg == target_bg; ba == target_ba; col == pop_addr;ap_n==1'b1;})
  `uvm_error("SEQ_READ", "Randomization failed")
finish_item(seq);
`uvm_info("SEQ_READ", $sformatf("READ -> BG=%0d BA=%0d COL=%0d BL=%s RL=%s", seq.bg, seq.ba, seq.col, seq.bl.name(), seq.rl.name()), UVM_LOW)
 
    end
    else begin
      `uvm_error("SEQ_READ", "Address queue is empty")
    end
//Precharge
	start_item(seq);
    if (!seq.randomize with {cmd == PRECHARGE; bg ==target_bg; ba==target_ba; row==target_row;})
      `uvm_error("SEQ_PRE","random failed")
    finish_item(seq);*/
 
   	$display("**********************2...ACT>>WR>>RD_AP****************");
    if (!this.randomize() with {target_col[2:0] == 3'b000;})
      `uvm_error("SEQ_RAND", "Address randomization failed")
    `uvm_info("SEQ_RAND", $sformatf("RANDOM_ADDR -> BG=%0d BA=%0d ROW=%0d COL=%0d", target_bg, target_ba, target_row, target_col), UVM_LOW)
 
//activate
 
    start_item(seq);
    if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_error("SEQ_ACTIVATE", "Randomization failed")
    finish_item(seq);
    `uvm_info("SEQ_ACTIVATE", $sformatf("ACTIVATE -> BG=%0d BA=%0d ROW=%0d", seq.bg, seq.ba, seq.row), UVM_LOW)
 
//write
 
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE; bl == BL16; bg == target_bg; ba == target_ba; col == target_col;ap_n==1'b1;
    foreach(dm_burst[i])
        dm_burst[i] == 1;})
      `uvm_error("SEQ_WRITE", "Randomization failed")
    col_addr.push_back(seq.col);
    finish_item(seq);
    `uvm_info("SEQ_WRITE", $sformatf("WRITE -> BG=%0d BA=%0d ROW=%0d COL=%0d BL=%s", seq.bg, seq.ba, target_row, seq.col, seq.bl.name()), UVM_LOW)
 
//read
 
    if (col_addr.size() > 0) begin
     start_item(seq);
pop_addr = col_addr.pop_front();
if (!seq.randomize() with {cmd == READ; bl == BL16; rl == RL22; bg == target_bg; ba == target_ba; col == pop_addr;ap_n==1'b1;})
  `uvm_error("SEQ_READ_AP", "Randomization failed")
finish_item(seq);
`uvm_info("SEQ_READ_AP", $sformatf("READ_AP -> BG=%0d BA=%0d COL=%0d BL=%s RL=%s", seq.bg, seq.ba, seq.col, seq.bl.name(), seq.rl.name()), UVM_LOW)
 
    end
    else begin
      `uvm_error("SEQ_READ_AP", "Address queue is empty")
    end 

    //write
 
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE; bl == BL16; bg == target_bg; ba == target_ba; col == target_col;ap_n==1'b1;
    foreach(dm_burst[i])
        dm_burst[i] == 1;})
      `uvm_error("SEQ_WRITE", "Randomization failed")
    col_addr.push_back(seq.col);
    finish_item(seq);
    `uvm_info("SEQ_WRITE", $sformatf("WRITE -> BG=%0d BA=%0d ROW=%0d COL=%0d BL=%s", seq.bg, seq.ba, target_row, seq.col, seq.bl.name()), UVM_LOW)

//Precharge
	start_item(seq);
    if (!seq.randomize with {cmd == PRECHARGE; bg ==target_bg; ba==target_ba; row==target_row;})
      `uvm_error("SEQ_PRE","random failed")
    finish_item(seq);


     
    /* $display("**********************3...ACT>>WRITE>>PRE****************");
 
       if (!this.randomize() with {target_col[2:0] == 3'b000;})
      `uvm_error("SEQ_RAND", "Address randomization failed")
    `uvm_info("SEQ_RAND", $sformatf("RANDOM_ADDR -> BG=%0d BA=%0d ROW=%0d COL=%0d", target_bg, target_ba, target_row, target_col), UVM_LOW)
 
//activate
 
    start_item(seq);
    if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_error("SEQ_ACTIVATE", "Randomization failed")
    finish_item(seq);
    `uvm_info("SEQ_ACTIVATE", $sformatf("ACTIVATE -> BG=%0d BA=%0d ROW=%0d", seq.bg, seq.ba, seq.row), UVM_LOW)
 
//write
 
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE; bl == BL16; bg == target_bg; ba == target_ba; col == target_col;ap_n==1'b1;})
      `uvm_error("SEQ_WRITE", "Randomization failed")
    col_addr.push_back(seq.col);
    finish_item(seq);
    `uvm_info("SEQ_WRITE", $sformatf("WRITE -> BG=%0d BA=%0d ROW=%0d COL=%0d BL=%s", seq.bg, seq.ba, target_row, seq.col, seq.bl.name()), UVM_LOW)
 
//Precharge
	start_item(seq);
    if (!seq.randomize with {cmd == PRECHARGE; bg ==target_bg; ba==target_ba; row==target_row;})
      `uvm_error("SEQ_PRE","random failed")
    finish_item(seq);
 
   $display("**********************4...ACT>>WR>AP****************");
 
if (!this.randomize() with {target_col[2:0] == 3'b000;})
      `uvm_error("SEQ_RAND", "Address randomization failed")
    `uvm_info("SEQ_RAND", $sformatf("RANDOM_ADDR -> BG=%0d BA=%0d ROW=%0d COL=%0d", target_bg, target_ba, target_row, target_col), UVM_LOW)
 
//activate
 
    start_item(seq);
    if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
      `uvm_error("SEQ_ACTIVATE", "Randomization failed")
    finish_item(seq);
    `uvm_info("SEQ_ACTIVATE", $sformatf("ACTIVATE -> BG=%0d BA=%0d ROW=%0d", seq.bg, seq.ba, seq.row), UVM_LOW)
 
//write_AP
 
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE_AP; bl == BL16; bg == target_bg; ba == target_ba; col == target_col;ap_n==1'b0;})
      `uvm_error("SEQ_WRITE", "Randomization failed")
    col_addr.push_back(seq.col);
    finish_item(seq);
    `uvm_info("SEQ_WRITE", $sformatf("WRITE -> BG=%0d BA=%0d ROW=%0d COL=%0d BL=%s", seq.bg, seq.ba, target_row, seq.col, seq.bl.name()), UVM_LOW)

  $display("**********************5...ACT>>READ>>WRITE>>PRE****************");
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
if (!seq.randomize() with {cmd == READ; bl == BL16; rl == RL22; bg == target_bg; ba == target_ba; col == target_col;ap_n==1'b1;})
  `uvm_error("SEQ_READ", "Randomization failed")
finish_item(seq);
`uvm_info("SEQ_READ", $sformatf("READ -> BG=%0d BA=%0d COL=%0d BL=%s RL=%s", seq.bg, seq.ba, seq.col, seq.bl.name(), seq.rl.name()), UVM_LOW)
//write
 
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE; bl == BL16; bg == target_bg; ba == target_ba; col == target_col;ap_n==1'b1;})
      `uvm_error("SEQ_WRITE", "Randomization failed")
    col_addr.push_back(seq.col);
    finish_item(seq);
    `uvm_info("SEQ_WRITE", $sformatf("WRITE -> BG=%0d BA=%0d ROW=%0d COL=%0d BL=%s", seq.bg, seq.ba, target_row, seq.col, seq.bl.name()), UVM_LOW)
    //Precharge
    	start_item(seq);
    if (!seq.randomize with {cmd == PRECHARGE; bg ==target_bg; ba==target_ba; row==target_row;})
      `uvm_error("SEQ_PRE","random failed")
    finish_item(seq);
 
    $display("**********************6...ACT>>READ>>WRITE_AP****************");
 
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
if (!seq.randomize() with {cmd == READ; bl == BL16; rl == RL22; bg == target_bg; ba == target_ba; col == target_col;ap_n==1'b1;})
  `uvm_error("SEQ_READ", "Randomization failed")
finish_item(seq);
`uvm_info("SEQ_READ", $sformatf("READ -> BG=%0d BA=%0d COL=%0d BL=%s RL=%s", seq.bg, seq.ba, seq.col, seq.bl.name(), seq.rl.name()), UVM_LOW)
//write_ap
 
    start_item(seq);
    if (!seq.randomize() with {cmd == WRITE_AP; bl == BL16; bg == target_bg; ba == target_ba; col == target_col;ap_n==1'b0;})
      `uvm_error("SEQ_WRITE", "Randomization failed")
    col_addr.push_back(seq.col);
    finish_item(seq);
    `uvm_info("SEQ_WRITE", $sformatf("WRITE -> BG=%0d BA=%0d ROW=%0d COL=%0d BL=%s", seq.bg, seq.ba, target_row, seq.col, seq.bl.name()), UVM_LOW)
 
    $display("**********************7...ACT>>READ>>PRE****************");
 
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
if (!seq.randomize() with {cmd == READ; bl == BL16; rl == RL22; bg == target_bg; ba == target_ba; col == target_col;ap_n==1'b1;})
  `uvm_error("SEQ_READ", "Randomization failed")
finish_item(seq);
`uvm_info("SEQ_READ", $sformatf("READ -> BG=%0d BA=%0d COL=%0d BL=%s RL=%s", seq.bg, seq.ba, seq.col, seq.bl.name(), seq.rl.name()), UVM_LOW)
 
//Precharge
    	start_item(seq);
    if (!seq.randomize with {cmd == PRECHARGE; bg ==target_bg; ba==target_ba; row==target_row;})
      `uvm_error("SEQ_PRE","random failed")
    finish_item(seq);
 
$display("**********************8...ACT>>PRE****************");
 
    if (!this.randomize() with {target_col[2:0] == 3'b000;})
      `uvm_error("SEQ_RAND", "Address randomization failed")
    `uvm_info("SEQ_RAND", $sformatf("RANDOM_ADDR -> BG=%0d BA=%0d ROW=%0d COL=%0d", target_bg, target_ba, target_row, target_col), UVM_LOW)
 
    // ACTIVATE
start_item(seq);
if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
  `uvm_error("SEQ_ACTIVATE", "Randomization failed")
finish_item(seq);
`uvm_info("SEQ_ACTIVATE", $sformatf("ACTIVATE -> BG=%0d BA=%0d ROW=%0d", seq.bg, seq.ba, seq.row), UVM_LOW)
 
//Precharge
    	start_item(seq);
    if (!seq.randomize with {cmd == PRECHARGE; bg ==target_bg; ba==target_ba; row==target_row;})
      `uvm_error("SEQ_PRE","random failed")
    finish_item(seq);*/
 
    endtask
endclass
 
 
 
