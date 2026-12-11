
//------------------------------------------------------------------------------
// Component    : ddr5_mul_wr_bl16_otf_bc8_seq
// Test Owner   : jyothi
//
// Description  : Configures BC8 OTF mode and performs multiple WRITE and READ
//                operations with CA5 and C3 mode toggling, followed by PRECHARGE.
//------------------------------------------------------------------------------

class ddr5_mul_wr_bl16_otf_bc8_seq extends uvm_sequence #(ddr5_seq_item);

    `uvm_object_utils(ddr5_mul_wr_bl16_otf_bc8_seq)

    ddr5_seq_item seq;

    rand bit [`BG_WIDTH-1:0]  target_bg;
    rand bit [`BA_WIDTH-1:0]  target_ba;
    rand bit [`ROW_WIDTH-1:0] target_row;
    rand bit [`COL_WIDTH-1:0] target_col;

    bit [`COL_WIDTH-1:0] col_addr[$];
    bit [`COL_WIDTH-1:0] pop_addr;
    bit [`COL_WIDTH-1:0] cur_col;

    bit ca5_mode = 1'b1;
    bit c3_mode  = 1'b1;

    function new(string name = "ddr5_mul_wr_bl16_otf_bc8_seq");
        super.new(name);
    endfunction

    task body();

        seq = ddr5_seq_item::type_id::create("seq");

        // 1. MRW - Configure BC8 OTF

        start_item(seq);
        if (!seq.randomize() with {cmd == MRW; bl == BC8_OTF; rl == RL22; wr_preamble == WR_PRE_2TCK; wr_postamble == WR_PSTBLE_1_5TCK;})
            `uvm_error("SEQ_MRW", "MRW RANDOMIZATION FAILED")
        finish_item(seq);

        // 2. Address Randomization

        if (!this.randomize() with {target_col[3:0] == 4'b0000; target_col <= 800;})
            `uvm_error("SEQ_RAND", "Address randomization failed")

        cur_col = target_col;

        // 3. ACTIVATE -> WRITE -> READ -> PRECHARGE

        repeat (4) begin

            ca5_mode = ~ca5_mode;

            if (ca5_mode == 1'b0)
                c3_mode = ~c3_mode;

            // ACTIVATE

            start_item(seq);
            if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
                `uvm_error("SEQ_ACTIVATE", "ACTIVATE RANDOMIZATION FAILED")
            finish_item(seq);

            // WRITE - BC8 OTF

            start_item(seq);
            if (!seq.randomize() with {cmd == WRITE; bl == BC8_OTF; bg == target_bg; ba == target_ba; col / 16 == cur_col / 16; col[3] == (ca5_mode ? 1'b0 : c3_mode); col[2:0] == 3'b000; ca5 == ca5_mode; ap_n == 1'b1;})
                `uvm_error("SEQ_WRITE", "WRITE RANDOMIZATION FAILED")

            col_addr.push_back(seq.col);

            finish_item(seq);

            `uvm_info("SEQ_WRITE", $sformatf("WRITE CA5=%0d COL=%0d C3=%0d", seq.ca5, seq.col, seq.col[3]), UVM_LOW)

            // READ - BC8 OTF

            start_item(seq);
            pop_addr = col_addr.pop_front();

            if (!seq.randomize() with {cmd == READ; bl == BC8_OTF; bg == target_bg; ba == target_ba; col == pop_addr; ca5 == ca5_mode; ap_n == 1'b1;})
                `uvm_error("SEQ_READ", "READ RANDOMIZATION FAILED")
            finish_item(seq);

            `uvm_info("SEQ_READ", $sformatf("READ CA5=%0d COL=%0d C3=%0d", seq.ca5, seq.col, seq.col[3]), UVM_LOW)

            // PRECHARGE

            start_item(seq);
            if (!seq.randomize() with {cmd == PRECHARGE; bg == target_bg; ba == target_ba; row == target_row;})
                `uvm_error("SEQ_PRE", "random failed")
            finish_item(seq);

            cur_col = cur_col + 16;

        end

    endtask

endclass

