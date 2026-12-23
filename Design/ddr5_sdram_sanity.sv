`timescale 1ps/1ps

module ddr5_sdram_sanity #(
  parameter int unsigned SPEED_GRADE = 4800,
  parameter int unsigned DENSITY_GB  = 16,
  parameter bit          ENABLE_BL32 = 1'b0
) (
  input  logic        ck_t,
  input  logic        ck_c,
  input  logic        reset_n,
  input  logic        cs_n,
  input  logic [13:0] ca,
  inout  wire  [7:0]  dq,
  inout  wire         dqs_t,
  inout  wire         dqs_c,
  input  logic        dm_n,
  input  logic        vrefca,
  input  logic        vrefdq,
  input  logic        zq,
  output logic        alert_n,
  // ---- ECC (SEC-DED) error-injection + observability (TB-driven) ----
  input  logic        ecc_inj_en,     // 1 = corrupt stored data on next read
  input  logic [6:0]  ecc_inj_bit0,   // first data-bit position to flip (0..63)
  input  logic [6:0]  ecc_inj_bit1,   // second bit position (double-bit error)
  input  logic        ecc_inj_dbl,    // 1 = flip two bits (uncorrectable)
  output logic        ecc_single_error, // last read had a corrected single-bit error
  output logic        ecc_double_error  // last read had an uncorrectable double-bit error
);
  import ddr5_pkg::*;
  import ddr5_speed_profile::*;




  logic [13:0] ca1, ca2;
  logic cs1, cs2, pair_valid;
  logic [2:0]  bg, map_bg;
  logic [1:0]  ba, map_ba;
  logic [4:0]  bank_id, map_bank;
  logic [15:0] row, map_row;
  logic [9:0]  col, map_col;
  logic [7:0]  mr_addr, mr_data, mpc_op;
  logic        ap;
  ddr5_cmd_e   cmd;
  logic        cmd_valid;




  logic [31:0] active, rowbuf_valid;
  logic [15:0] open_row  [0:31];
  logic [15:0] rowbuf_open [0:31];
  logic legal_act, legal_rd, legal_wr, legal_pre, timing_error;
  logic mode_2n, crc_en, fgr_en, rfm_en, wl_en, rt_en;
  logic [2:0] rd_pre_mode;   // MR8[2:0] read preamble mode (drives read DQS preamble)
  // Enable the DUT read DQS preamble (JESD79-5, per MR8) — the fix for the
  // "DUT drives no read preamble" scoreboard errors. Parameterised so it can be
  // gated off when running against a TB whose read preamble->data handoff or
  // write-preamble checks are not yet aligned.
  localparam bit DRIVE_RD_PREAMBLE = 1'b1;
  logic [1:0]  bl_mode;
  logic [7:0]  vca, vcs, vdq, mr32, mr33;




  logic refresh_error, self_refresh, power_down;
  logic train_done, train_error, odt_active, zq_done;
  logic mpc_zq_start, mpc_dll_reset, mpc_ecs;
  logic init_done, issue_zq, issue_training;




  logic [15:0] row_decoded;
  logic row_decoded_valid;
  logic [9:0]  col_latched, col_decoded;
  logic [127:0] mem_read, read_fifo_data;
  logic [9:0]  mem_col;
  logic mem_re, mem_we;
  logic [7:0]  read_byte;
  logic [5:0]  beat;
  logic [9:0]  burst_col;
  logic burst_done, read_active, write_active;
  logic [5:0]  read_delay, write_delay;
  // Pipelined write capture. The data burst for a write arrives CWL cycles after the
  // command, and back-to-back writes overlap, so a single-transaction store loses data.
  // We queue each write's target {bank,row,col} at the command, assemble each incoming
  // 16-beat burst with a free-running counter, and store on burst completion using the
  // oldest queued address.
  logic [4:0]   waq_bank [0:7];
  logic [15:0]  waq_row  [0:7];
  logic [9:0]   waq_col  [0:7];
  logic [2:0]   waq_head, waq_tail;
  logic [127:0] wr_word;          // burst being assembled from DQ beats
  logic [127:0] wr_rmw_word;      // existing memory snapshot for DM read-modify-write
  logic [4:0]   st_bank;          // store address/data presented to the memory array
  logic [15:0]  st_row;
  logic [9:0]   st_col;
  logic [127:0] st_data;
  // Write-data receive-window scheduler: each accepted write opens a 16-beat receive
  // window CWL cycles later. Back-to-back windows overlap, so a single gate is not
  // enough; wr_win_sr delays each accept by CWL and rx_remaining keeps the DQ receiver
  // enabled until all expected beats have been captured.
  logic [63:0]  wr_win_sr;
  logic         io_rx_window;
  logic         wr_accept_r;
  logic rd_fifo_valid, rd_fifo_full;







  logic [5:0] wr_beat;
  // Per-write data-window capture control (interamble / back-to-back re-alignment).
  logic       cap_active;    // a write's 16-beat data window is being captured
  logic       win_start_d;   // previous-edge value of wr_win_start (rising-edge detect)
  logic [5:0] beat_eff;      // effective beat index for this edge (scratch)
  logic       cap_eff;       // effective capture-enable for this edge (scratch)
  logic       win_edge;      // this edge is a burst's UI0 (scratch)


  logic auto_precharge_event;
  logic [4:0] auto_precharge_bank;
  logic ap_active_q;
  logic [4:0] ap_bank_q;






  logic issue_zq_r;
  logic zq_trigger;
  always_ff @(posedge ck_t or negedge reset_n)
    if (!reset_n) issue_zq_r <= 1'b0;
    else          issue_zq_r <= issue_zq;
  assign zq_trigger = issue_zq && !issue_zq_r;


  logic clock_pair_error, row_state_error;
  assign clock_pair_error = (ck_t == ck_c);
  assign row_state_error  = active[bank_id] && rowbuf_valid[bank_id] &&
                            (open_row[bank_id] != rowbuf_open[bank_id]);
  assign bank_id = map_bank;




  logic [7:0] dq_rx_data, dq_tx_data;
  logic dq_rx_valid, dq_rx_dqs;
  logic dq_drv_oe, dq_drv_dqs_t, dq_drv_dqs_c, dq_drv_dqs_oe;
  logic io_tx_enable, io_rx_enable;
  logic phy_tx_valid, phy_rx_valid, phy_dqs_sample, phy_dqs_en;
  logic [7:0] phy_tx_data, phy_rx_data;
  logic [7:0] dq_sample;
  logic dqs_preamble_en;
  // Assert DQS preamble 1 clock cycle before data becomes valid (DDR5 preamble = 2 UI LOW)
  assign dqs_preamble_en = read_active && (read_delay == 6'd1);




  ddr5_cmd_capture u_cmd_capture (
    .ck(ck_t), .reset_n(reset_n), .cs_n(cs_n), .ca(ca), .mode_2n(mode_2n),
    .pair_valid(pair_valid), .ca1(ca1), .ca2(ca2), .cs1(cs1), .cs2(cs2)
  );




  ddr5_command_decoder u_command_decoder (
    .ca1(ca1), .ca2(ca2), .cs1(cs1), .cs2(cs2),
    .power_down_state(power_down), .self_refresh_state(self_refresh),
    .cmd(cmd), .valid(cmd_valid), .bg(bg), .ba(ba), .row(row), .col(col),
    .mr_addr(mr_addr), .mr_data(mr_data), .auto_precharge(ap),
    .partial_write(), .mpc_op(mpc_op), .vref_op(), .pre_mode()
  );




  ddr5_address_map u_address_map (
    .bg_i(bg), .ba_i(ba), .row_i(row), .col_i(col),
    .bank_o(map_bank), .bg_o(map_bg), .ba_o(map_ba), .row_o(map_row), .col_o(map_col)
  );





  ddr5_timing_manager #(
    .T_RCD(T_RCD), .T_RP(T_RP), .T_RAS(T_RAS), .T_RC(T_RC),
    .T_RRD_S(T_RRD_S), .T_RRD_L(T_RRD_L), .T_FAW(T_FAW),
    .T_CCD_S(T_CCD_S), .T_CCD_L(T_CCD_L), .T_CCD_L_WR(T_CCD_L_WR),
    .T_WR(T_WR), .T_RTP(T_RTP),
    .T_WTR_S(T_WTR_S), .T_WTR_L(T_WTR_L), .T_RFC(T_RFC1), .T_MRD(T_MRD)
  ) u_timing_manager (
    .ck(ck_t), .reset_n(reset_n),
    .act_cmd(pair_valid && cmd_valid && (cmd == CMD_ACT)),
    .rd_cmd(pair_valid && cmd_valid && ((cmd == CMD_RD) || (cmd == CMD_RDA))),
    .wr_cmd(pair_valid && cmd_valid && ((cmd == CMD_WR) || (cmd == CMD_WRA) ||
                                        (cmd == CMD_WRP) || (cmd == CMD_WRPA))),
    .pre_cmd(pair_valid && cmd_valid && ((cmd == CMD_PREPB) || (cmd == CMD_PRESB))),
    .ref_cmd(pair_valid && cmd_valid && ((cmd == CMD_REFAB) || (cmd == CMD_REFSB) ||
                                         (cmd == CMD_RFMAB) || (cmd == CMD_RFMSB))),
    .mr_cmd(pair_valid && cmd_valid && ((cmd == CMD_MRW) || (cmd == CMD_MRR))),
    .bg(map_bg), .bank(bank_id), .bank_active(active[bank_id]),
    .legal_act(legal_act), .legal_rd(legal_rd), .legal_wr(legal_wr),
    .legal_pre(legal_pre), .legal_ref(), .legal_mr(),
    .tfaw_violation(), .timing_error(timing_error),
    .illegal_act(), .illegal_rd(), .illegal_wr(), .illegal_pre()
  );




  ddr5_bank_controller u_bank_controller (
    .ck(ck_t), .reset_n(reset_n),
    .act_valid(pair_valid && cmd_valid && (cmd == CMD_ACT) && legal_act && row_decoded_valid),
    .act_bank(bank_id), .act_row(row_decoded),
    .pre_pb(pair_valid && cmd_valid && (cmd == CMD_PREPB) && legal_pre),
    .pre_sb(pair_valid && cmd_valid && (cmd == CMD_PRESB) && legal_pre),
    .pre_ab(pair_valid && cmd_valid && (cmd == CMD_PREAB)),
    .pre_bank(bank_id), .auto_precharge_event(auto_precharge_event),
    .auto_precharge_bank(auto_precharge_bank), .active(active), .open_row(open_row),
    .act_legal(), .pre_legal()
  );




  ddr5_row_buffer u_row_buffer (
    .ck(ck_t), .reset_n(reset_n),
    .act_valid(pair_valid && cmd_valid && (cmd == CMD_ACT) && legal_act && row_decoded_valid),
    .act_bank(bank_id), .act_row(row_decoded),
    .pre_pb(pair_valid && cmd_valid && (cmd == CMD_PREPB) && legal_pre),
    .pre_sb(pair_valid && cmd_valid && (cmd == CMD_PRESB) && legal_pre),
    .pre_ab(pair_valid && cmd_valid && (cmd == CMD_PREAB)),
    .pre_bank(bank_id), .auto_precharge_event(auto_precharge_event),
    .auto_precharge_bank(auto_precharge_bank), .row_valid(rowbuf_valid),
    .open_row(rowbuf_open)
  );




  ddr5_row_decoder u_row_decoder (
    .row_addr(map_row), .row_valid(legal_act),
    .selected_row(row_decoded), .selected_valid(row_decoded_valid)
  );




  ddr5_column_address_latch u_column_latch (
    .ck(ck_t), .reset_n(reset_n),
    .load(pair_valid && cmd_valid && ((cmd == CMD_RD) || (cmd == CMD_RDA) ||
                                      (cmd == CMD_WR) || (cmd == CMD_WRA) ||
                                      (cmd == CMD_WRP) || (cmd == CMD_WRPA))),
    .col_i(map_col), .col_o(col_latched)
  );

  ddr5_column_decoder u_column_decoder (
    .start_col(col_latched), .valid(read_active || write_active),
    .decoded_col(col_decoded)
  );




  ddr5_mode_register_file u_mode_register_file (
    .ck(ck_t), .reset_n(reset_n),
    .wr_valid(pair_valid && cmd_valid && (cmd == CMD_MRW)),
    .wr_addr(mr_addr), .wr_data(mr_data),
    .rd_valid(pair_valid && cmd_valid && (cmd == CMD_MRR)),
    .rd_addr(mr_addr), .rd_data(),
    .mode_2n(mode_2n), .burst_length(bl_mode), .crc_enable(crc_en), .ecc_enable(),
    .fgr_enable(fgr_en), .rfm_enable(rfm_en), .write_leveling_enable(wl_en),
    .read_training_enable(rt_en), .read_preamble(rd_pre_mode), .mpsm_enable(), .vrefca_code(),
    .vrefca_value(vca), .vrefcs_value(vcs), .vrefdq_value(vdq),
    .mr32_odt(mr32), .mr33_odt(mr33)
  );




  ddr5_burst_controller u_burst_controller (
    .start_col(col_decoded), .burst_mode(bl_mode), .read_mode(read_active),
    .enable_bl32(ENABLE_BL32), .beat(beat), .burst_col(burst_col),
    .burst_done(burst_done)
  );





  assign mem_col = mem_re ? map_col : col_latched;
  assign mem_re  = pair_valid && cmd_valid && !self_refresh && !power_down && init_done &&
                   ((cmd == CMD_RD) || (cmd == CMD_RDA)) && legal_rd && active[bank_id];





  ddr5_memory_array #(
    .MODEL_BANKS(NUM_BANKS), .MODEL_ROWS(64), .MODEL_COLS(64)
  ) u_memory_array (
    .ck(ck_t), .write_en(mem_we), .read_en(mem_re),
    .bank(mem_we ? st_bank : bank_id),
    .row (mem_we ? st_row  : open_row[bank_id]),
    .col (mem_we ? st_col  : map_col),
    .write_data(st_data), .write_ecc(16'h0000),
    .read_data(mem_read),      .read_ecc()
  );



  ddr5_read_fifo u_read_fifo (
    .ck(ck_t), .reset_n(reset_n),
    .push(mem_re && !rd_fifo_full), .data_i(mem_read),
    .pop(read_active && (read_delay == 0) && burst_done),
    .data_o(read_fifo_data), .valid_o(rd_fifo_valid),
    .full_o(rd_fifo_full), .empty_o()
  );

  ddr5_read_data_path u_read_data_path (
    .data_i(read_fifo_data), .beat_i(beat),
    .burst_col_i(burst_col[3:0]),
    .valid_i(read_active && (read_delay == 0) && rd_fifo_valid), .data_o(read_byte)
  );





  // NOTE: ddr5_write_fifo / ddr5_write_data_path removed — both were dead:
  // write_data_path had valid_i hardcoded 1'b0 (no-op) and write_fifo captured
  // on posedge only (SDR-rate). The live write path is the DDR assembler
  // (always @(ck_t or negedge reset_n)) driven by phy_rx_valid/phy_rx_data.

  ddr5_phy_digital u_phy_digital (
    .tx_valid_i(read_active && (read_delay == 0) && rd_fifo_valid), .tx_data_i(read_byte),
    .rx_valid_i(dq_rx_valid), .rx_data_i(dq_rx_data), .dqs_i(dq_rx_dqs),
    .read_preamble(2'd1), .write_preamble(2'd2),
    .tx_valid_o(phy_tx_valid), .tx_data_o(phy_tx_data),
    .dqs_en_o(phy_dqs_en),
    .rx_valid_o(phy_rx_valid), .rx_data_o(phy_rx_data), .dqs_sample_o(phy_dqs_sample)
  );

  ddr5_io_gating u_io_gating (
    .tx_req(phy_tx_valid),
    .rx_req(io_rx_window),
    .phy_tx_oe(phy_tx_valid),
    .tx_enable(io_tx_enable), .rx_enable(io_rx_enable), .turnaround_conflict()
  );

  ddr5_dq_receiver u_dq_receiver (
    .ck(ck_t), .reset_n(reset_n), .rx_enable(io_rx_enable), .dq_i(dq_sample),
    .dqs_i(dqs_t), .dq_o(dq_rx_data), .valid_o(dq_rx_valid), .dqs_sample_o(dq_rx_dqs)
  );

  ddr5_dq_driver u_dq_driver (
    .ck(ck_t), .reset_n(reset_n), .tx_enable(io_tx_enable), .tx_data(phy_tx_data),
    .dqs_preamble(dqs_preamble_en), .dqs_enable(io_tx_enable),
    .dq_o(dq_tx_data), .dq_oe(dq_drv_oe),
    .dqs_t_o(dq_drv_dqs_t), .dqs_c_o(dq_drv_dqs_c), .dqs_oe(dq_drv_dqs_oe)
  );


  // ================================================================
  // Spec-accurate DDR5 BL16 data datapath (DDR both-edge, CWL/CL).
  // Replaces the single-data-rate DQ serialization so WRITE data is
  // captured and READ data is returned correctly for any address.
  //   - WRITE: wait tCWL from the WRITE command, sample 16 DDR beats.
  //   - READ : wait tCL from the READ command, drive 16 DDR beats + DQS.
  // Storage keyed by {bank,row,col}; row/col folded to the modeled depth.
  // ================================================================
  logic [127:0] beh_mem [bit [31:0]];   // stored data   (128-bit burst word)
  logic [15:0]  beh_ecc [bit [31:0]];   // stored ECC    (2 x 8-bit SEC-DED)
  logic         rd_dq_oe   = 1'b0;   // DQ output-enable: asserted only during read data
  logic         rd_dqs_oe  = 1'b0;   // DQS output-enable: asserted for preamble + data
  logic [7:0]   rd_dq_q   = 8'h00;
  logic         rd_dqs_t_q = 1'b0;
  logic         rd_dqs_c_q = 1'b1;

  // Serializes concurrent read forks: (1) shared ECC decoder inputs, (2) shared DQ/DQS bus.
  semaphore rd_bus_sem;
  initial   rd_bus_sem = new(1);

  wire cas_wr_e = pair_valid && cmd_valid && (cmd == CMD_WR || cmd == CMD_WRA);
  wire cas_rd_e = pair_valid && cmd_valid && (cmd == CMD_RD || cmd == CMD_RDA);

  // ---- ECC (SEC-DED) on lower/upper 64-bit halves, like ddr5_sdram_x8 ----
  logic [127:0] ecc_wr_word;                 // write data feeding ECC encode
  assign ecc_wr_word = st_data;              // combinationally track the burst being stored
  logic [7:0]   ecc_wr_lo, ecc_wr_hi;        // generated check bytes (write)
  // Initialized to a valid all-zero codeword (data=0, ecc=0 → syndrome=0, no error).
  // These feed the combinational read-ECC decoders (u_ecc_rd_lo/hi). Before the first
  // READ they are only otherwise written inside do_rd_burst, so without an initial value
  // they would be X and drive the ddr5_ecc always_comb into a non-convergent (zero-delay)
  // re-evaluation during the write phase — a simulation hang. A defined reset value keeps
  // the decoder stable until a real read loads actual data+ECC.
  logic [127:0] ecc_rd_word  = 128'h0;       // read data+stored ecc feeding ECC decode
  logic [15:0]  ecc_rd_check = 16'h0;
  logic [63:0]  ecc_rd_corr_lo, ecc_rd_corr_hi;
  logic         ecc_se_lo, ecc_de_lo, ecc_se_hi, ecc_de_hi;

  ddr5_ecc u_ecc_wr_lo (.data_i(ecc_wr_word[63:0]),   .ecc_i(8'h00),
    .data_o(), .ecc_o(ecc_wr_lo), .single_error(), .double_error(), .syndrome());
  ddr5_ecc u_ecc_wr_hi (.data_i(ecc_wr_word[127:64]), .ecc_i(8'h00),
    .data_o(), .ecc_o(ecc_wr_hi), .single_error(), .double_error(), .syndrome());

  ddr5_ecc u_ecc_rd_lo (.data_i(ecc_rd_word[63:0]),   .ecc_i(ecc_rd_check[7:0]),
    .data_o(ecc_rd_corr_lo), .ecc_o(), .single_error(ecc_se_lo), .double_error(ecc_de_lo), .syndrome());
  ddr5_ecc u_ecc_rd_hi (.data_i(ecc_rd_word[127:64]), .ecc_i(ecc_rd_check[15:8]),
    .data_o(ecc_rd_corr_hi), .ecc_o(), .single_error(ecc_se_hi), .double_error(ecc_de_hi), .syndrome());

  // ---- Write CRC-8 (JESD79-5): one checker per 4-DQ lane group ----
  // For the x8 device the host appends 2 CRC bytes after the BL16 burst:
  // UI16 carries the low nibbles, UI17 the high nibbles, of the 2 lane CRCs.
  // Each lane group is 4 DQ x 16 UI = 64 bits. The checkers are enabled only
  // during the 1-cycle compare window (crc_chk_en) once a burst is captured.
  logic [63:0] crc_lane      [0:1]; // assembled 64-bit group per lane
  logic [7:0]  crc_recv_lane [0:1]; // CRC byte received for each lane
  logic        crc_chk_en = 1'b0;   // 1-cycle pulse: run CRC compare
  logic [7:0]  crc_lo_o, crc_hi_o;  // computed CRC (diagnostic)
  logic        crc_err_lo, crc_err_hi;
  logic        crc_error;           // ORed lane errors -> alert controller

  ddr5_crc u_crc_lo (.enable(crc_chk_en), .data_i(crc_lane[0]),
    .crc_recv(crc_recv_lane[0]), .crc_o(crc_lo_o), .error(crc_err_lo));
  ddr5_crc u_crc_hi (.enable(crc_chk_en), .data_i(crc_lane[1]),
    .crc_recv(crc_recv_lane[1]), .crc_o(crc_hi_o), .error(crc_err_hi));
  assign crc_error = crc_err_lo | crc_err_hi;

  // ---- ECC (SEC-DED) error injection + observability ----------------------
  // The on-die ECC (ddr5_ecc) already encodes on write and decodes/corrects on
  // read. To FUNCTIONALLY test it (JESD79-5 on-die ECC), the TB flips bit(s)
  // in the stored read data via the ecc_inj_* input ports (driven by a UVM test
  // through the interface). One flipped bit -> corrected (single_error); two ->
  // uncorrectable (double_error) which asserts alert_n. ecc_inj_* default off.
  logic        ecc_se_latched = 1'b0;// observability: last read was corrected
  logic        ecc_de_latched = 1'b0;// observability: last read uncorrectable
  logic        ecc_dbl_err    = 1'b0;// feeds ddr5_alert_controller.ecc_error
  assign ecc_single_error = ecc_se_latched;
  assign ecc_double_error = ecc_de_latched;

  // ---- Auxiliary controllers (instantiated / inert in the data path) ----
  ddr5_ecc_scrub u_ecc_scrub (
    .ck(ck_t), .reset_n(reset_n), .manual_start(1'b0),
    .correctable_error(ecc_se_lo | ecc_se_hi), .bank(bank_id), .row(open_row[bank_id]),
    .scrub_active(), .scrub_writeback(), .error_counter_valid(), .error_count());

  ddr5_loopback_controller u_loopback_controller (
    .ck(ck_t), .reset_n(reset_n), .enable(1'b0), .dq_in(dq), .dqs_in(dqs_t),
    .dq_loop(), .dqs_loop(), .active());

  ddr5_ppr_controller u_ppr_controller (
    .ck(ck_t), .reset_n(reset_n), .enable(1'b0), .bank(bank_id), .row(open_row[bank_id]),
    .key_valid(1'b0), .mpc_request(1'b0), .active(), .repair_applied(), .error());

  function automatic bit [31:0] mem_key(input logic [4:0] bk,
                                        input logic [15:0] rw,
                                        input logic [9:0]  cl);
    mem_key = {bk, rw[15:6], rw[5:0], cl[5:0], 5'b0}; // 5+10+6+6+5 = 32
  endfunction

  // Read DQS preamble pattern per MR8[2:0] (JESD79-5). Returns the DQS_T
  // sequence (DQS_C is its complement) and its length in UI; len/2 = tCK.
  // Matches the testbench get_rd_preamble_pattern() so the monitor sees the
  // DQS toggling the DRAM is expected to drive ahead of read data.
  function automatic int rd_preamble_pattern(input logic [2:0] mode,
                                             output logic pat [0:7]);
    begin
      for (int k = 0; k < 8; k++) pat[k] = 1'b0;
      case (mode)
        3'b000: begin pat[0]=1; pat[1]=0;                               rd_preamble_pattern=2; end
        3'b001: begin pat[0]=0; pat[1]=0; pat[2]=1; pat[3]=0;           rd_preamble_pattern=4; end
        3'b010: begin pat[0]=1; pat[1]=1; pat[2]=1; pat[3]=0;           rd_preamble_pattern=4; end
        3'b011: begin pat[0]=0; pat[1]=0; pat[2]=0; pat[3]=0; pat[4]=1; pat[5]=0;
                      rd_preamble_pattern=6; end
        3'b100: begin pat[0]=0; pat[1]=0; pat[2]=0; pat[3]=0; pat[4]=1; pat[5]=0; pat[6]=1; pat[7]=0;
                      rd_preamble_pattern=8; end
        default: rd_preamble_pattern=2;   // fall back to 1 tCK (2 UI)
      endcase
    end
  endfunction

  // WRITE: capture a BL16 burst tCWL after the WRITE command.
  always @(posedge ck_t) begin
    if (reset_n === 1'b1 && cas_wr_e) begin
      fork
        begin : WR_CAPTURE
          logic [4:0]  bk; logic [15:0] rw; logic [9:0] cl;
          logic [127:0] w; int i, n, j, idx, nbeats;
          logic [7:0]  cap [0:17];      // 16 data + 2 CRC beats
          logic        crc_on;
          bk = bank_id; rw = open_row[bank_id]; cl = map_col;
          crc_on = crc_en;
          nbeats = crc_on ? 18 : 16;

          // ---- Write-burst capture (JESD79-5 write datapath) ----
          // The host presents a BL16 (+2 CRC) burst, DDR both-edge, after the
          // write latency, preceded by a tri-stated preamble. Valid DQ is
          // aligned to the CK edges here, so we sample on each CK edge (both
          // edges = 1 UI each). Start a little early and skip the tri-stated /
          // unknown preamble beats, then latch nbeats consecutive valid beats.
          // This makes capture immune to CWL rounding / preamble length.
          repeat (CWL > 4 ? CWL-4 : 0) @(posedge ck_t);
          idx = 0;
          for (int g = 0; g < 48 && $isunknown(dq); g++) begin
            @(ck_t); #1;                       // skip preamble (DQ tri-stated)
          end
          cap[0] = dq;                         // first valid data beat (UI0)
          for (idx = 1; idx < nbeats; idx++) begin
            @(ck_t); #1; cap[idx] = dq;
          end
          for (i = 0; i < 16; i++) w[i*8 +: 8] = cap[i];

          // NOTE: the data+ECC store to beh_mem/beh_ecc is now done by the DDR assembler
          // commit block (search "beh_mem[mem_key(st_bank") which handles back-to-back
          // writes correctly. This forked capture is retained only for the write-CRC
          // check below (CRC mode). #1 lets ddr5_crc settle before the compare window.
          #1;

          // ---- Write-CRC check (JESD79-5): compare the 2 appended CRC beats ----
          // CRC mode (MR50[0]) appends UI16 (low nibbles) and UI17 (high
          // nibbles) of the 2 lane CRCs. Assemble the per-lane 64-bit groups
          // and received CRC bytes, then open a 1-cycle compare window so
          // ddr5_crc drives crc_error -> ddr5_alert_controller -> alert_n.
          if (crc_on) begin : WR_CRC_CHK
            for (n = 0; n < 2; n++) begin
              for (j = 0; j < 16; j++)
                crc_lane[n][j*4 +: 4] = w[j*8 + n*4 +: 4];
              crc_recv_lane[n] = {cap[17][n*4 +: 4], cap[16][n*4 +: 4]};
            end
            crc_chk_en = 1'b1;           // open compare window
            @(posedge ck_t);             // alert controller samples crc_error
            #1 crc_chk_en = 1'b0;
            $display("[DUT-CRC] t=%0t  recv={%02h,%02h} calc={%02h,%02h} err=%0b%0b",
                     $time, crc_recv_lane[1], crc_recv_lane[0], crc_hi_o, crc_lo_o,
                     crc_err_hi, crc_err_lo);
          end
        end
      join_none
    end
  end

  // READ: drive a BL16/BC8 burst tCL after the READ command.
  // task automatic ensures each concurrent fork gets its own private copy of all
  // local variables — the named-block approach (begin : RD_LAUNCH) does NOT work
  // correctly in Xsim because automatic variables in named blocks inside fork..join_none
  // inside always blocks are not allocated per-fork-instance as IEEE 1800 requires.
  task automatic do_rd_burst(
      input logic [4:0]  bk_in,
      input logic [15:0] rw_in,
      input logic [9:0]  cl_in
  );
    logic [127:0] w;
    int           i;
    logic         pre_pat_l [0:7];
    int           pre_len_l, pre_tck_l, wcyc_l;
    logic [7:0]   rcb16_l, rcb17_l;
    int           n_l, j_l;

    // ---- Phase 1: atomic ECC lookup (serialize shared decoder inputs) ----
    rd_bus_sem.get(1);
    ecc_rd_word  = beh_mem.exists(mem_key(bk_in,rw_in,cl_in)) ?
                   beh_mem[mem_key(bk_in,rw_in,cl_in)] : {16{8'hxx}};
    ecc_rd_check = beh_ecc.exists(mem_key(bk_in,rw_in,cl_in)) ?
                   beh_ecc[mem_key(bk_in,rw_in,cl_in)] : 16'h0000;
    if (ecc_inj_en) begin
      ecc_rd_word[ecc_inj_bit0] = ~ecc_rd_word[ecc_inj_bit0];
      if (ecc_inj_dbl)
        ecc_rd_word[ecc_inj_bit1] = ~ecc_rd_word[ecc_inj_bit1];
    end
    #1;
    ecc_se_latched = ecc_se_lo | ecc_se_hi;
    ecc_de_latched = ecc_de_lo | ecc_de_hi;
    ecc_dbl_err    = ecc_de_latched;
    w = {ecc_rd_corr_hi, ecc_rd_corr_lo};
    $display("[DUT-ECC] t=%0t  bank=%0d row=%0d col=%0d  inj=%b dbl=%b  single_err=%b double_err=%b  corr_data=%h",
             $time, bk_in, rw_in, cl_in, ecc_inj_en, ecc_inj_dbl, ecc_se_latched, ecc_de_latched, w);
    rd_bus_sem.put(1);

    // ---- Preamble timing wait (independent — no bus hold between phases) ----
    if (DRIVE_RD_PREAMBLE) begin
      pre_len_l = rd_preamble_pattern(rd_pre_mode, pre_pat_l);
      pre_tck_l = pre_len_l / 2;
      wcyc_l    = (CL > pre_tck_l + 1) ? (CL - pre_tck_l - 1) : 0;
      repeat (wcyc_l) @(posedge ck_t);
      @(negedge ck_t);
    end else begin
      repeat (CL) @(posedge ck_t);
    end

    // ---- Phase 2: serialize drive bus (preamble + data + postamble) ----
    rd_bus_sem.get(1);

    if (DRIVE_RD_PREAMBLE) begin
      rd_dqs_oe = 1'b1;
      for (i = 0; i < pre_len_l; i++) begin
        rd_dqs_t_q = pre_pat_l[i]; rd_dqs_c_q = ~pre_pat_l[i]; @(ck_t);
      end
    end else begin
      rd_dqs_oe = 1'b1;
    end

    rd_dq_oe   = 1'b1;
    rd_dq_q    = w[0 +: 8];
    rd_dqs_t_q = ~rd_dqs_t_q; rd_dqs_c_q = ~rd_dqs_c_q; @(ck_t);
    for (i = 0; i < 16; i++) begin
      rd_dq_q    = w[i*8 +: 8];
      rd_dqs_t_q = ~rd_dqs_t_q; rd_dqs_c_q = ~rd_dqs_c_q; @(ck_t);
    end
    if (!crc_en) begin
      rd_dqs_t_q = ~rd_dqs_t_q; rd_dqs_c_q = ~rd_dqs_c_q; @(ck_t);
    end
    if (crc_en) begin
      for (n_l = 0; n_l < 2; n_l++)
        for (j_l = 0; j_l < 16; j_l++)
          crc_lane[n_l][j_l*4 +: 4] = w[j_l*8 + n_l*4 +: 4];
      #1;
      rcb16_l = {crc_hi_o[3:0], crc_lo_o[3:0]};
      rcb17_l = {crc_hi_o[7:4], crc_lo_o[7:4]};
      rd_dq_q = rcb16_l; rd_dqs_t_q = ~rd_dqs_t_q; rd_dqs_c_q = ~rd_dqs_c_q; @(ck_t);
      rd_dq_q = rcb17_l; rd_dqs_t_q = ~rd_dqs_t_q; rd_dqs_c_q = ~rd_dqs_c_q; @(ck_t);
      rd_dqs_t_q = ~rd_dqs_t_q; rd_dqs_c_q = ~rd_dqs_c_q; @(ck_t);
    end
    #1 rd_dq_oe = 1'b0;
    if (DRIVE_RD_PREAMBLE) @(ck_t);
    #1 rd_dqs_oe = 1'b0;
    ecc_dbl_err = 1'b0;
    $display("[DUT-RD ] t=%0t  bank=%0d row=%0d col=%0d  data=%h", $time, bk_in, rw_in, cl_in, w);

    rd_bus_sem.put(1);
  endtask

  always @(posedge ck_t) begin
    if (reset_n === 1'b1 && cas_rd_e) begin
      fork
        do_rd_burst(bank_id, open_row[bank_id], map_col);
      join_none
    end
  end

  assign dq        = rd_dq_oe  ? rd_dq_q    : 8'bz;
  assign dqs_t     = rd_dqs_oe ? rd_dqs_t_q : 1'bz;
  assign dqs_c     = rd_dqs_oe ? rd_dqs_c_q : 1'bz;
  assign dq_sample = dq;





  ddr5_refresh_controller #(.TREFI(T_REFI1), .TRFC(T_RFC1)) u_refresh_controller (
    .ck(ck_t), .reset_n(reset_n),
    .enable(!self_refresh && !power_down),
    .refab_cmd(pair_valid && cmd_valid && (cmd == CMD_REFAB)),
    .refsb_cmd(pair_valid && cmd_valid && (cmd == CMD_REFSB)),
    .rfmab_cmd(pair_valid && cmd_valid && (cmd == CMD_RFMAB)),
    .rfmsb_cmd(pair_valid && cmd_valid && (cmd == CMD_RFMSB)),
    .ba(map_ba), .fgr_enable(fgr_en), .rfm_enable(rfm_en),
    .refresh_due(), .refresh_busy(), .refresh_row(),
    .same_bank_counter(), .refresh_error(refresh_error)
  );

  ddr5_init_fsm u_init_fsm (
    .ck(ck_t), .reset_n(reset_n),
    .zq_present(zq), .zq_complete(zq_done),
    .training_done(train_done), .init_done(init_done),
    .issue_mrw(), .issue_mpc(), .issue_zq(issue_zq), .issue_training(issue_training)
  );

  ddr5_training_controller u_training_controller (
    .ck(ck_t), .reset_n(reset_n), .start(issue_training),
    .read_training_en(rt_en), .write_leveling_en(wl_en),
    .ca_done(), .cs_done(), .wl_done(), .rd_done(), .vref_done(),
    .done(train_done), .training_error(train_error)
  );

  ddr5_mpc_controller u_mpc_controller (
    .ck(ck_t), .reset_n(reset_n),
    .valid(pair_valid && cmd_valid && (cmd == CMD_MPC)), .op(mpc_op),
    .zq_start(mpc_zq_start), .zq_latch(), .dll_reset(mpc_dll_reset),
    .enter_ca_training(), .enter_cs_training(), .exit_cs_training(),
    .set_2n(), .set_1n(), .manual_ecs(mpc_ecs),
    .dqs_osc_start(), .dqs_osc_stop(), .apply_vref_odt()
  );

  ddr5_power_controller u_power_controller (
    .ck(ck_t), .reset_n(reset_n),
    .sre(pair_valid && cmd_valid && (cmd == CMD_SRE)),
    .sref(pair_valid && cmd_valid && (cmd == CMD_SREF)),
    .srx(pair_valid && cmd_valid && (cmd == CMD_SRX)),
    .pde(pair_valid && cmd_valid && (cmd == CMD_PDE)),
    .pdx(pair_valid && cmd_valid && (cmd == CMD_PDX)),
    .self_refresh(self_refresh), .freq_change_mode(), .power_down(power_down)
  );

  ddr5_odt_vref_zq u_odt_vref_zq (
    .ck(ck_t), .reset_n(reset_n), .mr32(mr32), .mr33(mr33),
    .vrefca_code(vca), .vrefcs_code(vcs), .vrefdq_code(vdq),
    .vrefca_in(vrefca), .vrefdq_in(vrefdq),
    .zq_command(zq_trigger || mpc_zq_start),
    .odt_active(odt_active), .zq_done(zq_done), .vrefca(), .vrefcs(), .vrefdq()
  );





  // MRW to MR50 with OP[3]=0 clears the sticky CRC/ECC alert status (JESD79-5 §4.37).
  wire alert_mrw_clear = pair_valid && cmd_valid && (cmd == CMD_MRW) &&
                         (mr_addr == 8'd50) && (mr_data[3] == 1'b0);

  ddr5_alert_controller u_alert_controller (
    .ck(ck_t), .reset_n(reset_n),
    .crc_error(crc_error),
    .ecc_error(ecc_dbl_err),
    .training_error(train_error),
    .mrw_clear(alert_mrw_clear),
    .alert_n(alert_n)
  );





  // -------- Command / FSM / receive-window (posedge) --------
  always_ff @(posedge ck_t or negedge reset_n) begin
    if (!reset_n) begin
      read_active   <= 1'b0;
      write_active  <= 1'b0;
      beat          <= '0;
      read_delay    <= '0;
      write_delay   <= '0;
      ap_active_q   <= 1'b0;
      ap_bank_q     <= '0;
      waq_tail      <= '0;
      wr_win_sr     <= '0;
      wr_accept_r   <= 1'b0;
    end else begin
      wr_accept_r   <= 1'b0;

      // Receive-window shift register: each accepted write (delayed 1 cycle via
      // wr_accept_r) marks a window that becomes active CWL cycles later and lasts
      // one BL16 burst (8 tCK). Back-to-back windows overlap -> continuous enable.
      wr_win_sr <= {wr_win_sr[62:0], wr_accept_r};

      if (pair_valid && cmd_valid && !self_refresh && !power_down && init_done) begin
        if ((cmd == CMD_RD || cmd == CMD_RDA) && legal_rd && active[bank_id]) begin

          read_active  <= 1'b1;
          write_active <= 1'b0;
          beat         <= '0;
          read_delay   <= CL[5:0];
          ap_active_q  <= ap;
          ap_bank_q    <= bank_id;
        end else if ((cmd == CMD_WR || cmd == CMD_WRA ||
                      cmd == CMD_WRP || cmd == CMD_WRPA) &&
                     legal_wr && active[bank_id]) begin

          write_active  <= 1'b1;
          read_active   <= 1'b0;
          beat          <= '0;
          write_delay   <= CWL[5:0];
          ap_active_q   <= ap;
          ap_bank_q     <= bank_id;
          // Queue this write's target address; the store fires when its burst completes.
          waq_bank[waq_tail] <= bank_id;
          waq_row [waq_tail] <= open_row[bank_id];
          waq_col [waq_tail] <= map_col;
          waq_tail <= waq_tail + 3'd1;
          wr_accept_r <= 1'b1;   // schedule this write's data receive window (CWL later)
        end
      end

      if (read_active) begin
        if (read_delay != 0) read_delay <= read_delay - 1'b1;
        else if (burst_done) read_active <= 1'b0;
        else beat <= beat + 1'b1;
      end

      if (write_active) begin
        if (write_delay != 0)      write_delay <= write_delay - 1'b1;
        else if (beat < 6'd15)     beat <= beat + 1'b1;
        else                       write_active <= 1'b0;
      end

    end
  end

  // Receive enable: active for a generous window around each write's data burst. The
  // write data arrives ~CWL after the command; in wr_win_sr (which is the accept pulse
  // delayed one bit per CK) that corresponds to bits ~CWL-2 .. CWL+6. A wide window here
  // guarantees the full 16-beat DDR burst (8 tCK) is covered; the dq/dqs !== x/z gating
  // in the receiver trims it to exactly the valid data beats.
  assign io_rx_window = |wr_win_sr[CWL+12 -: 24];

  // Precise per-write data-window start tap: an accepted write's receive pulse reaches
  // this bit of wr_win_sr exactly at the burst's first data beat (UI0). Each write's
  // data begins CWL after its command regardless of tCCD, so this re-aligns the beat
  // counter per burst and the stray interamble UIs that sit between back-to-back
  // bursts (which the receiver also marks valid) are discarded instead of shifting the
  // next burst. Calibrated against the known-good first (WR_NORMAL) burst.
  localparam int WIN_START_TAP = CWL - 2;
  wire wr_win_start = wr_win_sr[WIN_START_TAP];

  // -------- DDR write-data assembler (both CK edges) --------
  // The host drives 2 beats per tCK (even UIs on posedge, odd UIs on negedge), so the
  // assembler runs on both edges. Capture is gated to exactly one 16-beat window per
  // write, started at that write's UI0 (wr_win_start rising edge) and ended on the
  // final beat; beats outside a window (interamble gap UIs) are ignored.
  always @(ck_t or negedge reset_n) begin
    if (!reset_n) begin
      mem_we      <= 1'b0;
      wr_beat     <= '0;
      wr_word     <= '0;
      wr_rmw_word <= '0;
      st_bank     <= '0;
      st_row      <= '0;
      st_col      <= '0;
      st_data     <= '0;
      waq_head    <= '0;
      cap_active  <= 1'b0;
      win_start_d <= 1'b0;
    end else begin
      mem_we      <= 1'b0;
      win_start_d <= wr_win_start;
      // Rising edge of wr_win_start = this burst's UI0: restart the beat counter and
      // (re)activate capture, overriding any stray count left from the previous burst.
      win_edge = wr_win_start && !win_start_d;
      beat_eff = win_edge ? 6'd0 : wr_beat;
      cap_eff  = win_edge ? 1'b1 : cap_active;
      if (win_edge) cap_active <= 1'b1;

      if (phy_rx_valid && cap_eff) begin
        if (beat_eff == 6'd0) begin
          // Snapshot existing content for DM RMW (JESD79-5 §4.8: dm_n=0 → retain existing byte).
          wr_rmw_word <= beh_mem.exists(mem_key(waq_bank[waq_head], waq_row[waq_head], waq_col[waq_head])) ?
                         beh_mem[mem_key(waq_bank[waq_head], waq_row[waq_head], waq_col[waq_head])] : 128'h0;
          wr_word[7:0] <= dm_n ? phy_rx_data :
                          (beh_mem.exists(mem_key(waq_bank[waq_head], waq_row[waq_head], waq_col[waq_head])) ?
                           beh_mem[mem_key(waq_bank[waq_head], waq_row[waq_head], waq_col[waq_head])][7:0] : 8'h0);
        end else begin
          wr_word[beat_eff*8 +: 8] <= (dm_n ? phy_rx_data : wr_rmw_word[beat_eff*8 +: 8]);
        end
        if (beat_eff == (bl_mode[0] ? 6'd7 : 6'd15)) begin
          wr_beat    <= '0;
          cap_active <= 1'b0;          // window complete; wait for next UI0
          mem_we     <= 1'b1;
          st_bank    <= waq_bank[waq_head];
          st_row     <= waq_row [waq_head];
          st_col     <= waq_col [waq_head];
          if (bl_mode[0])
            // BC8: upper 64 bits retain existing content (JESD79-5: chopped beats must not overwrite)
            st_data <= {wr_rmw_word[127:64],
                        (dm_n ? phy_rx_data : wr_rmw_word[63:56]),
                        wr_word[55:0]};
          else
            st_data <= {(dm_n ? phy_rx_data : wr_rmw_word[127:120]), wr_word[119:0]};
          waq_head <= waq_head + 3'd1;
        end else begin
          wr_beat <= beat_eff + 1'b1;
        end
      end
    end
  end

  // Commit each assembled write burst to the behavioral store (beh_mem) that the read
  // path uses. Driven by the DDR assembler's mem_we/st_* (which handle back-to-back
  // bursts correctly), replacing the per-command forked capture that mis-aligned on
  // seamless writes. Triggered on BOTH CK edges so the one-edge mem_we pulse is caught
  // regardless of which edge the burst's last beat landed on. ecc_wr_word is a
  // continuous assign (below) so the ECC check bytes track st_data combinationally.
  always @(ck_t) begin
    if (reset_n === 1'b1 && mem_we) begin
      beh_mem[mem_key(st_bank, st_row, st_col)] = st_data;
      beh_ecc[mem_key(st_bank, st_row, st_col)] = {ecc_wr_hi, ecc_wr_lo};
    end
  end

  assign auto_precharge_event = burst_done && (read_active || write_active) && ap_active_q;
  assign auto_precharge_bank  = ap_bank_q;

endmodule

