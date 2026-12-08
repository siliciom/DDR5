// Component Name : ddr5_cov
 
// Type           : UVM Functional Coverage Subscriber
 
//==============================================================================

class ddr5_cov extends uvm_subscriber #(ddr5_seq_item);

  `uvm_component_utils(ddr5_cov)

  covergroup cg_reset with function sample(bit reset_n);
 
    cp_reset_n: coverpoint reset_n {
 
      bins asserted = {0};
 
      bins released = {1};
 
    }
 
  endgroup

  covergroup cg_command with function sample(rand_cmd cmd);
 
    cp_cmd: coverpoint cmd {
 
      bins activate         = {ACTIVATE};
 
      bins read             = {READ};
 
      bins read_ap          = {READ_AP};
 
      bins write            = {WRITE};
 
      bins write_ap         = {WRITE_AP};
 
      bins precharge        = {PRECHARGE};
 
      bins mrw              = {MRW};
 
      bins nop              = {NOP};
 
      bins power_down_entry = {PD_E};
 
      bins power_down_exit  = {PD_X};
 
    }
 
  endgroup

  covergroup cg_rw_bl with function sample(rand_cmd cmd, burst_length_e bl, bit ca5);
 
    cp_rw_cmd: coverpoint cmd {
 
      bins read_cmd  = {READ, READ_AP};
 
      bins write_cmd = {WRITE, WRITE_AP};
 
    }

    cp_bl: coverpoint bl {
 
      bins bl16     = {BL16};
 
      bins bc8_otf  = {BC8_OTF};
 
      bins bl32     = {BL32};
 
      bins bl32_otf = {BL32_OTF};
 
    }

    cp_ca5: coverpoint ca5 {
 
      bins ca5_low  = {0};
 
      bins ca5_high = {1};
 
    }

    rw_bl_cross: cross cp_rw_cmd, cp_bl;

    // rw_bl_ca5_cross: cross cp_rw_cmd, cp_bl, cp_ca5;
 
  endgroup

  // AP is derived from the decoded command; t.ap_n is not populated.
 
  covergroup cg_auto_precharge with function sample(rand_cmd cmd);
 
    cp_ap_cmd: coverpoint cmd {
 
      bins read     = {READ};
 
      bins read_ap  = {READ_AP};
 
      bins write    = {WRITE};
 
      bins write_ap = {WRITE_AP};
 
    }
 
  endgroup

  covergroup cg_bank with function sample(
 
    bit [`BG_WIDTH-1:0] bg,
 
    bit [`BA_WIDTH-1:0] ba
 
  );
 
    cp_bg: coverpoint bg {
 
      bins all_bg[] = {[0:(2**`BG_WIDTH)-1]};
 
    }

    cp_ba: coverpoint ba {
 
      bins all_ba[] = {[0:(2**`BA_WIDTH)-1]};
 
    }

    bg_ba_cross: cross cp_bg, cp_ba;
 
  endgroup

  covergroup cg_address with function sample(
 
    rand_cmd cmd,
 
    bit [`ROW_WIDTH-1:0] row,
 
    bit [`COL_WIDTH-1:0] col
 
  );
 
    cp_row: coverpoint row iff (cmd == ACTIVATE) {
 
      bins low_row  = {[0:((2**`ROW_WIDTH)/3)-1]};
 
      bins mid_row  = {[((2**`ROW_WIDTH)/3):((2*(2**`ROW_WIDTH)/3)-1)]};
 
      bins high_row = {[(2*(2**`ROW_WIDTH)/3):(2**`ROW_WIDTH)-1]};
 
    }

    cp_col: coverpoint col iff (cmd inside {READ, READ_AP, WRITE, WRITE_AP}) {
 
      bins low_col  = {[0:((2**`COL_WIDTH)/3)-1]};
 
      bins mid_col  = {[((2**`COL_WIDTH)/3):((2*(2**`COL_WIDTH)/3)-1)]};
 
      bins high_col = {[(2*(2**`COL_WIDTH)/3):(2**`COL_WIDTH)-1]};
 
    }
 
  endgroup

  covergroup cg_mr with function sample(bit [7:0] mra, bit [7:0] mr_opcode);
 
    cp_mr_addr: coverpoint mra {
 
      bins mr0   = {8'd0};
 
      bins mr5   = {8'd5};
 
      bins mr6   = {8'd6};
 
      bins mr8   = {8'd8};
 
      bins mr50  = {8'd50};
 
      bins other = default;
 
    }

    cp_mr_data: coverpoint mr_opcode {
 
      bins any_mr_data = {[8'h00:8'hFF]};
 
    }
 
  endgroup

  covergroup cg_frequency with function sample(mr_13_speed speed);
 
    cp_speed: coverpoint speed {
 
      bins speed_3200 = {SPEED_3200};
 
      bins speed_4800 = {SPEED_4800};
 
      bins speed_5600 = {SPEED_5600};
 
      bins speed_6400 = {SPEED_6400};
 
    }
 
  endgroup

  // CRC is covered once: enabled or disabled. No duplicate read/write CRC bins.
 
  covergroup cg_crc with function sample(bit crc_en);
 
    cp_crc_en: coverpoint crc_en {
 
      bins disabled = {0};
 
      bins enabled  = {1};
 
    }
 
  endgroup

  // Monitor captures active-low DM/DMI data on x8 and x16.
 
  covergroup cg_dm_burst with function sample(int beat, logic dm_n);
 
    cp_beat: coverpoint beat {
 
      bins first  = {0};
 
      bins early  = {[1:7]};
 
      bins middle = {[8:15]};
 
      bins late   = {[16:31]};
 
    }

    cp_dm_n: coverpoint dm_n {
 
      bins mask_asserted   = {1'b0};
 
      bins mask_deasserted = {1'b1};
 
    }
 
  endgroup

  covergroup cg_dq with function sample(logic [`DATA_WIDTH-1:0] dq);
 
    cp_dq: coverpoint dq {
 
      bins all_zero   = {'0};
 
      bins all_one    = {'1};
 
      bins other_data = default;
 
    }
 
  endgroup

  covergroup cg_dq_bit with function sample(int bit_position, bit bit_value);
 
    cp_position: coverpoint bit_position {
 
      bins positions[] = {[0:`DATA_WIDTH-1]};
 
    }

    cp_value: coverpoint bit_value {
 
      bins zero = {0};
 
      bins one  = {1};
 
    }

    bit_cross: cross cp_position, cp_value;
 
  endgroup

  // Only DQS burst signals are sampled; no repeated pre/postamble config coverage.
 
  covergroup cg_dqs with function sample(int stream_id, logic dqs_value);
 
    cp_stream: coverpoint stream_id {
 
`ifdef DDR_X16
 
      bins dqsl_t = {2};
 
      bins dqsl_c = {3};
 
      bins dqsu_t = {4};
 
      bins dqsu_c = {5};
 
`else
 
      bins dqs_t = {0};
 
      bins dqs_c = {1};
 
`endif
 
    }

    cp_value: coverpoint dqs_value {
 
      bins low     = {1'b0};
 
      bins high    = {1'b1};
 
    //  bins unknown = {1'bx, 1'bz};
 
    }

    dqs_cross: cross cp_stream, cp_value;
 
  endgroup

  // Power-down entry and exit
 
  covergroup cg_power_down with function sample(rand_cmd cmd);
 
    cp_power_down: coverpoint cmd {
 
      bins power_down_entry = {PD_E};
 
      bins power_down_exit  = {PD_X};
 
    }
 
  endgroup
 
  // Configured timing-parameter coverage. Sampled once in build_phase.
 
  covergroup cg_timing;
 
    cp_trcd       : coverpoint `TRCD       { bins trcd       = {`TRCD}; }

    cp_tras       : coverpoint `TRAS       { bins tras       = {`TRAS}; }

    cp_trp        : coverpoint `TRP        { bins trp        = {`TRP}; }

    cp_trc        : coverpoint `TRC        { bins trc        = {`TRC}; }

    cp_twr        : coverpoint `TWR        { bins twr        = {`TWR}; }

    cp_trtp       : coverpoint `TRTP       { bins trtp       = {`TRTP}; }

    cp_tfaw       : coverpoint `TFAW       { bins tfaw       = {`TFAW}; }
 
    cp_trrd_s     : coverpoint `TRRD_S     { bins trrd_s     = {`TRRD_S}; }

    cp_trrd_l     : coverpoint `TRRD_L     { bins trrd_l     = {`TRRD_L}; }
 
    cp_tccd_s     : coverpoint `TCCD_S    

    { bins tccd_s     = {`TCCD_S}; }

    cp_tccd_l     : coverpoint `TCCD_L     { bins tccd_l     = {`TCCD_L}; }

    cp_tccd_l_wr  : coverpoint `TCCD_L_WR  { bins tccd_l_wr  = {`TCCD_L_WR}; }

    cp_tccd_l_wr2 : coverpoint `TCCD_L_WR2 { bins tccd_l_wr2 = {`TCCD_L_WR2}; }
 
    cp_twtr_s     : coverpoint `TWTR_S     { bins twtr_s     = {`TWTR_S}; }

    cp_twtr_l     : coverpoint `TWTR_L     { bins twtr_l     = {`TWTR_L}; }

    cp_trtw       : coverpoint `TRTW       { bins trtw       = {`TRTW}; }

    cp_tppd       : coverpoint `TPPD       { bins tppd       = {`TPPD}; }
 
  endgroup
 
  // Command-order transition coverage across consecutive sampled commands.
 
  covergroup cg_timing_transition with function sample(rand_cmd cmd);
 
    cp_cmd_transition : coverpoint cmd {
 
      bins act_wr_rd_pre = (ACTIVATE => WRITE => READ => PRECHARGE);

      bins act_rd_wr_pre = (ACTIVATE => READ  => WRITE => PRECHARGE);
 
      bins act_wr_pre = (ACTIVATE => WRITE => PRECHARGE);
 
      bins act_wr_wr_pre = (ACTIVATE => WRITE => WRITE => PRECHARGE);

      bins act_rd_rd_pre = (ACTIVATE => READ  => READ  => PRECHARGE);
 
      bins wr_rd = (WRITE => READ);

      bins rd_wr = (READ  => WRITE);
 
      bins wr_wr = (WRITE => WRITE);

      bins rd_rd = (READ  => READ);
 
      bins pre_act = (PRECHARGE => ACTIVATE);

      bins act_act = (ACTIVATE => ACTIVATE);
 
    }
 
  endgroup

  function new(string name = "ddr5_cov", uvm_component parent = null);
 
    super.new(name, parent);

    cg_reset          = new();
 
    cg_command        = new();
 
    cg_rw_bl          = new();
 
    cg_auto_precharge = new();
 
    cg_bank           = new();
 
    cg_address        = new();
 
    cg_mr             = new();
 
    cg_frequency      = new();
 
    cg_crc            = new();
 
    cg_dq             = new();
 
    cg_dq_bit         = new();
 
    cg_dqs            = new();
 
 
    cg_power_down        = new();
 
    cg_timing            = new();
 
    cg_timing_transition = new();

