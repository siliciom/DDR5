//==============================================================================
// Component Name : ddr5_monitor
// Type           : UVM Monitor
//==============================================================================

`include "../config/ddr5_timingpar.sv"

class ddr5_monitor extends uvm_monitor;

  `uvm_component_utils(ddr5_monitor)

  virtual ddr5_interface vif;

  uvm_analysis_port #(ddr5_seq_item) ddr5_ap;

  ddr5_seq_item tr;

  bit [2:0] current_rd_preamble;

  bit [1:0] current_wr_preamble;

  burst_length_e current_bl;

  bit  current_crc_en = 0;

  bit [`ROW_WIDTH-1:0] active_row [0:(1<<`BG_WIDTH)-1] [0:(1<<`BA_WIDTH)-1];

  bit bank_active [0:(1<<`BG_WIDTH)-1] [0:(1<<`BA_WIDTH)-1];

  bit powerdown_active = 1'b0;

  int rd_preamble_tck;

  int rd_preamble_samples;

  // Consecutive normal BL16 WRITE tracking

  longint unsigned ck_cycle_count = 0;

  longint unsigned prev_write_cycle = 0;

  bit have_prev_write = 1'b0;

  bit [`BG_WIDTH-1:0] prev_write_bg = '0;

  bit prev_write_bl16 = 1'b0;

  //------------------------------------------------------------------------------
  // Dedicated timing-checker history
  // These variables are separate from existing transaction-monitoring history.
  //------------------------------------------------------------------------------

  longint unsigned timing_last_act[8][4];
  longint unsigned timing_last_pre[8][4];
  longint unsigned timing_last_read[8][4];
  longint unsigned timing_last_write[8][4];
  bit timing_act_valid[8][4];
  bit timing_pre_valid[8][4];
  bit timing_read_valid[8][4];
  bit timing_write_valid[8][4];

  // Previous MRW command history for tMRD
  longint unsigned timing_prev_mrw_cycle;
  bit              timing_prev_mrw_valid;

  // Previous ACT command, across all banks
  longint unsigned timing_prev_act_cycle;
  int unsigned timing_prev_act_bg;
  int unsigned timing_prev_act_ba;
  bit timing_prev_act_valid;

  // Previous READ command
  longint unsigned timing_prev_read_cycle;
  int unsigned timing_prev_read_bg;
  bit timing_prev_read_valid;

  // Previous WRITE command
  longint unsigned timing_prev_write_cycle;
  int unsigned timing_prev_write_bg;
  bit timing_prev_write_valid;

  // Global PRE history for tPPD
  longint unsigned timing_prev_pre_cycle;
  bit              timing_prev_pre_valid;

  // Four-activate-window history
  longint unsigned timing_act_q[$];

  // BL32 two-WRITE pairing
  ddr5_seq_item bl32_wr_tr;

  bit bl32_pair_pending = 1'b0;
  bit bl32_first_data_done = 1'b0;

  bit [`BG_WIDTH-1:0] bl32_first_bg;
  bit [`BA_WIDTH-1:0] bl32_first_ba;
  bit [`ROW_WIDTH-1:0] bl32_first_row;

  longint unsigned bl32_first_cycle;

  // BL32 two-READ pairing
  ddr5_seq_item bl32_rd_tr;

  bit bl32_rd_pair_pending = 1'b0;
  bit bl32_rd_first_data_done = 1'b0;
  bit bl32_rd_response_present = 1'b0;

  bit [`BG_WIDTH-1:0] bl32_rd_first_bg;
  bit [`BA_WIDTH-1:0] bl32_rd_first_ba;
  bit [`ROW_WIDTH-1:0] bl32_rd_first_row;

  longint unsigned bl32_rd_first_cycle;

  ddr5_seq_item mon_txn_q[$];

  semaphore mon_q_sem = new(1);

  //==============================================================================
  // UVM COMPONENT CONSTRUCTION AND PHASES
  //==============================================================================
  function new(string name = "ddr5_monitor", uvm_component parent = null);

    super.new(name, parent);

    ddr5_ap = new("ddr5_ap", this);

    current_rd_preamble = 3'b000;

    current_wr_preamble = 2'b00;

    current_bl = BL16;

  endfunction

  function void build_phase(uvm_phase phase);

    super.build_phase(phase);

    if (!uvm_config_db#(virtual ddr5_interface)::get(this, "", "ddr5_interface", vif))

      `uvm_fatal("MON", "NO INTERFACE")

  endfunction

  task run_phase(uvm_phase phase);

    fork

      monitor_commands();

      monitor_reset();

      count_ck_cycles();

      publish_transactions();
    join

  endtask

  //------------------------------------------------------------------------------
  // Report timing violation
  //------------------------------------------------------------------------------

  task automatic report_timing_violation(
      input string rule_name,
      input longint unsigned previous_cycle,
      input longint unsigned current_cycle,
      input int unsigned required_cycles
    );

    if (current_cycle >= previous_cycle) begin

      if ((current_cycle - previous_cycle) < required_cycles) begin

        `uvm_error("TIMING_VIOLATION",
          $sformatf(
            "%s VIOLATION: Gap=%0d Required=%0d",
            rule_name,
            current_cycle - previous_cycle,
            required_cycles
          )
        )

      end
    end

  endtask

  //------------------------------------------------------------------------------
  // Exact READ/WRITE latency checker
  // TCL  : READ command to first READ DQ beat
  // TCWL : WRITE command to first WRITE DQ beat
  //------------------------------------------------------------------------------

  task automatic check_data_latency(
      input string rule_name,
      input longint unsigned command_cycle,
      input int unsigned expected_latency
    );

    longint unsigned observed_cycle;
    longint unsigned actual_latency;

    observed_cycle = ck_cycle_count - 1;

    if (observed_cycle < command_cycle) begin

      `uvm_error("LATENCY_CHECK",
        $sformatf(
          "%s CHECK INVALID: CMD_CYCLE=%0d OBSERVED_CYCLE=%0d. Check CK/DQS monitor alignment.",
          rule_name, command_cycle, observed_cycle
      ))

    end
    else begin

      actual_latency = observed_cycle - command_cycle;

      if (actual_latency < expected_latency) begin

        `uvm_error("LATENCY_VIOLATION",
          $sformatf(
            "%s VIOLATION: CMD_CYCLE=%0d DATA_CYCLE=%0d ACTUAL_LATENCY=%0d EXPECTED_LATENCY=%0d",
            rule_name,
            command_cycle,
            observed_cycle,
            actual_latency,
            expected_latency
        ))

      end
      else begin

        `uvm_info("LATENCY_CHECK",
          $sformatf(
            "%s PASS: CMD_CYCLE=%0d DATA_CYCLE=%0d LATENCY=%0d",
            rule_name,
            command_cycle,
            observed_cycle,
            actual_latency
          ),
          UVM_LOW
        )

      end

    end

  endtask

  //------------------------------------------------------------------------------
  // Detect the actual first WRITE data beat and check TCWL.
  // Do not wait for the expected TCWL before starting the check.
  //------------------------------------------------------------------------------

  task automatic check_write_tcwl(
      input longint unsigned command_cycle
    );

    int wait_count;
    bit first_data_found;

    wait_count = 0;
    first_data_found = 1'b0;

    if (`DATA_WIDTH == 16) begin

      // x16: observe the lower and upper DQS pairs.
      while (!first_data_found &&
        (wait_count < (`TCWL + 8))) begin

        @(vif.ddr5_mon_dqsl_t_cb);

        wait_count++;

        if ((vif.ddr5_mon_dqsl_t_cb.dqsl_t === 1'b1) &&
          (vif.ddr5_mon_dqsl_t_cb.dqsl_c === 1'b0) &&
          (vif.ddr5_mon_dqsl_t_cb.dqsu_t === 1'b1) &&
          (vif.ddr5_mon_dqsl_t_cb.dqsu_c === 1'b0) &&
          !$isunknown(vif.ddr5_mon_dqsl_t_cb.dq)) begin

          first_data_found = 1'b1;
        end

      end

    end
    else begin

      // x4/x8: observe the DQS pair.
      while (!first_data_found &&
        (wait_count < (`TCWL + 8))) begin

        @(vif.ddr5_mon_dqs_t_cb);

        wait_count++;

        if ((vif.ddr5_mon_dqs_t_cb.dqs_t === 1'b1) &&
          (vif.ddr5_mon_dqs_t_cb.dqs_c === 1'b0) &&
          !$isunknown(vif.ddr5_mon_dqs_t_cb.dq)) begin

          first_data_found = 1'b1;

          `uvm_info("TCWL_FIRST_BEAT",
            $sformatf(
              "x4/x8 FIRST DQ=%0h CMD_CYCLE=%0d",
              vif.ddr5_mon_dqs_t_cb.dq,
              command_cycle
            ),
            UVM_LOW)

        end

      end

    end

    if (first_data_found) begin

      check_data_latency(
        "TCWL",
        command_cycle,
        `TCWL
      );

    end
    else begin

      `uvm_error("TCWL_DATA_NOT_FOUND",
        $sformatf(
          "No valid WRITE DQ beat detected within %0d CK after WRITE command. CMD_CYCLE=%0d",
          `TCWL + 8,
          command_cycle
      ))

    end

  endtask

  //------------------------------------------------------------------------------
  // Clear dedicated timing history
  //------------------------------------------------------------------------------

  task automatic clear_timing_history();

    foreach (timing_act_valid[bg,ba]) begin

      timing_last_act[bg][ba]   = 0;
      timing_last_pre[bg][ba]   = 0;
      timing_last_read[bg][ba]  = 0;
      timing_last_write[bg][ba] = 0;

      timing_act_valid[bg][ba]   = 0;
      timing_pre_valid[bg][ba]   = 0;
      timing_read_valid[bg][ba]  = 0;
      timing_write_valid[bg][ba] = 0;

    end

    timing_prev_mrw_cycle = 0;
    timing_prev_mrw_valid = 1'b0;

    timing_prev_act_cycle = 0;
    timing_prev_act_bg    = 0;
    timing_prev_act_ba    = 0;
    timing_prev_act_valid = 0;

    timing_prev_read_cycle = 0;
    timing_prev_read_bg    = 0;
    timing_prev_read_valid = 0;

    timing_prev_write_cycle = 0;
    timing_prev_write_bg    = 0;
    timing_prev_write_valid = 0;

    timing_prev_pre_cycle = 0;
    timing_prev_pre_valid = 1'b0;

    timing_act_q.delete();

  endtask

  //------------------------------------------------------------------------------
  // DDR5 Timing Checker
  // Every decoded command is checked against all applicable timing rules.
  //------------------------------------------------------------------------------

  task automatic check_timing(
      input string cmd,
      input int unsigned bg,
      input int unsigned ba,
      input longint unsigned command_cycle,
      input bit check_pre_bg = 1'b1,
      input bit bank_was_active = 1'b1,
      input bit bl32_mode = 1'b0
    );

    // Invalid bank address protection
    if ((bg >= 8) || (ba >= 4)) begin
      `uvm_error("TIMING_VIOLATION",
        $sformatf("Invalid BG=%0d BA=%0d", bg, ba))
      return;
    end

    //==========================================================================
    // ACTIVATE
    //==========================================================================

    if (cmd == "ACT") begin

      // tRC: ACT to ACT, same bank
      if (timing_act_valid[bg][ba]) begin

        report_timing_violation(
          "tRC",
          timing_last_act[bg][ba],
          command_cycle,
          `TRC
        );

      end

      // tRP: PRE to ACT, same bank
      if (timing_pre_valid[bg][ba]) begin

        report_timing_violation(
          "tRP",
          timing_last_pre[bg][ba],
          command_cycle,
          `TRP
        );

        // PRE history is consumed by this ACT.
        timing_pre_valid[bg][ba] = 1'b0;

      end

      // tRRD_S / tRRD_L: ACT to ACT
      if (timing_prev_act_valid && !((timing_prev_act_bg == bg) && (timing_prev_act_ba == ba))) begin

        if (timing_prev_act_bg == bg) begin

          report_timing_violation(
            "tRRD_L",
            timing_prev_act_cycle,
            command_cycle,
            `TRRD_L
          );

        end
        else begin

          report_timing_violation(
            "tRRD_S",
            timing_prev_act_cycle,
            command_cycle,
            `TRRD_S
          );

        end

      end

      // tFAW: Maximum four ACT commands in the rolling window
      while ((timing_act_q.size() != 0) &&
        (command_cycle >= timing_act_q[0]) &&
        ((command_cycle - timing_act_q[0]) >= `TFAW)) begin

        void'(timing_act_q.pop_front());

      end

      if (timing_act_q.size() >= 4) begin

        report_timing_violation(
          "tFAW",
          timing_act_q[0],
          command_cycle,
          `TFAW
        );

      end

      timing_act_q.push_back(command_cycle);

      // Update ACT history
      timing_last_act[bg][ba] = command_cycle;
      timing_act_valid[bg][ba] = 1;

      timing_prev_act_cycle = command_cycle;
      timing_prev_act_bg    = bg;
      timing_prev_act_ba    = ba;
      timing_prev_act_valid = 1;

    end

    //==========================================================================
    // PRECHARGE
    //==========================================================================

    else if (cmd == "PRE") begin

      // tRAS, tWR and tRTP apply when the bank was active.
      if (bank_was_active) begin

        // tRAS: ACT to PRE, same bank
        if (timing_act_valid[bg][ba]) begin

          report_timing_violation(
            "tRAS",
            timing_last_act[bg][ba],
            command_cycle,
            `TRAS
          );

        end

        // tWR: WRITE to PRE, same bank
        if (timing_write_valid[bg][ba]) begin

          report_timing_violation(
            "tWR",
            timing_last_write[bg][ba],
            command_cycle,
            `TWR
          );

        end

        // tRTP: READ to PRE, same bank
        if (timing_read_valid[bg][ba]) begin

          report_timing_violation(
            "tRTP",
            timing_last_read[bg][ba],
            command_cycle,
            `TRTP
          );

        end

        // Update PRE history only for an active bank.
        timing_last_pre[bg][ba] = command_cycle;
        timing_pre_valid[bg][ba] = 1'b1;

        // Clear old READ/WRITE history after closing the bank.
        timing_read_valid[bg][ba]  = 1'b0;
        timing_write_valid[bg][ba] = 1'b0;

      end

      // tPPD: PRE to PRE, global across all bank groups.
      // Execute only once for each decoded PRE command.
      if (check_pre_bg) begin

        if (timing_prev_pre_valid) begin

          report_timing_violation(
            "tPPD",
            timing_prev_pre_cycle,
            command_cycle,
            `TPPD
          );

        end

        timing_prev_pre_cycle = command_cycle;
        timing_prev_pre_valid = 1'b1;

      end
    end

    //==========================================================================
    // READ / READ_AP
    //==========================================================================

    else if ((cmd == "READ") || (cmd == "READ_AP")) begin

      // tRCD: ACT to READ, same bank
      if (bank_active[bg][ba] && timing_act_valid[bg][ba]) begin

        report_timing_violation(
          "tRCD",
          timing_last_act[bg][ba],
          command_cycle,
          `TRCD
        );

      end

      // READ to READ: BL32 uses 8 CK; other modes use existing timings
      if (timing_prev_read_valid) begin

        if (timing_prev_read_bg == bg) begin

          if (bl32_mode) begin

            report_timing_violation(
              "BL32_READ_GAP",
              timing_prev_read_cycle,
              command_cycle,
              `BL32_SECOND_CMD
            );

          end
          else begin

            report_timing_violation(
              "tCCD_L",
              timing_prev_read_cycle,
              command_cycle,
              `TCCD_L
            );

          end

        end
        else begin

          report_timing_violation(
            "tCCD_S",
            timing_prev_read_cycle,
            command_cycle,
            `TCCD_S
          );

        end

      end

      // WRITE to READ timing
      if ((cmd == "READ_AP") && timing_write_valid[bg][ba]) begin

        report_timing_violation(
          "tWTRA",
          timing_last_write[bg][ba],
          command_cycle,
          `TWTRA
        );

      end
      else if (timing_prev_write_valid) begin

        if (timing_prev_write_bg == bg) begin

          report_timing_violation(
            "tWTR_L",
            timing_prev_write_cycle,
            command_cycle,
            `TWTR_L
          );

        end
        else begin

          report_timing_violation(
            "tWTR_S",
            timing_prev_write_cycle,
            command_cycle,
            `TWTR_S
          );

        end

      end

      // Update READ history
      timing_last_read[bg][ba] = command_cycle;
      timing_read_valid[bg][ba] = 1'b1;

      timing_prev_read_cycle = command_cycle;
      timing_prev_read_bg    = bg;
      timing_prev_read_valid = 1'b1;

    end

    //==========================================================================
    // WRITE
    //==========================================================================

    else if (cmd == "WRITE") begin

      // tRCD: ACT to WRITE, same bank
      if (bank_active[bg][ba] && timing_act_valid[bg][ba]) begin

        report_timing_violation(
          "tRCD",
          timing_last_act[bg][ba],
          command_cycle,
          `TRCD
        );

      end

      // WRITE to WRITE: BL32 uses 8 CK; other modes use existing timings
      if (timing_prev_write_valid) begin

        if (timing_prev_write_bg == bg) begin

          if (bl32_mode) begin

            report_timing_violation(
              "BL32_WRITE_GAP",
              timing_prev_write_cycle,
              command_cycle,
              `BL32_SECOND_CMD
            );

          end
          else begin

            report_timing_violation(
              "tCCD_L_WR",
              timing_prev_write_cycle,
              command_cycle,
              `TCCD_L_WR
            );

          end

        end
        else begin

          report_timing_violation(
            "tCCD_S",
            timing_prev_write_cycle,
            command_cycle,
            `TCCD_S
          );

        end

      end

      // tRTW: READ to WRITE
      if (timing_prev_read_valid) begin

        report_timing_violation(
          "tRTW",
          timing_prev_read_cycle,
          command_cycle,
          `TRTW
        );

      end

      // Update WRITE history
      timing_last_write[bg][ba] = command_cycle;
      timing_write_valid[bg][ba] = 1'b1;

      timing_prev_write_cycle = command_cycle;
      timing_prev_write_bg    = bg;
      timing_prev_write_valid = 1'b1;

    end
  endtask

  // Count CK cycles independently of command/data capture.

  //==============================================================================
  // CLOCK AND COMMAND MONITORING
  //==============================================================================
  task count_ck_cycles();

    forever begin

      @(vif.ddr5_mon_cb_t);

      ck_cycle_count <= ck_cycle_count + 1;

    end

  endtask

  task monitor_commands();

    forever begin

      sample_command();

    end

  endtask

  task publish_transactions();

    ddr5_seq_item item;
    int burst_limit;
    int display_index;

    forever begin

      wait (mon_txn_q.size() > 0);

      mon_q_sem.get(1);
      item = mon_txn_q[0];
      mon_q_sem.put(1);

      wait (item.data_capture_done == 1'b1);

      mon_q_sem.get(1);

      if ((mon_txn_q.size() > 0) &&
        (mon_txn_q[0] == item)) begin
        mon_txn_q.pop_front();
      end

      mon_q_sem.put(1);

      `uvm_info("MON_TO_SB",
        $sformatf(
          "SENDING TO SCOREBOARD: CMD=%s BG=%0d BA=%0d ROW=%0d COL=%0d",
          item.cmd.name(), item.bg, item.ba, item.row, item.col),
        UVM_LOW)

      if (item.cmd inside {READ, READ_AP, WRITE, WRITE_AP}) begin

        if ((item.bl == BL32) ||
          ((item.bl == BL32_OTF) && (item.ca5 == 1'b0)))
        burst_limit = 32;

        else if ((item.bl == BC8_OTF) && (item.ca5 == 1'b0))
        burst_limit = 8;

        else
        burst_limit = 16;

        if (item.crc_en && (item.bl == BL16))
        burst_limit = 18;

        for (int i = 0; i < burst_limit; i++) begin

          display_index = i;

          if ((item.bl == BL32_OTF) && (item.ca5 == 1'b1) && item.bl32_upper_half)
          display_index = i + 16;

          if ((item.bl == BC8_OTF) && (item.ca5 == 1'b0) && item.bc8_upper_half)

          display_index = i + 8;

          `uvm_info("MON_TO_SB",
            $sformatf(
              "%s DATA[%0d] | BG=%0d BA=%0d ROW=%0d COL=%0d | DQ=%0h",
              item.cmd.name(),
              display_index,
              item.bg,
              item.ba,
              item.row,
              (item.col + display_index),
              item.dq_burst[display_index]
            ),
            UVM_LOW)
        end
      end

      ddr5_ap.write(item);

    end

  endtask

  task enqueue_transaction(ddr5_seq_item item);

    mon_q_sem.get(1);

    mon_txn_q.push_back(item);

    mon_q_sem.put(1);

  endtask

  task handle_reset();

    `uvm_info("DDR5_MON", "STABLE-POWER RESET DETECTED - CLEARING MONITOR STATE", UVM_LOW)

    for (int bg = 0; bg < (1<<`BG_WIDTH); bg++) begin

      for (int ba = 0; ba < (1<<`BA_WIDTH); ba++) begin

        active_row[bg][ba] = '0;

        bank_active[bg][ba] = 1'b0;

      end

    end

    current_rd_preamble = 3'b000;

    current_wr_preamble = 2'b01;

    current_crc_en       = 1'b0;

    have_prev_write = 1'b0;

    prev_write_cycle = 0;

    prev_write_bg = '0;

    prev_write_bl16 = 1'b0;

    clear_timing_history();

    powerdown_active = 1'b0;

    ck_cycle_count = 0;

    current_bl = BL16;

    bl32_pair_pending = 1'b0;

    bl32_first_data_done = 1'b0;

    bl32_wr_tr = null;

    bl32_first_bg  = '0;
    bl32_first_ba  = '0;
    bl32_first_row = '0;
    bl32_first_cycle = 0;

    bl32_rd_pair_pending = 1'b0;
    bl32_rd_first_data_done = 1'b0;
    bl32_rd_response_present = 1'b0;

    bl32_rd_tr = null;

    bl32_rd_first_bg = '0;
    bl32_rd_first_ba = '0;
    bl32_rd_first_row = '0;
    bl32_rd_first_cycle = 0;

    `uvm_info("DDR5_MON", "MONITOR BANK STATE CLEARED AFTER RESET", UVM_LOW)

  endtask

  task monitor_reset();

    ddr5_seq_item reset_tr;

    forever begin

      // RESET_n is asynchronous

      @(negedge vif.reset_n);

      `uvm_info("DDR5_MON",

        "STABLE-POWER RESET DETECTED - RESET_n LOW",

        UVM_LOW)

      // Clear monitor internal state

      handle_reset();

      reset_tr = ddr5_seq_item::type_id::create("reset_tr", this);

      reset_tr.reset_n = 1'b0;

      ddr5_ap.write(reset_tr);

      `uvm_info("DDR5_MON", "RESET TRANSACTION SENT TO SCOREBOARD", UVM_LOW)

      // Wait for reset release

      @(posedge vif.reset_n);

      `uvm_info("DDR5_MON", "STABLE-POWER RESET RELEASED - RESET_n HIGH", UVM_LOW)

    end

  endtask

  // Sample Command

  task sample_command();

    bit [13:0] ca1;
    bit [13:0] ca2;

    longint unsigned command_cycle;

    bit command_start_allowed = 1'b0;

    forever begin

      @(vif.ddr5_mon_cb_t);

      if (vif.ddr5_mon_cb_t.reset_n !== 1'b1) begin

        command_start_allowed = 1'b0;
        continue;

      end

      // CS_n HIGH indicates the bus is ready for a command.
      if (vif.ddr5_mon_cb_t.cs_n === 1'b1) begin

        command_start_allowed = 1'b1;
        continue;

      end

      if ((vif.ddr5_mon_cb_t.cs_n !== 1'b0) ||
        !command_start_allowed)
      continue;

      ca1 = vif.ddr5_mon_cb_t.ca;

      command_cycle = ck_cycle_count + 1;

      `uvm_info("DDR5_MON",
        $sformatf(
          "CA1 Captured=%014b CYCLE=%0d",
          ca1, command_cycle
        ),
        UVM_LOW)

      // PRECHARGE and POWER-DOWN commands are single-cycle commands.
      if ((ca1[4:0] == 5'b11011) ||
        ((ca1[4:0] == 5'b10111) && (ca1[11] == 1'b1)) ||
        ((ca1[4:0] == 5'b11111) && powerdown_active)) begin

        ca2 = '0;

        `uvm_info("DDR5_MON",
          $sformatf("SINGLE-CYCLE COMMAND DETECTED: CA1=%014b", ca1),
          UVM_LOW)

        decode_command(ca1, ca2, command_cycle);

        // Keep command_start_allowed set.
        // This permits another PRE on the next CK.

      end
      else begin

        // Existing two-phase command capture.
        command_start_allowed = 1'b0;

        @(vif.ddr5_mon_cb_t);

        if (vif.ddr5_mon_cb_t.reset_n !== 1'b1) begin

          command_start_allowed = 1'b0;
          continue;

        end

        ca2 = vif.ddr5_mon_cb_t.ca;

        decode_command(ca1, ca2, command_cycle);

        if (vif.ddr5_mon_cb_t.cs_n === 1'b1)
        command_start_allowed = 1'b1;

      end

    end

  endtask

  // Command Decoder

  task decode_command(

      input bit [13:0] ca1,

      input bit [13:0] ca2,

      input longint unsigned command_cycle

    );

    tr = ddr5_seq_item::type_id::create("tr", this);

    tr.reset_n = 1'b1;

    tr.cmd = DES;

    // POWER-DOWN ENTRY
    if ((ca1[4:0] == 5'b10111) &&
      (ca1[11] == 1'b1)) begin

      tr.cmd = PD_E;

    end

    // POWER-DOWN EXIT
    else if ((ca1[4:0] == 5'b11111) &&
      powerdown_active) begin

      tr.cmd = PD_X;

    end

    // PRECHARGE
    else if (ca1[4:0] == 5'b11011) begin

      tr.cmd = PRECHARGE;

    end

    //PRECHAGE ALL/PRECHARGE SAME BANK

    else if(ca1[5:0] == 6'b001011)begin

      tr.cmd = PRECHARGE_ALL;
    end
    // ACTIVATE

    else if ((ca1[13:11] == 3'b000) &&

      (ca1[1:0] == 2'b00)) begin

      tr.cmd = ACTIVATE;

    end

    else begin

      case (ca1[4:0])

        5'b00101: tr.cmd = MRW;

        5'b01101: begin

          if (ca2[10])

          tr.cmd = WRITE;

          else

          tr.cmd = WRITE_AP;

        end

        5'b11101: begin

          if (ca2[10])

          tr.cmd = READ;

          else

          tr.cmd = READ_AP;

        end

        5'b11111: tr.cmd = NOP;

        default: tr.cmd = DES;

      endcase

    end

    // A non-WRITE command interrupts the normal WRITE chain.

    if ((tr.cmd != WRITE) && (tr.cmd != NOP))

    have_prev_write = 1'b0;

    case (tr.cmd)

      NOP: begin

        `uvm_info("DDR5_MON", "NOP COMMAND DETECTED", UVM_LOW)

      end

      // MRW

      MRW: begin

        tr.mra       = ca1[12:5];

        tr.mr_opcode = ca2[7:0];

        `uvm_info("MON_MRW_CAPTURE",
          $sformatf("MRW CAPTURED: CA1=%014b CA2=%014b MRA=%0d OPCODE=%02h CYCLE=%0d",
            ca1, ca2, tr.mra, tr.mr_opcode, command_cycle),
          UVM_LOW)

        // tMRD: Minimum spacing between consecutive MRW commands
        if (timing_prev_mrw_valid) begin

          report_timing_violation(
            "tMRD",
            timing_prev_mrw_cycle,
            command_cycle,
            `TMRD
          );

        end

        // Update MRW history
        timing_prev_mrw_cycle = command_cycle;
        timing_prev_mrw_valid = 1'b1;

        if (tr.mra == 8'd0) begin

          case (tr.mr_opcode[1:0])

            2'b00 : current_bl = BL16;
            2'b01 : current_bl = BC8_OTF;
            2'b10 : current_bl = BL32;
            2'b11 : current_bl = BL32_OTF;

          endcase
        end

        if (tr.mra == 8'd8) begin

          current_rd_preamble = tr.mr_opcode[2:0];

          current_wr_preamble = tr.mr_opcode[4:3];

          `uvm_info("MON_MR8_DEBUG",$sformatf("MR8 opcode=%02h WR_PRE_BITS=%b WR_PRE=%0d", tr.mr_opcode, tr.mr_opcode[4:3], current_wr_preamble ),UVM_LOW)

        end

        if (tr.mra == 8'd50) begin

          current_crc_en = tr.mr_opcode[0];

          `uvm_info("MON_MR50",
            $sformatf("MR50 DETECTED: CRC_EN=%0b", current_crc_en),
            UVM_LOW)

        end

        `uvm_info("DDR5_MON",
          $sformatf("MRW : MRA=%0d DATA=%0d",
            tr.mra, tr.mr_opcode), UVM_LOW)

        ddr5_ap.write(tr);

      end

      // WRITE

      WRITE: begin

        monitor_write(ca1, ca2, 1'b0, command_cycle);

      end

      // WRITE_AP

      WRITE_AP: begin

        monitor_write(ca1, ca2, 1'b1, command_cycle);

      end

      // READ

      READ: begin

        monitor_read( ca1, ca2, 1'b0, command_cycle);

      end

      // READ_AP

      READ_AP: begin

        monitor_read(ca1, ca2, 1'b1, command_cycle);

      end

      // ACTIVATE

      ACTIVATE: begin

        tr.bg = ca1[10:8];

        tr.ba = ca1[7:6];

        tr.row[3:0] = ca1[5:2];

        tr.row[17:4] = ca2;

        check_timing("ACT", tr.bg, tr.ba, command_cycle);

        active_row[tr.bg][tr.ba] = tr.row;

        bank_active[tr.bg][tr.ba] = 1'b1;

        `uvm_info("MON_BANK_STATE",

          $sformatf("AFTER ACTIVATE: BG=%0d BA=%0d OPEN=%0b ROW=%0d",

            tr.bg, tr.ba,

            bank_active[tr.bg][tr.ba],

            active_row[tr.bg][tr.ba]),

          UVM_LOW)

        `uvm_info("DDR5_MON", $sformatf("ACTIVATE : BG=%0d BA=%0d ROW=%0d", tr.bg, tr.ba, tr.row), UVM_LOW)

        tr.data_capture_done = 1'b1;

        enqueue_transaction(tr);

      end

      PRECHARGE: begin

        monitor_precharge(tr, ca1, command_cycle);

      end

      PRECHARGE_ALL: begin

        monitor_precharge_all(command_cycle);

      end

      PRECHARGE_SB: begin

        monitor_precharge_sb(tr, ca1, command_cycle);

      end

      PD_E: begin

        monitor_powerdown_entry(tr);

      end

      PD_X: begin

        monitor_powerdown_exit(tr);

      end

      default: begin

        `uvm_warning("DDR5_MON", $sformatf("DES CMD : CA1=%014b CA2=%014b", ca1, ca2))

      end

    endcase

  endtask

  //------------------------------------------------------------------------------
  // POWER-DOWN ENTRY MONITOR
  //------------------------------------------------------------------------------

  task monitor_powerdown_entry(ref ddr5_seq_item tr);

    bit any_bank_active;

    any_bank_active = 1'b0;

    foreach (bank_active[bg, ba]) begin

      if (bank_active[bg][ba])
      any_bank_active = 1'b1;

    end

    if (powerdown_active) begin

      `uvm_error("DDR5_PD",
      "POWER-DOWN ENTRY DETECTED WHILE ALREADY IN POWER-DOWN")

    end
    else begin

      if (any_bank_active) begin

        `uvm_info("DDR5_PD",
          "ACTIVE POWER-DOWN ENTRY DETECTED",
          UVM_LOW)

      end
      else begin

        `uvm_info("DDR5_PD",
          "PRECHARGED POWER-DOWN ENTRY DETECTED",
          UVM_LOW)

      end

      powerdown_active = 1'b1;

    end

    tr.cmd = PD_E;
    tr.data_capture_done = 1'b1;

    enqueue_transaction(tr);

  endtask

  //------------------------------------------------------------------------------
  // POWER-DOWN EXIT MONITOR
  //------------------------------------------------------------------------------

  task monitor_powerdown_exit(ref ddr5_seq_item tr);

    if (!powerdown_active) begin

      `uvm_error("DDR5_PD",
      "POWER-DOWN EXIT DETECTED WITHOUT POWER-DOWN ENTRY")

    end
    else begin

      `uvm_info("DDR5_PD",
        "POWER-DOWN EXIT DETECTED",
        UVM_LOW)

      powerdown_active = 1'b0;

    end

    tr.cmd = PD_X;
    tr.data_capture_done = 1'b1;

    enqueue_transaction(tr);

  endtask

  // PRECHARGE: One bank in one bank group

  task monitor_precharge(

      ref ddr5_seq_item tr,

      input bit [13:0] ca,

      input longint unsigned command_cycle

    );

    tr.cmd = PRECHARGE;

    tr.ba = {ca[7], ca[6]};

    tr.bg = {ca[10], ca[9], ca[8]};

    check_timing("PRE", tr.bg, tr.ba, command_cycle, 1'b1, bank_active[tr.bg][tr.ba]);

    if (bank_active[tr.bg][tr.ba]) begin

      bank_active[tr.bg][tr.ba] = 1'b0;

      active_row[tr.bg][tr.ba] = '0;

    end

    else begin

      `uvm_warning("DDR5_MON",

        $sformatf("PRE on inactive bank: BG=%0d BA=%0d",

          tr.bg, tr.ba))

    end

    `uvm_info("DDR5_MON",

      $sformatf("PRE | BG=%0d BA=%0d", tr.bg, tr.ba),

      UVM_LOW)

    tr.data_capture_done = 1'b1;

    enqueue_transaction(tr);

  endtask

  // PRECHARGE ALL: All banks in all bank groups

  task monitor_precharge_all(input longint unsigned command_cycle);

    bit pre_checked_bg[8];

    tr.cmd = PRECHARGE_ALL;

    tr.bg  = '0;

    tr.ba  = '0;

    foreach (pre_checked_bg[bg])

    pre_checked_bg[bg] = 1'b0;

    foreach (bank_active[bg, ba]) begin

      check_timing(

        "PRE",

        bg,

        ba,

        command_cycle,

        ((bg == 0) && (ba == 0)),

        bank_active[bg][ba]

      );

      pre_checked_bg[bg] = 1'b1;

      if (bank_active[bg][ba]) begin

        bank_active[bg][ba] = 1'b0;

        active_row[bg][ba]  = '0;

      end

    end

    `uvm_info("DDR5_MON", "PRECHARGE ALL detected", UVM_LOW)

    tr.data_capture_done = 1'b1;

    enqueue_transaction(tr);

  endtask

  // PRECHARGE SAME BANK: Same bank number across BGs

  task monitor_precharge_sb(
      ref ddr5_seq_item tr,
      input bit [13:0] ca,
      input longint unsigned command_cycle
    );

    bit [1:0] target_ba;
    bit first_pre_check;

    target_ba = {ca[6], ca[7]};

    tr.cmd = PRECHARGE_SB;
    tr.bg  = '0;
    tr.ba  = target_ba;

    first_pre_check = 1'b1;

    foreach (bank_active[bg, ba]) begin

      if (ba == target_ba) begin

        check_timing(
          "PRE",
          bg,
          ba,
          command_cycle,
          first_pre_check,
          bank_active[bg][ba]
        );

        first_pre_check = 1'b0;

        if (bank_active[bg][ba]) begin

          bank_active[bg][ba] = 1'b0;
          active_row[bg][ba]  = '0;

        end

      end

    end

    `uvm_info(
      "DDR5_MON",
      $sformatf("PRECHARGE SAME BANK | BA=%0d", target_ba),
      UVM_LOW
    )

    tr.data_capture_done = 1'b1;
    enqueue_transaction(tr);

  endtask

  //==========================================================

  // Common WRITE / WRITE_AP Processing

  // Each write owns a separate transaction and data-capture thread.

  //==========================================================

  //==============================================================================
  // WRITE MONITORING AND DATA CAPTURE
  //==============================================================================
  task monitor_write(

      input bit [13:0] ca1,

      input bit [13:0] ca2,

      input bit auto_precharge,

      input longint unsigned command_cycle

    );

    ddr5_seq_item wr_tr;

    longint unsigned current_write_cycle;

    longint unsigned tccd_cycles;

    bit current_bl16;

    bit is_bl32;

    bit is_bl32_second;

    wr_tr = ddr5_seq_item::type_id::create("wr_tr", this);

    wr_tr.cmd = auto_precharge ? WRITE_AP : WRITE;

    wr_tr.reset_n = 1'b1;

    wr_tr.bg = ca1[10:8];

    wr_tr.ba = ca1[7:6];

    wr_tr.bl  = current_bl;

    wr_tr.ca5 = ca1[5];

    if (`DATA_WIDTH == 4)
    wr_tr.col = {ca2[8:1], 3'b000};

    else

    wr_tr.col = {ca2[7:1], 3'b000};

    wr_tr.bc8_upper_half = ((wr_tr.bl == BC8_OTF) &&
      (wr_tr.ca5 == 1'b0) &&
      (wr_tr.col[3] == 1'b1));

    wr_tr.bl32_upper_half = ((wr_tr.bl == BL32_OTF) && (wr_tr.ca5 == 1'b1) && (wr_tr.col[10] == 1'b1));

    if ((wr_tr.bl == BL32_OTF) && (wr_tr.ca5 == 1'b1))
    wr_tr.col[10] = 1'b0;

    is_bl32 = (`DATA_WIDTH == 4) && ((wr_tr.bl == BL32) || ((wr_tr.bl == BL32_OTF) && (wr_tr.ca5 == 1'b0)));

    check_timing("WRITE", wr_tr.bg, wr_tr.ba, command_cycle, 1'b1, 1'b1, is_bl32);

    is_bl32_second = 1'b0;

    wr_tr.bl32_second_write = 1'b0;

    wr_tr.wr_preamble = current_wr_preamble;

    wr_tr.crc_en = current_crc_en;

    `uvm_info("MON_CRC",
      $sformatf("WRITE CRC_EN=%0b", wr_tr.crc_en),
      UVM_LOW)
    if (is_bl32) begin

      if (!bl32_pair_pending) begin

        // First BL32 WRITE: C10 must be 0.
        if (wr_tr.col[10] !== 1'b0)
        `uvm_error("MON_BL32",
        "FIRST BL32 WRITE MUST HAVE C10=0")

        bl32_pair_pending = 1'b1;
        bl32_first_data_done = 1'b0;

        bl32_wr_tr = wr_tr;

        bl32_first_bg = wr_tr.bg;
        bl32_first_ba = wr_tr.ba;
        bl32_first_row = active_row[wr_tr.bg][wr_tr.ba];

        bl32_first_cycle = command_cycle;

        `uvm_info("MON_BL32",
          "FIRST BL32 WRITE DETECTED - C10=0",
          UVM_LOW)

      end
      else begin

        // Validate the second command BEFORE replacing wr_tr
        // with the saved first transaction.

        is_bl32_second = 1'b1;

        if (wr_tr.col[10] !== 1'b1)
        `uvm_error("MON_BL32",
        "SECOND BL32 WRITE MUST HAVE C10=1")

        if ((wr_tr.bg != bl32_first_bg) ||
          (wr_tr.ba != bl32_first_ba))
        `uvm_error("MON_BL32",
        "SECOND BL32 WRITE BG/BA DOES NOT MATCH FIRST WRITE")

        if (active_row[wr_tr.bg][wr_tr.ba] != bl32_first_row)
        `uvm_error("MON_BL32",
        "SECOND BL32 WRITE ROW DOES NOT MATCH FIRST WRITE")

        if ((command_cycle - bl32_first_cycle) != `BL32_SECOND_CMD)
        `uvm_error("MON_BL32",
          $sformatf("BL32 CMD SPACING=%0d EXPECTED=%0d",
            (command_cycle - bl32_first_cycle),
            `BL32_SECOND_CMD))

        // Reuse the first transaction so the scoreboard
        // receives one combined 32-beat transaction.
        wr_tr = bl32_wr_tr;

        wr_tr.bl32_second_write = 1'b1;

        bl32_pair_pending = 1'b0;

        `uvm_info("MON_BL32",
          "SECOND BL32 WRITE DETECTED - C10=1",
          UVM_LOW)

      end

    end

    `uvm_info("MON_BANK_STATE",

      $sformatf("BEFORE WRITE: BG=%0d BA=%0d OPEN=%0b", wr_tr.bg, wr_tr.ba, bank_active[wr_tr.bg][wr_tr.ba]),

      UVM_LOW)

    if (bank_active[wr_tr.bg][wr_tr.ba]) begin

      wr_tr.row = active_row[wr_tr.bg][wr_tr.ba];

    end

    else begin

      wr_tr.row = '0;

      `uvm_error("DDR5_MON", $sformatf("%s detected on inactive bank BG=%0d BA=%0d", auto_precharge ? "WRITE_AP" : "WRITE", wr_tr.bg, wr_tr.ba))

    end

    current_write_cycle = command_cycle;

    // Keep the existing driver's command encoding assumption.

    current_bl16 = (wr_tr.bl == BL16) || (((wr_tr.bl == BC8_OTF) || (wr_tr.bl == BL32_OTF)) && (wr_tr.ca5 == 1'b1));
    tccd_cycles = 0;

    wr_tr.seamless_write = 1'b0;

    wr_tr.observed_write_tccd = 0;

    if (!auto_precharge) begin

      if (have_prev_write) begin

        tccd_cycles = current_write_cycle - prev_write_cycle;

        if ((wr_tr.bg != prev_write_bg) &&

          prev_write_bl16 && current_bl16 &&

          (tccd_cycles == 8))

        wr_tr.seamless_write = 1'b1;

        if ((wr_tr.bg != prev_write_bg) &&

          prev_write_bl16 && current_bl16 &&

          (tccd_cycles >= 8) && (tccd_cycles <= 13))

        wr_tr.observed_write_tccd = int'(tccd_cycles);

      end

      have_prev_write = 1'b1;

      prev_write_bg = wr_tr.bg;

      prev_write_cycle = current_write_cycle;

      prev_write_bl16 = current_bl16;

    end

    else begin

      have_prev_write = 1'b0;

    end

    `uvm_info("MON_SEAMLESS",

      $sformatf("WRITE BG=%0d PREV_BG=%0d TCCD=%0d BL16=%0b SEAMLESS=%0b",

        wr_tr.bg, prev_write_bg, tccd_cycles, current_bl16,

        wr_tr.seamless_write), UVM_LOW)

    `uvm_info("DDR5_MON", $sformatf("%s : BG=%0d BA=%0d ROW=%0d COL=%0d WR_PRE=%0d", auto_precharge ? "WRITE_AP" : "WRITE", wr_tr.bg, wr_tr.ba, wr_tr.row, wr_tr.col, wr_tr.wr_preamble), UVM_LOW)

    // Preserve bank-state update at command decode, not after data capture.

    // This lets later commands be decoded while DQ capture is in progress.

    if (auto_precharge) begin

      bank_active[wr_tr.bg][wr_tr.ba] = 1'b0;

      active_row[wr_tr.bg][wr_tr.ba] = '0;

    end

    wr_tr.data_capture_done = 1'b0;

    if (!(is_bl32 && is_bl32_second))
    enqueue_transaction(wr_tr);

    fork

      begin : WRITE_CAPTURE_THREAD

        capture_write_and_send(
          wr_tr,
          is_bl32,
          is_bl32_second,
          command_cycle
        );

      end

      begin : TCWL_CHECK_THREAD

        // The second BL32 WRITE continues the existing burst.
        // It must not start a new TCWL check.

        if (!is_bl32_second)
        check_write_tcwl(command_cycle);

      end

    join_none

  endtask
  task automatic capture_write_and_send(
      ddr5_seq_item wr_tr,
      bit is_bl32,
      bit is_bl32_second,
      longint unsigned command_cycle
    );

    if (is_bl32_second) begin

      // Wait until the first 16 beats have been captured.
      wait (bl32_first_data_done);

      // Capture the second 16 beats into [16:31].
      sample_write_data(wr_tr, 1'b1, command_cycle);

      bl32_first_data_done = 1'b0;

      wr_tr.bl32_second_write = 1'b0;
      wr_tr.data_capture_done = 1'b1;

      `uvm_info("MON_BL32",
        "ALL 32 BL32 BEATS CAPTURED",
        UVM_LOW)

    end
    else begin

      // Capture the first 16 beats into [0:15].
      sample_write_data(wr_tr, 1'b0, command_cycle);

      if (is_bl32) begin

        // Keep the transaction incomplete until the second WRITE.
        bl32_first_data_done = 1'b1;

        `uvm_info("MON_BL32",
          "FIRST 16 BL32 BEATS CAPTURED",
          UVM_LOW)

      end
      else begin

        // Normal BL16, BC8 and single-WRITE BL32_OTF.
        wr_tr.data_capture_done = 1'b1;

      end

    end

  endtask

  // Common READ / READ_AP Processing
  task monitor_read(
      input bit [13:0] ca1,
      input bit [13:0] ca2,
      input bit        auto_precharge,
      input longint unsigned command_cycle
    );

    ddr5_seq_item rd_tr;

    bit is_bl32;
    bit is_bl32_second;

    rd_tr = ddr5_seq_item::type_id::create("rd_tr", this);

    rd_tr.reset_n = 1'b1;
    rd_tr.cmd = auto_precharge ? READ_AP : READ;

    rd_tr.bg = ca1[10:8];
    rd_tr.ba = ca1[7:6];

    rd_tr.bl  = current_bl;
    rd_tr.ca5 = ca1[5];

    if (`DATA_WIDTH == 4)
    rd_tr.col = {ca2[8:1], 3'b000};
    else
    rd_tr.col = {ca2[7:1], 3'b000};

    rd_tr.rd_preamble = current_rd_preamble;
    rd_tr.crc_en = current_crc_en;

    rd_tr.bc8_upper_half =
    ((rd_tr.bl == BC8_OTF) &&
      (rd_tr.ca5 == 1'b0) &&
      (rd_tr.col[3] == 1'b1));

    rd_tr.bl32_upper_half =
    ((rd_tr.bl == BL32_OTF) &&
      (rd_tr.ca5 == 1'b1) &&
      (rd_tr.col[10] == 1'b1));
    if ((rd_tr.bl == BL32_OTF) && (rd_tr.ca5 == 1'b1))
    rd_tr.col[10] = 1'b0;

    is_bl32 = (`DATA_WIDTH == 4) &&
    ((rd_tr.bl == BL32) ||
      ((rd_tr.bl == BL32_OTF) && (rd_tr.ca5 == 1'b0)));

    if (auto_precharge)
    check_timing("READ_AP", rd_tr.bg, rd_tr.ba,
      command_cycle, 1'b1, 1'b1, is_bl32);
    else
    check_timing("READ", rd_tr.bg, rd_tr.ba,
      command_cycle, 1'b1, 1'b1, is_bl32);

    is_bl32_second = 1'b0;

    `uvm_info("MON_CRC",
      $sformatf("READ CRC_EN=%0b", rd_tr.crc_en),
      UVM_LOW)

    // Capture the row associated with the READ.
    if (bank_active[rd_tr.bg][rd_tr.ba]) begin
      rd_tr.row = active_row[rd_tr.bg][rd_tr.ba];
    end
    else begin
      rd_tr.row = '0;

      `uvm_error("DDR5_MON",
        $sformatf("%s detected on inactive bank BG=%0d BA=%0d",
          auto_precharge ? "READ_AP" : "READ",
          rd_tr.bg, rd_tr.ba))
    end

    // BL32 / BL32 OTF two-READ pairing.
    if (is_bl32) begin

      if (!bl32_rd_pair_pending) begin

        // First READ must have C10=0.
        if (rd_tr.col[10] !== 1'b0)
        `uvm_error("MON_BL32_READ",
        "FIRST BL32 READ MUST HAVE C10=0")

        bl32_rd_pair_pending = 1'b1;
        bl32_rd_first_data_done = 1'b0;
        bl32_rd_response_present = 1'b0;

        bl32_rd_tr = rd_tr;

        bl32_rd_first_bg = rd_tr.bg;
        bl32_rd_first_ba = rd_tr.ba;
        bl32_rd_first_row = rd_tr.row;

        bl32_rd_first_cycle = command_cycle;

        `uvm_info("MON_BL32_READ",
          "FIRST BL32 READ DETECTED - C10=0",
          UVM_LOW)

      end
      else begin

        is_bl32_second = 1'b1;

        // Second READ must have C10=1.
        if (rd_tr.col[10] !== 1'b1)
        `uvm_error("MON_BL32_READ",
        "SECOND BL32 READ MUST HAVE C10=1")

        if ((rd_tr.bg != bl32_rd_first_bg) ||
          (rd_tr.ba != bl32_rd_first_ba))
        `uvm_error("MON_BL32_READ",
        "SECOND BL32 READ BG/BA DOES NOT MATCH FIRST READ")

        if (rd_tr.row != bl32_rd_first_row)
        `uvm_error("MON_BL32_READ",
        "SECOND BL32 READ ROW DOES NOT MATCH FIRST READ")

        if ((command_cycle - bl32_rd_first_cycle) != `BL32_SECOND_CMD)
        `uvm_error("MON_BL32_READ",
          $sformatf("BL32 READ CMD SPACING=%0d EXPECTED=%0d",
            (command_cycle - bl32_rd_first_cycle),
            `BL32_SECOND_CMD))

        // Reuse the first transaction.
        rd_tr = bl32_rd_tr;

        bl32_rd_pair_pending = 1'b0;

        `uvm_info("MON_BL32_READ",
          "SECOND BL32 READ DETECTED - C10=1",
          UVM_LOW)

      end
    end

    `uvm_info("DDR5_MON",
      $sformatf("%s COMMAND: BG=%0d BA=%0d ROW=%0d COL=%0d",
        auto_precharge ? "READ_AP" : "READ",
        rd_tr.bg, rd_tr.ba, rd_tr.row, rd_tr.col),
      UVM_LOW)

    rd_tr.data_capture_done = 1'b0;

    // Queue only the first BL32 READ.
    if (!(is_bl32 && is_bl32_second))
    enqueue_transaction(rd_tr);

    if (auto_precharge) begin
      bank_active[rd_tr.bg][rd_tr.ba] = 1'b0;
      active_row[rd_tr.bg][rd_tr.ba] = '0;
    end

    fork
      capture_read_and_send(rd_tr, is_bl32, is_bl32_second, command_cycle);
    join_none

  endtask

  task automatic capture_read_and_send(
      ddr5_seq_item rd_tr,
      bit is_bl32,
      bit is_bl32_second,
      longint unsigned command_cycle
    );

    if (is_bl32_second) begin

      // Wait until the first 16 beats are captured.
      wait (bl32_rd_first_data_done);

      // Capture second 16 beats into [16:31].
      sample_read_data(rd_tr, 1'b1, command_cycle);

      bl32_rd_first_data_done = 1'b0;
      bl32_rd_response_present = 1'b0;

      rd_tr.data_capture_done = 1'b1;

      `uvm_info("MON_BL32_READ",
        "ALL 32 BL32 READ BEATS CAPTURED",
        UVM_LOW)

    end
    else begin

      // Capture first 16 beats into [0:15].
      sample_read_data(rd_tr, 1'b0, command_cycle);

      if (is_bl32) begin

        // Keep transaction incomplete until second READ.
        bl32_rd_first_data_done = 1'b1;

        `uvm_info("MON_BL32_READ",
          "FIRST 16 BL32 READ BEATS CAPTURED",
          UVM_LOW)

      end
      else begin

        // BL16, BC8 OTF and single-command BL32 OTF.
        rd_tr.data_capture_done = 1'b1;

      end

    end

  endtask
  //==========================================================

  // Sample WRITE Data

  //==========================================================

  task sample_write_data(ddr5_seq_item tr, bit bl32_second_half, longint unsigned command_cycle);

    int preamble_tck;

    int preamble_samples;

    int preamble_wait_cycles;

    int dq_wait_cycles;

    int burst_limit;

    int capture_limit;

    int burst_start;

    if ((`DATA_WIDTH == 4) &&
      ((tr.bl == BL32) ||
        ((tr.bl == BL32_OTF) && (tr.ca5 == 1'b0))))

    burst_limit = 16;

    else if ((tr.bl == BC8_OTF) && (tr.ca5 == 1'b0))
    burst_limit = 8;

    else
    burst_limit = 16;

    // Select the destination indices.
    if (bl32_second_half)
    burst_start = 16;

    else if ((tr.bl == BL32_OTF) && (tr.ca5 == 1'b1) && tr.bl32_upper_half)
    burst_start = 16;

    else if ((tr.bl == BC8_OTF) && (tr.ca5 == 1'b0) && tr.bc8_upper_half)
    burst_start = 8;

    else
    burst_start = 0;

    `uvm_info("MON_BURST_DEBUG",
      $sformatf(
        "BL=%s CA5=%0b SECOND_HALF=%0b BURST_LIMIT=%0d BURST_START=%0d",
        tr.bl.name(), tr.ca5, bl32_second_half,
        burst_limit, burst_start),
      UVM_LOW)

    capture_limit = burst_limit;

    `uvm_info("MON_BURST_DEBUG",
      $sformatf("BURST SELECTION: BL=%s CA5=%0b BURST_LIMIT=%0d BURST_START=%0d CAPTURE_LIMIT=%0d CRC=%0b",
        tr.bl.name(),
        tr.ca5,
        burst_limit,
        burst_start,
        capture_limit,
        tr.crc_en),
      UVM_LOW)

    // CRC adds two UIs after a normal BL16 WRITE.
    if (tr.crc_en && (tr.bl == BL16))
    capture_limit = 18;

    case (tr.wr_preamble)

      WR_PRE_2TCK: preamble_tck = 2;

      WR_PRE_3TCK: preamble_tck = 3;

      WR_PRE_4TCK: preamble_tck = 4;

      default: begin

        preamble_tck = 2;

        `uvm_warning("DDR5_MON","Invalid WR preamble. Using 2TCK")

      end

    endcase

    preamble_samples = 2 * preamble_tck;

    case(tr.wr_preamble)

      WR_PRE_2TCK :
      preamble_wait_cycles = `TCWL - 2;

      WR_PRE_3TCK :
      preamble_wait_cycles = `TCWL - 3;

      WR_PRE_4TCK :
      preamble_wait_cycles = `TCWL - 4;

      default :
      preamble_wait_cycles = `TCWL - 2;

    endcase

    dq_wait_cycles = `TCWL;

    `uvm_info("WRITE_TIMING",$sformatf("WR_PRE=%0d PRE_WAIT=%0d DQ_WAIT=%0d DATA_WIDTH=%0d",preamble_tck,preamble_wait_cycles,dq_wait_cycles,`DATA_WIDTH),UVM_LOW)

    fork

      begin : PREAMBLE_THREAD

        if (bl32_second_half) begin
          `uvm_info("WR_PRE", "BL32 SECOND WRITE: SKIPPING PREAMBLE CAPTURE", UVM_LOW)
        end

        else if (tr.seamless_write) begin

          `uvm_info("WR_PRE",

            "SEAMLESS WRITE: SKIPPING INDEPENDENT PREAMBLE",

            UVM_LOW)

        end

        else begin

          repeat (preamble_wait_cycles)

          @(vif.ddr5_mon_cb_t);

          for (int i = 0; i < preamble_samples; i++) begin

            if ((i % 2) == 0) begin

              @(vif.ddr5_mon_pre_t_cb);

              if (`DATA_WIDTH == 16) begin

                tr.dqsl_t_preamble[i] = vif.ddr5_mon_pre_t_cb.dqsl_t;

                tr.dqsl_c_preamble[i] = vif.ddr5_mon_pre_t_cb.dqsl_c;

                tr.dqsu_t_preamble[i] = vif.ddr5_mon_pre_t_cb.dqsu_t;

                tr.dqsu_c_preamble[i] = vif.ddr5_mon_pre_t_cb.dqsu_c;

                `uvm_info("WR_PRE",$sformatf("PREAMBLE[%0d] T : DQSL_T=%0b DQSL_C=%0b DQSU_T=%0b DQSU_C=%0b",i,tr.dqsl_t_preamble[i],tr.dqsl_c_preamble[i],tr.dqsu_t_preamble[i],tr.dqsu_c_preamble[i]),UVM_LOW)

              end

              else begin

                tr.dqs_t_preamble[i] = vif.ddr5_mon_pre_t_cb.dqs_t;

                tr.dqs_c_preamble[i] = vif.ddr5_mon_pre_t_cb.dqs_c;

                `uvm_info("WR_PRE",$sformatf("PREAMBLE[%0d] T : DQS_T=%0b DQS_C=%0b",i,tr.dqs_t_preamble[i],tr.dqs_c_preamble[i]),UVM_LOW)

              end

            end

            else begin

              @(vif.ddr5_mon_pre_c_cb);

              if (`DATA_WIDTH == 16) begin

                tr.dqsl_t_preamble[i] = vif.ddr5_mon_pre_c_cb.dqsl_t;

                tr.dqsl_c_preamble[i] = vif.ddr5_mon_pre_c_cb.dqsl_c;

                tr.dqsu_t_preamble[i] = vif.ddr5_mon_pre_c_cb.dqsu_t;

                tr.dqsu_c_preamble[i] = vif.ddr5_mon_pre_c_cb.dqsu_c;

                `uvm_info("WR_PRE",$sformatf("PREAMBLE[%0d] C : DQSL_T=%0b DQSL_C=%0b DQSU_T=%0b DQSU_C=%0b",i,tr.dqsl_t_preamble[i],tr.dqsl_c_preamble[i],tr.dqsu_t_preamble[i],tr.dqsu_c_preamble[i]),UVM_LOW)

              end

              else begin

                tr.dqs_t_preamble[i] = vif.ddr5_mon_pre_c_cb.dqs_t;

                tr.dqs_c_preamble[i] = vif.ddr5_mon_pre_c_cb.dqs_c;

                `uvm_info("WR_PRE",$sformatf("PREAMBLE[%0d] C : DQS_T=%0b DQS_C=%0b",i,tr.dqs_t_preamble[i],tr.dqs_c_preamble[i]),UVM_LOW)

              end

            end

          end

          `uvm_info("WR_PRE","WRITE PREAMBLE COMPLETE",UVM_LOW)

        end // non-seamless preamble capture

      end

      begin : DQ_THREAD

        // The first WRITE waits for TCWL.
        // The second BL32 WRITE continues with the next data beats.
        if (!bl32_second_half) begin
          repeat (dq_wait_cycles)
          @(vif.ddr5_mon_cb_t);
        end
        else begin
          `uvm_info("MON_BL32",
            "SECOND HALF: NO ADDITIONAL TCWL WAIT",
            UVM_LOW)
        end

        `uvm_info("WRITE_DQ",
          "DQ MONITOR THREAD ACTIVE - FIRST DQ SAMPLE POINT REACHED",
          UVM_LOW)

        if (`DATA_WIDTH == 16) begin

          @(vif.ddr5_mon_dqsl_t_cb);

          tr.dq_burst[0] = vif.ddr5_mon_dqsl_t_cb.dq;

          tr.dqsl_t_burst[0] = vif.ddr5_mon_dqsl_t_cb.dqsl_t;

          tr.dqsl_c_burst[0] = vif.ddr5_mon_dqsl_t_cb.dqsl_c;

          tr.dqsu_t_burst[0] = vif.ddr5_mon_dqsl_t_cb.dqsu_t;

          tr.dqsu_c_burst[0] = vif.ddr5_mon_dqsl_t_cb.dqsu_c;

          tr.dml_burst[0] = vif.ddr5_mon_dqsl_t_cb.dml_n;

          tr.dmu_burst[0] = vif.ddr5_mon_dqsl_t_cb.dmu_n;

          `uvm_info("WRITE_DQ",$sformatf("WRITE[0] DQ=%04h DQSL_T=%0b DQSL_C=%0b DQSU_T=%0b DQSU_C=%0b DML_n=%0b DMU_n=%0b",tr.dq_burst[0],tr.dqsl_t_burst[0],tr.dqsl_c_burst[0],tr.dqsu_t_burst[0],tr.dqsu_c_burst[0],tr.dml_burst[0],tr.dmu_burst[0]),UVM_LOW)

          for (int i = 1; i < capture_limit; i++) begin

            int disp_indx;

            disp_indx = i;

            if ((tr.bl == BC8_OTF) && (tr.ca5 == 1'b0) && (tr.col[3] == 1'b1))
            disp_indx = i + 8;

            if ((i % 2) == 1) begin

              @(vif.ddr5_mon_dqsl_c_cb);

              tr.dq_burst[i] = vif.ddr5_mon_dqsl_c_cb.dq;

              tr.dqsl_t_burst[i] = vif.ddr5_mon_dqsl_c_cb.dqsl_t;

              tr.dqsl_c_burst[i] = vif.ddr5_mon_dqsl_c_cb.dqsl_c;

              tr.dqsu_t_burst[i] = vif.ddr5_mon_dqsl_c_cb.dqsu_t;

              tr.dqsu_c_burst[i] = vif.ddr5_mon_dqsl_c_cb.dqsu_c;

              tr.dml_burst[i] = vif.ddr5_mon_dqsl_c_cb.dml_n;

              tr.dmu_burst[i] = vif.ddr5_mon_dqsl_c_cb.dmu_n;

              `uvm_info("WRITE_DQ",$sformatf("WRITE[%0d] C | DQ=%04h | DQSL_T=%0b DQSL_C=%0b | DQSU_T=%0b DQSU_C=%0b | DML_n=%0b | DMU_n=%0b",disp_indx,tr.dq_burst[i],tr.dqsl_t_burst[i],tr.dqsl_c_burst[i],tr.dqsu_t_burst[i],tr.dqsu_c_burst[i],tr.dml_burst[i],tr.dmu_burst[i]),UVM_LOW)

            end

            else begin

              @(vif.ddr5_mon_dqsl_t_cb);

              tr.dq_burst[i] = vif.ddr5_mon_dqsl_t_cb.dq;

              tr.dqsl_t_burst[i] = vif.ddr5_mon_dqsl_t_cb.dqsl_t;

              tr.dqsl_c_burst[i] = vif.ddr5_mon_dqsl_t_cb.dqsl_c;

              tr.dqsu_t_burst[i] = vif.ddr5_mon_dqsl_t_cb.dqsu_t;

              tr.dqsu_c_burst[i] = vif.ddr5_mon_dqsl_t_cb.dqsu_c;

              tr.dml_burst[i] = vif.ddr5_mon_dqsl_t_cb.dml_n;

              tr.dmu_burst[i] = vif.ddr5_mon_dqsl_t_cb.dmu_n;

              `uvm_info("WRITE_DQ",$sformatf("WRITE[%0d] T | DQ=%04h | DQSL_T=%0b DQSL_C=%0b | DQSU_T=%0b DQSU_C=%0b | DML_n=%0b | DMU_n=%0b",disp_indx,tr.dq_burst[i],tr.dqsl_t_burst[i],tr.dqsl_c_burst[i],tr.dqsu_t_burst[i],tr.dqsu_c_burst[i],tr.dml_burst[i],tr.dmu_burst[i]),UVM_LOW)

            end

            if (tr.crc_en && (tr.bl == BL16)) begin
              if (i == 16) begin
                tr.crc_dq_17 = tr.dq_burst[i];
                `uvm_info("MON_WRITE_CRC",
                  $sformatf("WRITE CRC UI17 = %0h", tr.crc_dq_17), UVM_LOW)
              end

              else if (i == 17) begin
                tr.crc_dq_18 = tr.dq_burst[i];

                `uvm_info("MON_WRITE_CRC",
                  $sformatf("WRITE CRC UI18 = %0h", tr.crc_dq_18), UVM_LOW)
              end
            end

          end
        end

        else begin

          @(vif.ddr5_mon_dqs_t_cb);

          tr.dq_burst[burst_start] = vif.ddr5_mon_dqs_t_cb.dq;

          tr.dqs_t_burst[burst_start] = vif.ddr5_mon_dqs_t_cb.dqs_t;

          tr.dqs_c_burst[burst_start] = vif.ddr5_mon_dqs_t_cb.dqs_c;

          `uvm_info("WRITE_DQ",
            $sformatf(
              "WRITE[%0d] T | DQ=%02h DQS_T=%0b DQS_C=%0b DM_n=%0b",
              burst_start,
              tr.dq_burst[burst_start],
              tr.dqs_t_burst[burst_start],
              tr.dqs_c_burst[burst_start],
              tr.dm_burst[burst_start]),
            UVM_LOW)

          if (`DATA_WIDTH == 8) begin

            tr.dm_burst[burst_start] = vif.ddr5_mon_dqs_t_cb.dm_n;

            `uvm_info("WRITE_DQ",$sformatf("WRITE[%0d] DQ=%02h DQS_T=%0b DQS_C=%0b DM_n=%0b",burst_start, tr.dq_burst[burst_start],tr.dqs_t_burst[burst_start],tr.dqs_c_burst[burst_start],tr.dm_burst[burst_start]),UVM_LOW)

          end

          else begin

            `uvm_info("WRITE_DQ",$sformatf("WRITE[%0d] DQ=%01h DQS_T=%0b DQS_C=%0b x4 | DM NOT SUPPORTED",burst_start, tr.dq_burst[burst_start],tr.dqs_t_burst[burst_start],tr.dqs_c_burst[burst_start]),UVM_LOW)

          end

          for (int i = 1; i < capture_limit; i++) begin

            int data_index;

            data_index = burst_start + i;

            if ((i % 2) == 1) begin

              @(vif.ddr5_mon_dqs_c_cb);

              tr.dq_burst[data_index] = vif.ddr5_mon_dqs_c_cb.dq;
              tr.dqs_t_burst[data_index] = vif.ddr5_mon_dqs_c_cb.dqs_t;
              tr.dqs_c_burst[data_index] = vif.ddr5_mon_dqs_c_cb.dqs_c;

              if (`DATA_WIDTH == 8) begin
                tr.dm_burst[data_index] = vif.ddr5_mon_dqs_c_cb.dm_n;

                `uvm_info("WRITE_DQ",
                  $sformatf("WRITE[%0d] C | DQ=%02h | DQS_T=%0b DQS_C=%0b | DM_n=%0b",
                    data_index, tr.dq_burst[data_index], tr.dqs_t_burst[data_index],
                    tr.dqs_c_burst[data_index], tr.dm_burst[data_index]), UVM_LOW)
              end
              else begin
                `uvm_info("WRITE_DQ",
                  $sformatf("WRITE[%0d] C | DQ=%01h | DQS_T=%0b DQS_C=%0b | x4",
                    data_index, tr.dq_burst[data_index], tr.dqs_t_burst[data_index],
                    tr.dqs_c_burst[data_index]), UVM_LOW)
              end

            end
            else begin

              @(vif.ddr5_mon_dqs_t_cb);

              tr.dq_burst[data_index] = vif.ddr5_mon_dqs_t_cb.dq;
              tr.dqs_t_burst[data_index] = vif.ddr5_mon_dqs_t_cb.dqs_t;
              tr.dqs_c_burst[data_index] = vif.ddr5_mon_dqs_t_cb.dqs_c;

              if (`DATA_WIDTH == 8) begin
                tr.dm_burst[data_index] = vif.ddr5_mon_dqs_t_cb.dm_n;

                `uvm_info("WRITE_DQ",
                  $sformatf("WRITE[%0d] T | DQ=%02h | DQS_T=%0b DQS_C=%0b | DM_n=%0b",
                    data_index, tr.dq_burst[data_index], tr.dqs_t_burst[data_index],
                    tr.dqs_c_burst[data_index], tr.dm_burst[data_index]), UVM_LOW)
              end
              else begin
                `uvm_info("WRITE_DQ",
                  $sformatf("WRITE[%0d] T | DQ=%01h | DQS_T=%0b DQS_C=%0b | x4",
                    data_index, tr.dq_burst[data_index], tr.dqs_t_burst[data_index],
                    tr.dqs_c_burst[data_index]), UVM_LOW)
              end

            end // DQS T/C sampling

            // CRC capture after DQ sampling
            if (tr.crc_en && (tr.bl == BL16)) begin

              if (i == 16) begin
                tr.crc_dq_17 = tr.dq_burst[i];

                `uvm_info("MON_WRITE_CRC",
                  $sformatf("WRITE CRC UI17 LOW = %02h",
                    tr.crc_dq_17), UVM_LOW)
              end
              else if (i == 17) begin
                tr.crc_dq_18 = tr.dq_burst[i];

                `uvm_info("MON_WRITE_CRC",
                  $sformatf("WRITE CRC UI18 HIGH = %02h",
                    tr.crc_dq_18), UVM_LOW)
              end

            end
          end
        end
      end

    join

    `uvm_info("WRITE_DQ",
      $sformatf("WRITE DQ BEATS CAPTURE COMPLETE: START=%0d BEATS=%0d",burst_start, capture_limit), UVM_LOW)
  endtask

  // Get READ Preamble Information

  //==============================================================================
  // READ PREAMBLE DECODE
  //==============================================================================
  function void get_rd_preamble_info();

    rd_preamble_tck = 0;

    rd_preamble_samples = 0;

    case (current_rd_preamble)

      3'b000: rd_preamble_tck = 1;

      3'b001: rd_preamble_tck = 2;

      3'b010: rd_preamble_tck = 2;

      3'b011: rd_preamble_tck = 3;

      3'b100: rd_preamble_tck = 4;

      default: begin

        `uvm_warning("DDR5_MON", $sformatf("Unsupported RD preamble mode=%b", current_rd_preamble))

        rd_preamble_tck = 0;

      end

    endcase

    rd_preamble_samples = 2 * rd_preamble_tck;

  endfunction

  // Sample READ Preamble + BL16 Data

  //==============================================================================
  // READ DQ/DQS DATA SAMPLING
  //==============================================================================
  task sample_read_data(ddr5_seq_item tr, bit bl32_second_half, longint unsigned command_cycle);

    int wait_cycles;

    bit read_response_present;

    int burst_limit;

    int burst_start;

    int capture_limit;

    bit is_bl32;

    is_bl32 = (`DATA_WIDTH == 4) &&
    ((tr.bl == BL32) ||
      ((tr.bl == BL32_OTF) && (tr.ca5 == 1'b0)));

    // Select the number of beats for this READ command.
    if ((`DATA_WIDTH == 4) &&
      ((tr.bl == BL32) ||
        ((tr.bl == BL32_OTF) && (tr.ca5 == 1'b0))))
    burst_limit = 16;

    else if ((tr.bl == BC8_OTF) && (tr.ca5 == 1'b0))
    burst_limit = 8;

    else
    burst_limit = 16;

    // Select where the captured data is stored.
    if (bl32_second_half)
    burst_start = 16;

    else if((tr.bl == BL32_OTF) && (tr.ca5 == 1'b1) && tr.bl32_upper_half)
    burst_start = 16;

    else if ((tr.bl == BC8_OTF) && (tr.ca5 == 1'b0) && tr.bc8_upper_half)
    burst_start = 8;

    else
    burst_start = 0;

    capture_limit = burst_limit;

    if (tr.crc_en && (tr.bl == BL16))
    capture_limit = 18;


    // ---------------------------------------------------------
    // READ PREAMBLE AND RESPONSE DETECTION
    // BL32 second half reuses first-half response detection.
    // ---------------------------------------------------------

    if (bl32_second_half) begin

      // First half has already detected the READ response.
      // Do not wait for TCL again.
      // Do not detect another READ preamble.

      read_response_present = bl32_rd_response_present;

      `uvm_info("MON_BL32_READ",
        $sformatf("SECOND HALF: REUSING FIRST HALF RESPONSE=%0b",
          read_response_present),
        UVM_LOW)

    end
    else begin

      get_rd_preamble_info();

      `uvm_info("READ_DEBUG",
        $sformatf("READ PREAMBLE MODE=%b PREAMBLE=%0d tCK TCL=%0d DATA_WIDTH=%0d",
          current_rd_preamble, rd_preamble_tck, `TCL, `DATA_WIDTH),
        UVM_LOW)

      wait_cycles = `TCL - rd_preamble_tck;

      if (wait_cycles < 0) begin

        `uvm_error("DDR5_MON",
          $sformatf("Invalid timing: TCL=%0d PREAMBLE=%0d",
            `TCL, rd_preamble_tck))

        return;

      end

      repeat (wait_cycles)
      @(vif.ddr5_mon_cb_t);

      // Capture READ preamble.
      for (int i = 0; i < rd_preamble_samples; i++) begin

        if ((i % 2) == 0) begin

          @(vif.ddr5_mon_cb_t);

          if (`DATA_WIDTH == 16) begin

            tr.dqsl_t_preamble[i] = vif.ddr5_mon_cb_t.dqsl_t;
            tr.dqsl_c_preamble[i] = vif.ddr5_mon_cb_t.dqsl_c;
            tr.dqsu_t_preamble[i] = vif.ddr5_mon_cb_t.dqsu_t;
            tr.dqsu_c_preamble[i] = vif.ddr5_mon_cb_t.dqsu_c;

            `uvm_info("DDR5_MON_RD_PRE",
              $sformatf("PREAMBLE[%0d] T : DQSL_T=%b DQSL_C=%b DQSU_T=%b DQSU_C=%b",
                i, tr.dqsl_t_preamble[i], tr.dqsl_c_preamble[i],
                tr.dqsu_t_preamble[i], tr.dqsu_c_preamble[i]),
              UVM_LOW)

          end
          else begin

            tr.dqs_t_preamble[i] = vif.ddr5_mon_cb_t.dqs_t;
            tr.dqs_c_preamble[i] = vif.ddr5_mon_cb_t.dqs_c;

            `uvm_info("DDR5_MON_RD_PRE",
              $sformatf("PREAMBLE[%0d] T : DQS_T=%b DQS_C=%b",
                i, tr.dqs_t_preamble[i], tr.dqs_c_preamble[i]),
              UVM_LOW)

          end

        end
        else begin

          @(vif.ddr5_mon_cb_c);

          if (`DATA_WIDTH == 16) begin

            tr.dqsl_t_preamble[i] = vif.ddr5_mon_cb_c.dqsl_t;
            tr.dqsl_c_preamble[i] = vif.ddr5_mon_cb_c.dqsl_c;
            tr.dqsu_t_preamble[i] = vif.ddr5_mon_cb_c.dqsu_t;
            tr.dqsu_c_preamble[i] = vif.ddr5_mon_cb_c.dqsu_c;

            `uvm_info("DDR5_MON_RD_PRE",
              $sformatf("PREAMBLE[%0d] C : DQSL_T=%b DQSL_C=%b DQSU_T=%b DQSU_C=%b",
                i, tr.dqsl_t_preamble[i], tr.dqsl_c_preamble[i],
                tr.dqsu_t_preamble[i], tr.dqsu_c_preamble[i]),
              UVM_LOW)

          end
          else begin

            tr.dqs_t_preamble[i] = vif.ddr5_mon_cb_c.dqs_t;
            tr.dqs_c_preamble[i] = vif.ddr5_mon_cb_c.dqs_c;

            `uvm_info("DDR5_MON_RD_PRE",
              $sformatf("PREAMBLE[%0d] C : DQS_T=%b DQS_C=%b",
                i, tr.dqs_t_preamble[i], tr.dqs_c_preamble[i]),
              UVM_LOW)

          end

        end

      end

      // Check whether the READ response is present.
      read_response_present = 1'b1;

      if (`DATA_WIDTH == 16) begin

        for (int i = 0; i < rd_preamble_samples; i++) begin

          if ((tr.dqsl_t_preamble[i] !== 1'b0 && tr.dqsl_t_preamble[i] !== 1'b1) ||
            (tr.dqsl_c_preamble[i] !== 1'b0 && tr.dqsl_c_preamble[i] !== 1'b1) ||
            (tr.dqsu_t_preamble[i] !== 1'b0 && tr.dqsu_t_preamble[i] !== 1'b1) ||
            (tr.dqsu_c_preamble[i] !== 1'b0 && tr.dqsu_c_preamble[i] !== 1'b1)) begin

            read_response_present = 1'b0;
            break;

          end

        end

      end
      else begin

        for (int i = 0; i < rd_preamble_samples; i++) begin

          if ((tr.dqs_t_preamble[i] !== 1'b0 && tr.dqs_t_preamble[i] !== 1'b1) ||
            (tr.dqs_c_preamble[i] !== 1'b0 && tr.dqs_c_preamble[i] !== 1'b1)) begin

            read_response_present = 1'b0;
            break;

          end

        end

      end

      // Save the response result for the BL32 second half.
      if (is_bl32)
      bl32_rd_response_present = read_response_present;

    end

    if (!read_response_present) begin

      `uvm_info("DDR5_MON","NO READ DATA STROBE DETECTED - FILLING ALL 16 READ BEATS WITH X",UVM_LOW)

      for (int i = 0; i < capture_limit; i++) begin

        int data_index;

        data_index = burst_start + i;

        tr.dq_burst[data_index] = 'x;

        tr.dqs_t_burst[data_index] = 1'bx;

        tr.dqs_c_burst[data_index] = 1'bx;

        tr.dqsl_t_burst[data_index] = 1'bx;

        tr.dqsl_c_burst[data_index] = 1'bx;

        tr.dqsu_t_burst[data_index] = 1'bx;

        tr.dqsu_c_burst[data_index] = 1'bx;

        tr.dml_burst[data_index] = 1'bx;

        tr.dmu_burst[data_index] = 1'bx;

        tr.dm_burst[data_index] = 1'bx;

        `uvm_info("DDR5_MON",$sformatf("READ[%0d] NO RESPONSE -> DQ=X",data_index),UVM_LOW)

        // Mark CRC beats invalid when READ response is missing.
        if (tr.crc_en && (tr.bl == BL16)) begin

          tr.crc_dq_17 = 'x;
          tr.crc_dq_18 = 'x;

          `uvm_info("MON_READ_CRC",
            "NO READ RESPONSE: CRC UI17=X UI18=X",
            UVM_LOW)

        end

      end

    end

    else begin

      `uvm_info("DDR5_MON","READ DATA STROBE DETECTED - STARTING BL16 DATA SAMPLING",UVM_LOW)

      if (`DATA_WIDTH == 16) begin

        for (int i = 0; i < capture_limit; i++) begin

          int data_index;

          data_index = i;

          if ((i % 2) == 0) begin

            @(vif.ddr5_mon_dqsl_t_cb);

            if ((i==0) && !bl32_second_half)
            check_data_latency("TCL", command_cycle, `TCL);

            tr.dq_burst[data_index] = vif.ddr5_mon_dqsl_t_cb.dq;

            tr.dqsl_t_burst[data_index] = vif.ddr5_mon_dqsl_t_cb.dqsl_t;

            tr.dqsl_c_burst[data_index] = vif.ddr5_mon_dqsl_t_cb.dqsl_c;

            tr.dqsu_t_burst[data_index] = vif.ddr5_mon_dqsl_t_cb.dqsu_t;

            tr.dqsu_c_burst[data_index] = vif.ddr5_mon_dqsl_t_cb.dqsu_c;

            tr.dml_burst[data_index] = vif.ddr5_mon_dqsl_t_cb.dml_n;

            tr.dmu_burst[data_index] = vif.ddr5_mon_dqsl_t_cb.dmu_n;

          end

          else begin

            @(vif.ddr5_mon_dqsl_c_cb);

            tr.dq_burst[data_index] = vif.ddr5_mon_dqsl_c_cb.dq;

            tr.dqsl_t_burst[data_index] = vif.ddr5_mon_dqsl_c_cb.dqsl_t;

            tr.dqsl_c_burst[data_index] = vif.ddr5_mon_dqsl_c_cb.dqsl_c;

            tr.dqsu_t_burst[data_index] = vif.ddr5_mon_dqsl_c_cb.dqsu_t;

            tr.dqsu_c_burst[data_index] = vif.ddr5_mon_dqsl_c_cb.dqsu_c;

            tr.dml_burst[data_index] = vif.ddr5_mon_dqsl_c_cb.dml_n;

            tr.dmu_burst[data_index] = vif.ddr5_mon_dqsl_c_cb.dmu_n;

          end

          `uvm_info("DDR5_MON_READ_DQ",$sformatf("READ[%0d] DQ=%04h DQSL_T=%b DQSL_C=%b DQSU_T=%b DQSU_C=%b DML_n=%b DMU_n=%b",data_index,tr.dq_burst[data_index],tr.dqsl_t_burst[data_index],tr.dqsl_c_burst[data_index],tr.dqsu_t_burst[data_index],tr.dqsu_c_burst[data_index],tr.dml_burst[data_index],tr.dmu_burst[data_index]),UVM_LOW)

          if (tr.crc_en && (tr.bl == BL16)) begin
            if (i == 16) begin
              tr.crc_dq_17 = tr.dq_burst[i];

              `uvm_info("MON_READ_CRC",
                $sformatf("READ CRC UI17 = %0h", tr.crc_dq_17), UVM_LOW)
            end
            else if (i == 17) begin
              tr.crc_dq_18 = tr.dq_burst[i];

              `uvm_info("MON_READ_CRC",
                $sformatf("READ CRC UI18 = %0h", tr.crc_dq_18), UVM_LOW)
            end
          end

        end

      end

      else begin

        for (int i = 0; i < capture_limit; i++) begin

          int data_index;

          data_index = burst_start + i;

          if ((i % 2) == 0) begin

            @(vif.ddr5_mon_dqs_t_cb);

            if ((i==0) && !bl32_second_half)
            check_data_latency("TCL", command_cycle, `TCL);

            tr.dq_burst[data_index] = vif.ddr5_mon_dqs_t_cb.dq;

            tr.dqs_t_burst[data_index] = vif.ddr5_mon_dqs_t_cb.dqs_t;

            tr.dqs_c_burst[data_index] = vif.ddr5_mon_dqs_t_cb.dqs_c;

            if (`DATA_WIDTH == 8)

            tr.dm_burst[data_index] = vif.ddr5_mon_dqs_t_cb.dm_n;

          end

          else begin

            @(vif.ddr5_mon_dqs_c_cb);

            tr.dq_burst[data_index] = vif.ddr5_mon_dqs_c_cb.dq;

            tr.dqs_t_burst[data_index] = vif.ddr5_mon_dqs_c_cb.dqs_t;

            tr.dqs_c_burst[data_index] = vif.ddr5_mon_dqs_c_cb.dqs_c;

            if (`DATA_WIDTH == 8)

            tr.dm_burst[data_index] = vif.ddr5_mon_dqs_c_cb.dm_n;

          end

          `uvm_info("DDR5_MON_READ_DQ",$sformatf("READ[%0d] DQ=%0h DQS_T=%b DQS_C=%b",data_index,tr.dq_burst[data_index],tr.dqs_t_burst[data_index],tr.dqs_c_burst[data_index]),UVM_LOW)

          if (tr.crc_en && (tr.bl == BL16)) begin

            if (i == 16) begin
              tr.crc_dq_17 = tr.dq_burst[i];

              `uvm_info("MON_READ_CRC",
                $sformatf("READ CRC UI17 LOW = %02h", tr.crc_dq_17),
                UVM_LOW)
            end
            else if (i == 17) begin
              tr.crc_dq_18 = tr.dq_burst[i];

              `uvm_info("MON_READ_CRC",
                $sformatf("READ CRC UI18 HIGH = %02h", tr.crc_dq_18),
                UVM_LOW)
            end

          end

        end

      end

    end

    `uvm_info("READ_DEBUG","READ PREAMBLE CHECK AND RESPONSE CAPTURE COMPLETE",UVM_LOW)

  endtask

endclass : ddr5_monitor

