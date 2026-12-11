//==============================================================================
// Component Name : ddr5_interface
// Type           : DDR5 Interface
//==============================================================================

`include "../config/ddr5_timingpar.sv"
`include "../config/ddr5_defines.sv"

import ddr5_seq_pkg::*;

interface ddr5_interface (
  input bit ck_t,
  input bit ck_c
);

  // Reset
  logic reset_n;

  // Command and Address
  logic        cs_n;
  logic [13:0] ca;

  // Data
  wire [`DATA_WIDTH-1:0] dq;

  // DQS
  wire dqs_t;
  wire dqs_c;

  // Extra Signals
  logic dq_en;
  logic [`DATA_WIDTH-1:0] dq_en_data;

  logic dqs_t_en;
  logic dqs_t_en_data;

  logic dqs_c_en;
  logic dqs_c_en_data;

  assign dq    = dq_en    ? dq_en_data    : 'hz;
  assign dqs_t = dqs_t_en ? dqs_t_en_data : 1'bz;
  assign dqs_c = dqs_c_en ? dqs_c_en_data : 1'bz;

  // DQS for x16
  logic dqsl_t;
  logic dqsl_c;

  logic dqsu_t;
  logic dqsu_c;

  // Data Mask
  logic dm_n;
  logic dml_n;
  logic dmu_n;

  // Additional Control Signals
  rand_cmd cmd;

  logic vrefca;
  logic vrefdq;
  logic zq;
  logic alert_n;

  // Clock Period Configuration
  realtime clock = (1000.0 / `CK_FREQ_MHZ) * 1ns;
  realtime ck_2  = clock / 2;

  // Driver Clocking Blocks
  clocking ddr5_drv_cb_t @(posedge ck_t);
    default input #1step output #ck_2;

    output reset_n;
    output cs_n;
    output ca;
    output cmd;
  endclocking

  clocking ddr5_drv_cb_c @(posedge ck_c);
    default input #1step output #ck_2;

    output reset_n;
    output cs_n;
    output ca;
    output cmd;

    // output dq;
    // output dqs_t;
    // output dqs_c;
    // output dm_n;
  endclocking

  // DQ Driver Clocking Blocks
  realtime TCK_QTR = clock * 0.75;

  clocking ddr5_dq_drv_cb_t @(posedge ck_t);
    default input #1step output #TCK_QTR;

    output dq_en_data;
    output dq_en;
    output dm_n;
    output dml_n;
    output dmu_n;
  endclocking

  clocking ddr5_dq_drv_cb_c @(posedge ck_c);
    default input #1step output #TCK_QTR;

    output dq_en_data;
    output dq_en;
    output dm_n;
    output dml_n;
    output dmu_n;
  endclocking

  // Write Driver Clocking Blocks
  clocking ddr5_wr_drv_cb_t @(posedge ck_t);
    // output #0.4 dq;

    output dqs_t;
    output dqs_t_en;
    output dqs_t_en_data;

    output dqs_c;
    output dqs_c_en;
    output dqs_c_en_data;

    // For x16 device
    output dqsl_t;
    output dqsl_c;
    output dqsu_t;
    output dqsu_c;
  endclocking

  clocking ddr5_wr_drv_cb_c @(posedge ck_c);
    // output #0.4 dq;

    output dqs_t;
    output dqs_t_en;
    output dqs_t_en_data;

    output dqs_c;
    output dqs_c_en;
    output dqs_c_en_data;

    // For x16 device
    output dqsl_t;
    output dqsl_c;
    output dqsu_t;
    output dqsu_c;
  endclocking

  // Monitor Clocking Blocks
  clocking ddr5_mon_cb_t @(posedge ck_t);
    default input #1step;

    input reset_n;
    input cs_n;
    input ca;
    input dq;
    input dm_n;
    input dqs_t;
    input dqs_c;
    input dqsl_t;
    input dqsl_c;
    input dqsu_t;
    input dqsu_c;
    input dml_n;
    input dmu_n;
  endclocking

  clocking ddr5_mon_cb_c @(posedge ck_c);
    default input #1step;

    input reset_n;
    input cs_n;
    input ca;
    input dq;
    input dm_n;
    input dqs_t;
    input dqs_c;
    input dqsl_t;
    input dqsl_c;
    input dqsu_t;
    input dqsu_c;
    input dml_n;
    input dmu_n;
  endclocking

  // Monitor Preamble Clocking Blocks
  clocking ddr5_mon_pre_t_cb @(negedge ck_t);
    default input #0;

    input dqs_t, dqs_c;
    input dqsl_t, dqsl_c;
    input dqsu_t, dqsu_c;
  endclocking

  clocking ddr5_mon_pre_c_cb @(negedge ck_c);
    default input #0;

    input dqs_t, dqs_c;
    input dqsl_t, dqsl_c;
    input dqsu_t, dqsu_c;
  endclocking

  // Monitor DQS Clocking Blocks
  clocking ddr5_mon_dqs_t_cb @(posedge dqs_t);
    default input #0;

    input dq;
    input dqs_t;
    input dqs_c;
    input dm_n;

    // For x16
    input dqsl_t;
    input dqsl_c;
    input dqsu_t;
    input dqsu_c;
    input dml_n;
    input dmu_n;
  endclocking

  clocking ddr5_mon_dqs_c_cb @(posedge dqs_c);
    default input #0;

    input dq;
    input dqs_t;
    input dqs_c;
    input dm_n;
  endclocking

  // Monitor DQSL Clocking Blocks
  clocking ddr5_mon_dqsl_t_cb @(posedge dqsl_t);
    default input #0;

    input dq;
    input dqsl_t;
    input dqsl_c;
    input dqsu_t;
    input dqsu_c;
    input dml_n;
    input dmu_n;
  endclocking

  clocking ddr5_mon_dqsl_c_cb @(posedge dqsl_c);
    default input #0;

    input dq;
    input dqsl_t;
    input dqsl_c;
    input dqsu_t;
    input dqsu_c;
    input dml_n;
    input dmu_n;
  endclocking

  // TINIT1
  property p_tinit1;
    @(posedge ck_t)
      $fell(reset_n) |-> !reset_n[*`TINIT1];
  endproperty

  a_tinit1: assert property(p_tinit1)
    else $error("TINIT1 VIOLATION: RESET_n was not LOW for TINIT1");

  // TINIT3
  property p_tinit3;
    @(posedge ck_t)
      $rose(reset_n) |-> !cs_n[*`TINIT3];
  endproperty

  a_tinit3: assert property(p_tinit3)
    else $error("TINIT3 VIOLATION");

  // TINIT4
  property p_tinit4;
    @(posedge ck_t)
      $rose(reset_n) |-> (!cs_n[*`TINIT3] ##1 cs_n[*`TINIT4]);
  endproperty

  a_tinit4: assert property(p_tinit4)
    else $error("TINIT4 VIOLATION");

  // MRW Two-Cycle Command
  property p_mrw_two_cycle;
    @(posedge ck_t)
      (!cs_n && ca[4:0] == 5'b00101)
      |=> cs_n;
  endproperty

  a_mrw_two_cycle: assert property(p_mrw_two_cycle)
    else $error("MRW TWO-CYCLE COMMAND VIOLATION");

  // TMRD
  property p_tmrd;
    @(posedge ck_t) disable iff (!reset_n)
      (!cs_n && ca[4:0] == 5'b00101)
      |=> !(!cs_n && ca[4:0] == 5'b00101)[*`TMRD];
  endproperty

  a_tmrd: assert property(p_tmrd)
    else $error("TMRD VIOLATION: MRW issued before TMRD completed");

  // MRW CA1 -> CA2
  property p_mrw_ca1_ca2;
    @(posedge ck_t)
      (cs_n == 1'b0 && ca[4:0] == 5'b00101)
      |=>
      (cs_n == 1'b1 && ca[13:8] == 6'b000000);
  endproperty

  a_mrw_ca1_ca2: assert property(p_mrw_ca1_ca2)
    else $error("MRW FAILED: CA1 NOT FOLLOWED BY CORRECT CA2");

endinterface
