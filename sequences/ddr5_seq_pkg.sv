//==============================================================================
// Component Name : ddr5_seq_pkg
// Type           : UVM Sequence Package
//==============================================================================

package ddr5_seq_pkg;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  `include "../config/ddr5_defines.sv"
  `include "../config/ddr5_crc.sv"

  `include "ddr5_seq_item.sv"
  `include "ddr5_seq.sv"
  `include "ddr5_seq_x8.sv"

  // Parikshith
  `include "ddr5_seq_crc.sv"
  `include "ddr5_seq_corrupt_crc.sv"
  `include "ddr5_seq_crc_m_wr.sv"
  `include "ddr5_seq_mr_fill.sv"
  `include "ddr5_rd_without_wr_bl16_seq.sv"
  `include "ddr5_active_pd_seq.sv"
  `include "ddr5_precharge_pd_seq.sv"

  // Saketh
  `include "ddr5_mul_conseq_wr_rd_db_x8_seq.sv"
  `include "ddr5_mul_nonconseq_wr_rd_sb_x8_seq.sv"
  `include "ddr5_mul_con_noncon_wr_rd_x8_seq.sv"
  `include "ddr5_2act_without_pre_sb_seq_x8.sv"
  `include "ddr5_wr_rd_without_act_seq_x8.sv"
  `include "ddr5_mul_wr_bl16_1600_x16_seq.sv"
  `include "ddr5_mul_wr_bl16_1600_x8_seq.sv"
  `include "ddr5_mul_wr_bl16_1600_x4_seq.sv"
  `include "ddr5_act4_wr_pre_same_bg_1600_seq.sv"

  // Rani
  `include "ddr5_wr_bl16_otf_bc8_1600_seq.sv"
  `include "ddr5_wr_bl32_seq.sv"
  `include "ddr5_wr_bl16_otf_bl32_1600_seq.sv"
  `include "ddr5_bl32_wap_x4_seq.sv"
  `include "ddr5_mul_wr_bl32_x4_seq.sv"
  `include "ddr5_time_par_seq.sv"

  // Jyothi
  `include "ddr5_tFAW_4bank_1600_seq.sv"
  `include "ddr5_tFAW_bank_1600_seq.sv"
  `include "ddr5_bl16_bc8otf_wap_seq.sv"
  `include "ddr5_mul_wr_bl16_otf_bc8_seq.sv"
  `include "ddr5_mul_wr_bl32otf_x4_seq.sv"
  `include "ddr5_all_cmd_fsm_seq.sv"

  // Bhaskar
  `include "ddr5_wr_rd_seq_x16.sv"
  `include "ddr5_wr_rd_seq_x8.sv"
  `include "ddr5_wr_rd_seq_x4.sv"
  `include "ddr5_write_AP_seq_x8.sv"
  `include "ddr5_write_DM_seq_x8.sv"
  `include "ddr5_write_DM_seq_x16.sv"
  `include "ddr5_read_AP_seq_x8.sv"
  `include "ddr5_reset_seq_x8.sv"

endpackage
