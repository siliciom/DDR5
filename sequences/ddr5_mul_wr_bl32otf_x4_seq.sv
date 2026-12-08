
//------------------------------------------------------------------------------
// Component    : ddr5_mul_wr_bl32otf_x4_seq
// Test Owner   : jyothi
//
// Description  : Configures BL32 OTF mode and performs multiple WRITE and READ
//                operations, alternating between BL16 OTF and BL32 modes for
//                x4 configuration.
//------------------------------------------------------------------------------

class ddr5_mul_wr_bl32otf_x4_seq extends uvm_sequence #(ddr5_seq_item);

    `uvm_object_utils(ddr5_mul_wr_bl32otf_x4_seq)

    ddr5_seq_item seq;
    ddr5_seq_item second_seq;

    rand bit [`BG_WIDTH-1:0]  target_bg;
    rand bit [`BA_WIDTH-1:0]  target_ba;
    rand bit [`ROW_WIDTH-1:0] target_row;
    rand bit [9:0] target_col;

    bit [9:0] first_col;
    bit [9:0] second_col;

    // CA5 = 1 : BL16 OTF
    // CA5 = 0 : BL32
    bit ca5_mode = 1'b0;

    // Used only for BL16 OTF
    // 0 = First 16-beat half
    // 1 = Second 16-beat half
    bit select_upper_half = 1'b1;

    function new(string name = "ddr5_mul_wr_bl32otf_x4_seq");
        super.new(name);
    endfunction

    task body();

        seq        = ddr5_seq_item::type_id::create("seq");
        second_seq = ddr5_seq_item::type_id::create("second_seq");

        // 1. MRW - Configure BL32 OTF

        start_item(seq);
        if (!seq.randomize() with {cmd == MRW; bl == BL32_OTF; rl == RL22; wr_preamble == WR_PRE_2TCK; wr_postamble == WR_PSTBLE_1_5TCK;})
            `uvm_fatal("SEQ_MRW", "MRW RANDOMIZATION FAILED")
        finish_item(seq);

        // 2. Generate random column address

        if (!this.randomize() with {target_col[4:0] == 5'b0; target_col <= 10'd800;})
            `uvm_fatal("SEQ_ADDR", "ADDRESS RANDOMIZATION FAILED")

        first_col  = target_col;
        second_col = first_col + 10'd16;

        `uvm_info("SEQ_ADDR", $sformatf("FIRST COL=%0d SECOND COL=%0d", first_col, second_col), UVM_LOW)

        // 3. ACTIVATE

        start_item(seq);
        if (!seq.randomize() with {cmd == ACTIVATE; bg == target_bg; ba == target_ba; row == target_row;})
            `uvm_fatal("SEQ_ACT", "ACTIVATE RANDOMIZATION FAILED")
        finish_item(seq);

        repeat (4) begin

            // Alternate BL16 OTF (CA5=1) and BL32 (CA5=0)

            ca5_mode = ~ca5_mode;

            // Each BL16 OTF pass uses the other half

            if (ca5_mode == 1'b1)
                select_upper_half = ~select_upper_half;

            `uvm_info("SEQ_OP", $sformatf("CA5=%0b UPPER_HALF=%0b FIRST_COL=%0d", ca5_mode, select_upper_half, first_col), UVM_LOW)

            // 4. FIRST WRITE

            start_item(seq);
            if (!seq.randomize() with {cmd == WRITE; bl == BL32_OTF; bg == target_bg; ba == target_ba; row == target_row; col[9:0] == first_col; ca5 == ca5_mode; col[10] == (ca5_mode ? select_upper_half : 1'b0);})
                `uvm_fatal("SEQ_WR1", "FIRST WRITE RANDOMIZATION FAILED")

            seq.bl32_second_write = 1'b0;
            seq.bl32_second_read = 1'b0;

            finish_item(seq);

            `uvm_info("SEQ_WR1", $sformatf("FIRST WRITE CA5=%0b C10=%0b COL_LOW=%0d", seq.ca5, seq.col[10], seq.col[9:0]), UVM_LOW)

            // 5. SECOND WRITE - Only for BL32

            if (ca5_mode == 1'b0) begin

                start_item(second_seq);
                if (!second_seq.randomize() with {cmd == WRITE; bl == BL32_OTF; bg == target_bg; ba == target_ba; row == target_row; col[9:0] == second_col; col[10] == 1'b1; ca5 == 1'b0;})
                    `uvm_fatal("SEQ_WR2", "SECOND WRITE RANDOMIZATION FAILED")

                // Use the same payload for the second half

                second_seq.dq_burst = seq.dq_burst;

                second_seq.bl32_second_write = 1'b1;

                finish_item(second_seq);

                `uvm_info("SEQ_WR2", $sformatf("SECOND WRITE CA5=%0b C10=%0b COL_LOW=%0d", second_seq.ca5, second_seq.col[10], second_seq.col[9:0]), UVM_LOW)

            end

            // 6. FIRST READ

            start_item(seq);
            if (!seq.randomize() with {cmd == READ; bl == BL32_OTF; rl == RL22; bg == target_bg; ba == target_ba; row == target_row; col[9:0] == first_col; ca5 == ca5_mode; col[10] == (ca5_mode ? select_upper_half : 1'b0);})
                `uvm_fatal("SEQ_RD1", "FIRST READ RANDOMIZATION FAILED")

            seq.bl32_second_write = 1'b0;
            seq.bl32_second_read = 1'b0;

            finish_item(seq);

            // 7. SECOND READ - Only for BL32

            if (ca5_mode == 1'b0) begin

                start_item(second_seq);
                if (!second_seq.randomize() with {cmd == READ; bl == BL32_OTF; rl == RL22; bg == target_bg; ba == target_ba; row == target_row; col[9:0] == second_col; col[10] == 1'b1; ca5 == 1'b0;})
                    `uvm_fatal("SEQ_RD2", "SECOND READ RANDOMIZATION FAILED")

                second_seq.bl32_second_write = 1'b0;
                second_seq.bl32_second_read = 1'b1;

                finish_item(second_seq);

                `uvm_info("SEQ_RD2", $sformatf("SECOND READ CA5=%0b C10=%0b COL_LOW=%0d", second_seq.ca5, second_seq.col[10], second_seq.col[9:0]), UVM_LOW)

            end

        end

    endtask

endclass

