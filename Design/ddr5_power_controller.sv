`timescale 1ps/1ps

// DDR5 power / self-refresh state controller (JESD79-5 Power-Down & Self-Refresh).
// Spec-accurate exit LATENCY: after an exit command (SRX / PDX) the internal
// self_refresh / power_down state is HELD for the spec exit time (tXS / tXP) before
// it clears, so the rest of the DUT (which gates commands on !self_refresh &&
// !power_down) correctly rejects commands issued inside the exit window. Previously
// the state cleared in the same cycle as SRX/PDX, modelling zero exit time.
//   tXP : power-down exit to next valid command.
//   tXS : self-refresh exit to next valid (non-RD) command (~ tRFC + tXSOFFSET).
// Values are parameters so they can be sim-scaled; defaults track DDR5-4800 orders.
module ddr5_power_controller #(
  parameter int unsigned T_XP = 8,     // tXP: power-down exit to valid command (nCK)
  parameter int unsigned T_XS = 720    // tXS: self-refresh exit to valid command (nCK)
) (
  input  logic ck,
  input  logic reset_n,
  input  logic sre,
  input  logic sref,
  input  logic srx,
  input  logic pde,
  input  logic pdx,
  output logic self_refresh,
  output logic freq_change_mode,
  output logic power_down
);

  // Exit-latency down-counters: non-zero => an exit (tXS/tXP) is still completing,
  // and the corresponding state output stays asserted until the counter expires.
  logic [15:0] sr_exit_cnt;
  logic [15:0] pd_exit_cnt;

  always_ff @(posedge ck or negedge reset_n) begin
    if (!reset_n) begin
      self_refresh     <= 1'b0;
      freq_change_mode <= 1'b0;
      power_down       <= 1'b0;
      sr_exit_cnt      <= '0;
      pd_exit_cnt      <= '0;
    end else begin
      // ---- Self-refresh entry / exit (tXS exit latency) ----
      if (sref) begin
        self_refresh <= 1'b1; freq_change_mode <= 1'b1; sr_exit_cnt <= '0;
      end else if (sre) begin
        self_refresh <= 1'b1; freq_change_mode <= 1'b0; sr_exit_cnt <= '0;
      end else if (srx) begin
        // Begin self-refresh exit: keep self_refresh asserted for tXS, then clear.
        if (self_refresh && (sr_exit_cnt == '0)) sr_exit_cnt <= T_XS[15:0];
      end else if (sr_exit_cnt != '0) begin
        sr_exit_cnt <= sr_exit_cnt - 16'd1;
        if (sr_exit_cnt == 16'd1) begin
          self_refresh <= 1'b0; freq_change_mode <= 1'b0;
        end
      end

      // ---- Power-down entry / exit (tXP exit latency) ----
      if (pde) begin
        power_down <= 1'b1; pd_exit_cnt <= '0;
      end else if (pdx) begin
        // Begin power-down exit: keep power_down asserted for tXP, then clear.
        if (power_down && (pd_exit_cnt == '0)) pd_exit_cnt <= T_XP[15:0];
      end else if (pd_exit_cnt != '0) begin
        pd_exit_cnt <= pd_exit_cnt - 16'd1;
        if (pd_exit_cnt == 16'd1) power_down <= 1'b0;
      end
    end
  end
endmodule
