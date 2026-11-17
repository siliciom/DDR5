
class ddr5_mul_wr_bl32otf_x4_seq extends uvm_sequence #(ddr5_seq_item);
 
    `uvm_object_utils(ddr5_mul_wr_bl32otf_x4_seq)
 
    ddr5_seq_item seq;
    ddr5_seq_item dummy_seq;
 
    bit write_ca5;
 
    rand bit [`BG_WIDTH-1:0]  target_bg;
    rand bit [`BA_WIDTH-1:0]  target_ba;
    rand bit [`ROW_WIDTH-1:0] target_row;
    rand bit [`COL_WIDTH-1:0] target_col;
 
 
    function new(string name = "ddr5_mul_wr_bl32otf_x4_seq");
        super.new(name);
    endfunction
 
 
    task body();
 
        seq = ddr5_seq_item::type_id::create("seq");
 
        `uvm_info("SEQ", "GENERATING TRANSACTION", UVM_LOW)
 
 
        // ------------------------------------------------
        // 1. MRW - Configure BL32 OTF
        // ------------------------------------------------
 
        start_item(seq);
 
        if (!seq.randomize() with {
            cmd == MRW;
            bl == BL32_OTF;
            rl == RL22;
            wr_preamble == WR_PRE_2TCK;
            wr_postamble == WR_PSTBLE_1_5TCK;
        })
            `uvm_fatal("SEQ_MRW", "MRW RANDOMIZATION FAILED")
 
        finish_item(seq);
 
        `uvm_info("SEQ_MRW",
            $sformatf("MRW -> BL=%s RL=%s WR_PRE=%s WR_POST=%s",
            seq.bl.name(), seq.rl.name(),
            seq.wr_preamble.name(), seq.wr_postamble.name()),
            UVM_LOW)
 
 
        // ------------------------------------------------
        // 2. Randomize target address
        // ------------------------------------------------
 
        if (!this.randomize() with {
            target_col[3:0] == 4'b0000;
            target_col[10] == 1'b0;
        })
            `uvm_fatal("SEQ_RAND", "Address randomization failed")
 
        `uvm_info("SEQ_RAND",
            $sformatf("BG=%0d BA=%0d ROW=%0d TARGET_COL=%0d",
            target_bg, target_ba, target_row, target_col),
            UVM_LOW)
 
 
        // ------------------------------------------------
        // 3. ACTIVATE
        // ------------------------------------------------
 
        start_item(seq);
 
        if (!seq.randomize() with {
            cmd == ACTIVATE;
            bg == target_bg;
            ba == target_ba;
            row == target_row;
        })
            `uvm_fatal("SEQ_ACTIVATE", "ACTIVATE RANDOMIZATION FAILED")
 
        finish_item(seq);
 
        `uvm_info("SEQ_ACTIVATE",
            $sformatf("ACTIVATE BG=%0d BA=%0d ROW=%0d",
            seq.bg, seq.ba, seq.row), UVM_LOW)
 
 
        // ------------------------------------------------
        // 4. WRITE / READ - BL16 OTF and BL32 OTF
        // ------------------------------------------------
 
        dummy_seq = ddr5_seq_item::type_id::create("dummy_seq");
 
        repeat (4) begin
 
 
            // --------------------------------------------
            // FIRST WRITE
            // --------------------------------------------
 
            start_item(seq);
 
            if (!seq.randomize() with {
                cmd == WRITE;
                bl == BL32_OTF;
                bg == target_bg;
                ba == target_ba;
                col == target_col;
                col[10] == 1'b0;
                ap_n == 1'b1;
            })
                `uvm_fatal("SEQ_WRITE", "WRITE RANDOMIZATION FAILED")
 
            // Save CA5 before reusing seq
            write_ca5 = seq.ca5;
 
            seq.bl32_second_write = 1'b0;
 
            finish_item(seq);
 
            `uvm_info("SEQ_WRITE",
                $sformatf("WRITE BG=%0d BA=%0d COL=%0d CA5=%0b SECOND_WRITE=%0b",
                seq.bg, seq.ba, seq.col,
                write_ca5, seq.bl32_second_write),
                UVM_LOW)
 
 
            // --------------------------------------------
            // SECOND WRITE - Only for BL32
            // --------------------------------------------
 
            if (write_ca5 == 1'b0) begin
 
                start_item(dummy_seq);
 
                if (!dummy_seq.randomize() with {
                    cmd == WRITE;
                    bl == BL32_OTF;
                    bg == target_bg;
                    ba == target_ba;
                    col == (target_col | (1 << 10));
                    col[10] == 1'b1;
                    ca5 == 1'b0;
                    ap_n == 1'b1;
                })
                    `uvm_fatal("SEQ_DUMMY_WRITE",
                        "SECOND BL32 WRITE RANDOMIZATION FAILED")
 
                // Copy the same 32-beat payload
                dummy_seq.dq_burst = seq.dq_burst;
 
                dummy_seq.bl32_second_write = 1'b1;
 
                finish_item(dummy_seq);
 
                `uvm_info("SEQ_DUMMY_WRITE",
                    $sformatf("SECOND WRITE BG=%0d BA=%0d COL=%0d CA5=%0b SECOND_WRITE=%0b",
                    dummy_seq.bg, dummy_seq.ba, dummy_seq.col,
                    dummy_seq.ca5, dummy_seq.bl32_second_write),
                    UVM_LOW)
 
            end
 
 
            // --------------------------------------------
            // FIRST READ
            // --------------------------------------------
 
            start_item(seq);
 
            if (!seq.randomize() with {
                cmd == READ;
                bl == BL32_OTF;
                bg == target_bg;
                ba == target_ba;
                col == target_col;
                col[10] == 1'b0;
                ca5 == write_ca5;
            })
                `uvm_fatal("SEQ_READ", "READ RANDOMIZATION FAILED")
 
            finish_item(seq);
 
            `uvm_info("SEQ_READ",
                $sformatf("READ BG=%0d BA=%0d COL=%0d CA5=%0b",
                seq.bg, seq.ba, seq.col, seq.ca5),
                UVM_LOW)
 
 
            // --------------------------------------------
            // SECOND READ - Only for BL32
            // --------------------------------------------
 
            if (write_ca5 == 1'b0) begin
 
                start_item(dummy_seq);
 
                if (!dummy_seq.randomize() with {
                    cmd == READ;
                    bl == BL32_OTF;
                    bg == target_bg;
                    ba == target_ba;
                    col == (target_col | (1 << 10));
                    col[10] == 1'b1;
                    ca5 == 1'b0;
                })
                    `uvm_fatal("SEQ_DUMMY_READ",
                        "SECOND BL32 READ RANDOMIZATION FAILED")
 
                finish_item(dummy_seq);
 
                `uvm_info("SEQ_DUMMY_READ",
                    $sformatf("SECOND READ BG=%0d BA=%0d COL=%0d CA5=%0b",
                    dummy_seq.bg, dummy_seq.ba,
                    dummy_seq.col, dummy_seq.ca5),
                    UVM_LOW)
 
            end
 
 
            // --------------------------------------------
            // NEXT COLUMN ADDRESS
            // --------------------------------------------
 
            if (write_ca5 == 1'b1)
                target_col = target_col + 16;
            else
                target_col = target_col + 32;
 
            if (target_col[10] == 1'b1)
                `uvm_fatal("SEQ_WRITE",
                    "Column address crossed C10 boundary")
 
        end
 
    endtask
 
endclass
 
 
 
 
