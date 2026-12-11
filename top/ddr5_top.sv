//==============================================================================
// Component Name : ddr5_top
// Type           : Top Module
//==============================================================================

`timescale 1ns/1ps

`include "ddr5_interface.sv"

module ddr5_top;

  import uvm_pkg::*;
  import ddr5_tb_pkg::*;

  localparam realtime tCK = (1000.0 / `CK_FREQ_MHZ) * 1ns;

  bit ck_t;
  bit ck_c = 1;

  always #(tCK/2.0) ck_t = ~ck_t;
  always #(tCK/2.0) ck_c = ~ck_c;

  ddr5_interface vif(ck_t, ck_c);

  // DUT Instantiation
  ddr5_sdram_sanity #(
    .SPEED_GRADE(4800),
    .DENSITY_GB(16),
    .ENABLE_BL32(1'b0)
  ) DUT (
    .ck_t    (ck_t),
    .ck_c    (ck_c),
    .reset_n (vif.reset_n),
    .cs_n    (vif.cs_n),
    .ca      (vif.ca),
    .dq      (vif.dq),
    .dqs_t   (vif.dqs_t),
    .dqs_c   (vif.dqs_c),
    .dm_n    (vif.dm_n),
    .vrefca  (vif.vrefca),
    .vrefdq  (vif.vrefdq),
    .zq      (1'b1),
    .alert_n (vif.alert_n)
  );

  initial begin
    uvm_config_db #(virtual ddr5_interface)::set(null, "*", "ddr5_interface", vif);
    uvm_config_db #(realtime)::set(null, "*", "tCK", tCK);

    // Start UVM Test
    run_test("ddr5_test");
  end

endmodule
