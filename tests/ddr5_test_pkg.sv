//==============================================================================
// Component Name : ddr5_test_pkg
// Type           : UVM Package
//==============================================================================

package ddr5_test_pkg;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  import ddr5_seq_pkg::*;
  import ddr5_env_pkg::*;

  // Base Tests
  `include "ddr5_test.sv"
  `include "ddr5_test_x8.sv"

  // Saketh
  `include "ddr5_mul_conseq_wr_rd_db_x8_test.sv"
  `include "ddr5_mul_nonconseq_wr_rd_sb_x8_test.sv"
  `include "ddr5_mul_con_noncon_wr_rd_x8_test.sv"
  `include "ddr5_2act_without_pre_sb_test_x8.sv"
  `include "ddr5_wr_rd_without_act_test_x8.sv"
  `include "ddr5_act4_wr_pre_same_bg_1600_test.sv"
  `include "ddr5_conseq_tccd1_test.sv"
  `include "ddr5_conseq_tccd2_test.sv"
  `include "ddr5_conseq_tccd3_test.sv"
  `include "ddr5_conseq_tccd4_test.sv"
  `include "ddr5_conseq_tccd5_test.sv"
  `include "ddr5_mul_wr_bl16_1600_x16_test.sv"
  `include "ddr5_mul_wr_bl16_1600_x8_test.sv"
  `include "ddr5_mul_wr_bl16_1600_x4_test.sv"

  // Rani
  `include "ddr5_wr_bl16_otf_bc8_1600_test.sv"
  `include "ddr5_wr_bl32_test.sv"
  `include "ddr5_wr_bl16_otf_bl32_1600_test.sv"
  `include "ddr5_bl32_wap_x4_test.sv"
  `include "ddr5_mul_wr_bl32_x4_test.sv"
  `include "ddr5_time_par_test.sv"

  // Jyothi
  `include "ddr5_tFAW_4bank_1600_test.sv"
  `include "ddr5_tFAW_bank_1600_test.sv"
  `include "ddr5_bl16_bc8otf_wap_test.sv"
  `include "ddr5_mul_wr_bl16_otf_bc8_test.sv"
  `include "ddr5_mul_wr_bl32otf_x4_test.sv"
  `include "ddr5_all_cmd_fsm_test.sv"

  // Bhaskar
  `include "ddr5_wr_rd_test_x16.sv"
  `include "ddr5_wr_rd_test_x8.sv"
  `include "ddr5_wr_rd_test_x4.sv"
  `include "ddr5_write_AP_test_x8.sv"
  `include "ddr5_write_DM_test_x8.sv"
  `include "ddr5_write_DM_test_x16.sv"
  `include "ddr5_read_AP_test_x8.sv"
  `include "ddr5_reset_test_x8.sv"

  // Parikshith
  `include "ddr5_test_crc.sv"
  `include "ddr5_test_corrupt_crc.sv"
  `include "ddr5_test_crc_m_wr.sv"
  `include "ddr5_test_mr_fill.sv"
  `include "ddr5_rd_without_wr_bl16_test.sv"
  `include "ddr5_active_pd_test.sv"
  `include "ddr5_precharge_pd_test.sv"

endpackage
