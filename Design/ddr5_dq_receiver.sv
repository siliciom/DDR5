`timescale 1ps/1ps

module ddr5_dq_receiver #(
  parameter int unsigned DQ_WIDTH = 8
) (
  input  logic                  ck,
  input  logic                  reset_n,
  input  logic                  rx_enable,
  input  logic [DQ_WIDTH-1:0]  dq_i,
  input  logic                  dqs_i,
  output logic [DQ_WIDTH-1:0]  dq_o,
  output logic                  valid_o,
  output logic                  dqs_sample_o
);

  // DDR capture: sample DQ on BOTH edges of CK. The host drives even UIs at the
  // posedge and odd UIs at the negedge (ck_c), so both edges must be captured to
  // receive all 16 beats of a BL16 burst (2 beats per tCK).
  always @(ck or negedge reset_n) begin
    if (!reset_n) begin
      dq_o <= '0;
      valid_o <= 1'b0;
      dqs_sample_o <= 1'b0;
    end else begin
      valid_o <= 1'b0;
      if (rx_enable) begin
        dq_o <= dq_i;
        dqs_sample_o <= dqs_i;
        // Valid only when DQS is driven and DQ is fully resolved (no x/z). This rejects
        // the write preamble (DQS toggling while DQ is still tri-stated/partial-z) so the
        // first captured beat is the real UI0.
        valid_o <= (dqs_i !== 1'bz) && (^dq_i !== 1'bx);
      end
    end
  end
endmodule
