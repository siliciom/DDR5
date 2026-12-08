`timescale 1ps/1ps

// DDR5 refresh controller (JESD79-5 Refresh). Tracks the refresh schedule and
// enforces the spec limits:
//   * tRFC  : a new REF/RFM may not be issued while a previous one is still inside
//             its tRFC window (back-to-back violation).
//   * Max postpone / pull-in : a controller may postpone OR pull-in at most 8 REFab
//             (JESD79-5). The running refresh DEFICIT (#required - #issued) must stay
//             within [-MAX_PULLIN, +MAX_POSTPONE]; exceeding +8 (too many postponed,
//             rows at data-loss risk) or -8 (too many pulled-in) is a protocol
//             violation. ref_count free-runs as the tREFI timer so the deficit tracks
//             true elapsed-time demand independent of when refreshes are issued.
module ddr5_refresh_controller #(
  parameter int unsigned TREFI = 9375,
  parameter int unsigned TRFC  = 710,
  parameter int          MAX_POSTPONE = 8,   // max REFab that may be postponed
  parameter int          MAX_PULLIN   = 8    // max REFab that may be pulled in early
) (
  input  logic        ck,
  input  logic        reset_n,
  input  logic        enable,
  input  logic        refab_cmd,
  input  logic        refsb_cmd,
  input  logic        rfmab_cmd,
  input  logic        rfmsb_cmd,
  input  logic [1:0]  ba,
  input  logic        fgr_enable,
  input  logic        rfm_enable,
  output logic        refresh_due,
  output logic        refresh_busy,
  output logic [15:0] refresh_row,
  output logic [31:0] same_bank_counter,
  output logic        refresh_error
);
  logic [31:0] ref_count;
  logic [31:0] rfc_count;
  logic [15:0] sb_row [0:3];
  logic signed [15:0] ref_deficit;   // (#required) - (#issued): + postponed, - pulled-in
  logic        trfc_error;           // back-to-back tRFC violation (sticky within window)
  integer i;

  // All-bank vs same-bank refresh command qualification (8 REFsb == 1 REFab, so only
  // the all-bank forms move the all-bank refresh deficit).
  wire ref_cmd_ab = refab_cmd || (rfmab_cmd && rfm_enable);
  wire ref_cmd_sb = (refsb_cmd && fgr_enable) || (rfmsb_cmd && rfm_enable);
  wire ref_cmd    = ref_cmd_ab || ref_cmd_sb;

  // Net per-cycle deficit change (handles a tREFI tick and an accepted REFab landing
  // on the same cycle without double-driving the register).
  wire ref_tick     = enable && (ref_count >= TREFI-1);
  wire refab_accept = enable && ref_cmd_ab && !refresh_busy;

  // refresh_error = tRFC back-to-back violation OR postpone/pull-in limit exceeded.
  assign refresh_error = trfc_error ||
                         (ref_deficit > MAX_POSTPONE) || (ref_deficit < -MAX_PULLIN);

  always_ff @(posedge ck or negedge reset_n) begin
    if (!reset_n) begin
      ref_count <= '0;
      rfc_count <= '0;
      refresh_due <= 1'b0;
      refresh_busy <= 1'b0;
      refresh_row <= '0;
      same_bank_counter <= '0;
      ref_deficit <= '0;
      trfc_error <= 1'b0;
      for (i = 0; i < 4; i = i + 1) sb_row[i] <= '0;
    end else if (enable) begin
      // ---- tREFI schedule (free-running) ----
      if (ref_count >= TREFI-1) begin
        ref_count   <= '0;
        refresh_due <= 1'b1;
      end else begin
        ref_count <= ref_count + 1'b1;
      end

      // ---- Refresh deficit (required - issued), combined single update ----
      ref_deficit <= ref_deficit + (ref_tick ? 16'sd1 : 16'sd0)
                                 - (refab_accept ? 16'sd1 : 16'sd0);

      // ---- tRFC window ----
      if (refresh_busy) begin
        if (rfc_count >= TRFC-1) begin
          refresh_busy <= 1'b0;
          rfc_count <= '0;
          trfc_error <= 1'b0;   // window complete, clear the back-to-back flag
        end else begin
          rfc_count <= rfc_count + 1'b1;
        end
      end

      // ---- REF / RFM command ----
      if (ref_cmd) begin
        if (refresh_busy) begin
          trfc_error <= 1'b1;   // back-to-back refresh violates tRFC
        end else begin
          refresh_busy <= 1'b1;
          rfc_count <= '0;
          refresh_due <= 1'b0;
          if (refsb_cmd || rfmsb_cmd) begin
            refresh_row <= sb_row[ba];
            sb_row[ba] <= sb_row[ba] + 1'b1;
            same_bank_counter <= same_bank_counter + 1'b1;
          end else begin
            refresh_row <= refresh_row + 1'b1;
          end
        end
      end
    end
  end
endmodule
