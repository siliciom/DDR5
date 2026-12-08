`timescale 1ps/1ps
// ============================================================================
// DDR5 SDRAM x8 RTL
// Module: ddr5_loopback_controller
// ============================================================================
// Coding standard:
//   * SystemVerilog-2012 / Vivado compatible RTL.
//   * Explicit signal widths and named port connections.
//   * One procedural owner for each registered signal.
//   * Nonblocking assignments in sequential logic; combinational outputs use
//     complete assignments.
//
// Design boundary:
//   This is a digital functional reference model for the selected DDR5 x8
//   baseline. Device-specific timing, CA mapping, MR fields and PHY/electrical
//   behavior must be closed against the exact JEDEC/vendor revision.
// ============================================================================
// PURPOSE: Digital loopback test mode — routes received DQ/DQS back as output.
// Loopback testing is used during DRAM bringup and manufacturing test to verify
// the physical IO path without needing an external memory controller. The host
// sends data on DQ; the DRAM echoes it back on the same DQ bus in the next cycle.
//
// When enable=1 (set via MPC or mode register): captured dq_in is held in
// dq_loop and driven back out through the DQ driver path.
// active pulses high one cycle after enable so the host knows loopback is live.
//
// This is a digital model only; the actual loopback path in a real DRAM goes
// through the analog receiver → digital core → analog driver.
//
// Connected to: ddr5_sdram_x8 drives enable from MR/MPC decode.
//               ddr5_dq_receiver provides dq_in / dqs_in.
//               ddr5_dq_driver uses dq_loop as tx_data during loopback mode.
module ddr5_loopback_controller (
  input  logic       ck,
  input  logic       reset_n,
  input  logic       enable,
  input  logic [7:0] dq_in,
  input  logic       dqs_in,
  output logic [7:0] dq_loop,
  output logic       dqs_loop,
  output logic       active
);
  // Register received DQ/DQS when loopback is enabled; drives back as output.
  // active is delayed one cycle so the driver knows when captured data is valid.
  always_ff @(posedge ck or negedge reset_n) begin
    if (!reset_n) begin
      dq_loop <= '0;
      dqs_loop <= 1'b0;
      active <= 1'b0;
    end else begin
      active <= enable;
      if (enable) begin
        dq_loop <= dq_in;
        dqs_loop <= dqs_in;
      end
    end
  end
endmodule