`ifdef DDR_X16
 
    cg_dm_burst = new();
 
`elsif DDR_X8
 
    cg_dm_burst = new();
 
`endif

  endfunction

  function void build_phase(uvm_phase phase);
 
    super.build_phase(phase);

`ifdef DDR5_FREQ_1600
 
    cg_frequency.sample(SPEED_3200);
 
    `uvm_info("DDR5_FREQ_CHECK", "DDR5_FREQ_1600 -> SPEED_3200", UVM_LOW)

`elsif DDR5_FREQ_2400
 
    cg_frequency.sample(SPEED_4800);
 
    `uvm_info("DDR5_FREQ_CHECK", "DDR5_FREQ_2400 -> SPEED_4800", UVM_LOW)

`elsif DDR5_FREQ_2800
 
    cg_frequency.sample(SPEED_5600);
 
    `uvm_info("DDR5_FREQ_CHECK", "DDR5_FREQ_2800 -> SPEED_5600", UVM_LOW)

`elsif DDR5_FREQ_3200
 
    cg_frequency.sample(SPEED_6400);
 
    `uvm_info("DDR5_FREQ_CHECK", "DDR5_FREQ_3200 -> SPEED_6400", UVM_LOW)

`else
 
    `uvm_fatal("DDR5_FREQ_CHECK", "No DDR5_FREQ compile define selected")
 
`endif
 
    // These bins represent the timing values selected by the compile-time config.

    cg_timing.sample();

  endfunction

  function void write(ddr5_seq_item t);
 
    int burst_beats;

    cg_reset.sample(t.reset_n);

    if (t.reset_n !== 1'b1)
 
      return;

    cg_command.sample(t.cmd);
 
    // Sample each valid command to build command-transition sequences.

    cg_timing_transition.sample(t.cmd);

    // Power-down entry and exit coverage
 
    if (t.cmd inside {PD_E, PD_X})
 
      cg_power_down.sample(t.cmd);

    if (t.cmd inside {READ, READ_AP, WRITE, WRITE_AP}) begin
 
      cg_rw_bl.sample(t.cmd, t.bl, t.ca5);
 
      cg_auto_precharge.sample(t.cmd);
 
      cg_crc.sample(t.crc_en);
 
    end

    if (t.cmd inside {
 
      ACTIVATE, READ, READ_AP, WRITE, WRITE_AP,
 
      PRECHARGE, PRECHARGE_ALL, PRECHARGE_SB
 
    })
 
      cg_bank.sample(t.bg, t.ba);

    cg_address.sample(t.cmd, t.row, t.col);

    if (t.cmd == MRW)
 
      cg_mr.sample(t.mra, t.mr_opcode);

    // The monitor should set observed_write_tccd only for measured cross-BG writes.



    if (t.cmd inside {READ, READ_AP, WRITE, WRITE_AP}) begin

      // Follow the monitor's CA5-dependent OTF burst lengths.
 
      case (t.bl)
 
        BL16:     burst_beats = 16;
 
        BC8_OTF:  burst_beats = (t.ca5 == 1'b0) ? 8 : 16;
 
        BL32:     burst_beats = 32;
 
        BL32_OTF: burst_beats = (t.ca5 == 1'b0) ? 32 : 16;
 
        default:  burst_beats = 0;
 
      endcase

      if (t.crc_en && (t.bl == BL16))
 
        burst_beats = 18;

      if (t.data_capture_done && (burst_beats > 0)) begin

        for (int i = 0; i < burst_beats; i++) begin
 
          if (!$isunknown(t.dq_burst[i]))
 
            cg_dq.sample(t.dq_burst[i]);
 
          // A known bit is still useful even if another bit in this beat is X/Z.

          for (int b = 0; b < `DATA_WIDTH; b++) begin
 
            if (!$isunknown(t.dq_burst[i][b]))
 
              cg_dq_bit.sample(b, t.dq_burst[i][b]);
 
          end
 
        end
`ifdef DDR_X16

for (int i = 0; i < burst_beats; i++) begin

  if (!$isunknown(t.dqsl_t_burst[i]))
    cg_dqs.sample(2, t.dqsl_t_burst[i]);

  if (!$isunknown(t.dqsl_c_burst[i]))
    cg_dqs.sample(3, t.dqsl_c_burst[i]);

  if (!$isunknown(t.dqsu_t_burst[i]))
    cg_dqs.sample(4, t.dqsu_t_burst[i]);

  if (!$isunknown(t.dqsu_c_burst[i]))
    cg_dqs.sample(5, t.dqsu_c_burst[i]);

end

`else

for (int i = 0; i < burst_beats; i++) begin

  if (!$isunknown(t.dqs_t_burst[i]))
    cg_dqs.sample(0, t.dqs_t_burst[i]);

  if (!$isunknown(t.dqs_c_burst[i]))
    cg_dqs.sample(1, t.dqs_c_burst[i]);

end

`endif

        if (t.cmd inside {WRITE, WRITE_AP}) begin

`ifdef DDR_X16
 
          for (int i = 0; i < burst_beats; i++) begin
 
            if (!$isunknown(t.dml_burst[i]))
 
              cg_dm_burst.sample(i, t.dml_burst[i]);

            if (!$isunknown(t.dmu_burst[i]))
 
              cg_dm_burst.sample(i, t.dmu_burst[i]);
 
          end

`elsif DDR_X8
 
          for (int i = 0; i < burst_beats; i++) begin
 
            if (!$isunknown(t.dm_burst[i]))
 
              cg_dm_burst.sample(i, t.dm_burst[i]);
 
          end
 
`endif

        end
 
      end
 
    end

  endfunction

endclass
 
 
