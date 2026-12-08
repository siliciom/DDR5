`timescale 1ps/1ps
// ============================================================================
// DDR5 SDRAM x8 RTL
// Module: ddr5_ppr_controller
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
// PURPOSE: Post-Package Repair (PPR) controller — maps faulty rows to spare rows.
// Over time some DRAM rows can develop hard errors (permanent cell failures)
// that ECC cannot fix. PPR allows the memory controller to permanently remap
// a faulty row to a spare row that was reserved at manufacturing time.
//
// The PPR flow (JEDEC JESD79-5 Section 6.5):
//   1. Host sends MPC 0x00 (PPR guard key = opcode 0x00 must come first)
//   2. Host sends ACT to the failing row
//   3. Host sends MPC with repair request (mpc_request=1)
//   4. PPR controller validates key_valid and triggers the repair
//
// Security: key_valid must be 1 (mpc_op==8'h00 was seen) before mpc_request
// can trigger repair. Without the key, error=1 fires to prevent accidental
// repair of the wrong row.
//
// Connected to: ddr5_sdram_x8 drives enable, bank, row, key_valid, mpc_request.
//               ddr5_alert_controller ← ppr_error (if key was missing)
module ddr5_ppr_controller (
  input  logic        ck,
  input  logic        reset_n,
  input  logic        enable,
  input  logic [4:0]  bank,
  input  logic [15:0] row,
  input  logic        key_valid,
  input  logic        mpc_request,
  output logic        active,
  output logic        repair_applied,
  output logic        error
);
  logic [4:0] bank_q;
  logic [15:0] row_q;

  // PPR is represented as a protected maintenance transaction. The key check
  // is an abstraction; exact device security semantics must follow the source.
  always_ff @(posedge ck or negedge reset_n) begin
    if (!reset_n) begin
      active <= 1'b0;
      repair_applied <= 1'b0;
      error <= 1'b0;
      bank_q <= '0;
      row_q <= '0;
    end else begin
      active <= 1'b0;
      repair_applied <= 1'b0;
      error <= 1'b0;
      if (enable && mpc_request) begin
        active <= 1'b1;
        bank_q <= bank;
        row_q <= row;
        if (key_valid) repair_applied <= 1'b1;
        else error <= 1'b1;
      end
    end
  end
endmodule

