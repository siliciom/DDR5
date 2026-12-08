`timescale 1ps/1ps
// ============================================================================
// Module: ddr5_ecc_scrub  — Background ECC scrub controller (ECS, JESD79-5 §4.36)
// ----------------------------------------------------------------------------
// ECS proactively reads a row, corrects single-bit errors, and writes the row
// back before errors accumulate. Triggers:
//   1. manual_start      — host MPC 0x0C (manual ECS)
//   2. correctable_error — ddr5_ecc flagged a single-bit error on a read
//
// Spec timing: a scrub of one cell/row occupies tECSc = max(176 nCK, 110 ns).
// This model holds scrub_active for tECSc after the trigger and pulses
// scrub_writeback once the window completes (read -> correct -> write-back),
// instead of completing in 2 cycles. bank_q/row_q capture the address under scrub.
// error_count tracks cumulative correctable errors. T_ECSC is a parameter so it
// can be sim-scaled.
// ============================================================================
module ddr5_ecc_scrub #(
  parameter int unsigned T_ECSC = 176   // tECSc = max(176 nCK, 110 ns) (nCK)
) (
  input  logic        ck,
  input  logic        reset_n,
  input  logic        manual_start,
  input  logic        correctable_error,
  input  logic [4:0]  bank,
  input  logic [15:0] row,
  output logic        scrub_active,
  output logic        scrub_writeback,
  output logic        error_counter_valid,
  output logic [31:0] error_count
);
  logic [4:0]  bank_q;     // bank under scrub
  logic [15:0] row_q;      // row  under scrub
  logic [15:0] ecsc_cnt;   // tECSc down-counter
  logic        busy;       // a scrub is in progress

  always_ff @(posedge ck or negedge reset_n) begin
    if (!reset_n) begin
      scrub_active        <= 1'b0;
      scrub_writeback     <= 1'b0;
      error_counter_valid <= 1'b0;
      error_count         <= '0;
      bank_q              <= '0;
      row_q               <= '0;
      ecsc_cnt            <= '0;
      busy                <= 1'b0;
    end else begin
      scrub_writeback     <= 1'b0;
      error_counter_valid <= 1'b0;

      if (!busy && (manual_start || correctable_error)) begin
        // Begin a scrub of the target row; hold scrub_active for tECSc.
        busy         <= 1'b1;
        scrub_active <= 1'b1;
        ecsc_cnt     <= T_ECSC[15:0];
        bank_q       <= bank;
        row_q        <= row;
        if (correctable_error) begin
          error_count         <= error_count + 1'b1;
          error_counter_valid <= 1'b1;
        end
      end else if (busy) begin
        if (ecsc_cnt <= 16'd1) begin
          // tECSc elapsed: issue the corrected write-back and end the scrub.
          busy            <= 1'b0;
          scrub_active    <= 1'b0;
          scrub_writeback <= 1'b1;
        end else begin
          ecsc_cnt <= ecsc_cnt - 16'd1;
        end
      end
    end
  end
endmodule

