`timescale 1ps/1ps

module ddr5_dq_driver #(
  parameter int unsigned DQ_WIDTH = 8
) (
  input  logic                  ck,
  input  logic                  reset_n,
  input  logic                  tx_enable,
  input  logic [DQ_WIDTH-1:0]  tx_data,
  input  logic                  dqs_preamble,  // assert 1 cycle before dqs_enable for DDR5 preamble
  input  logic                  dqs_enable,    // assert during data burst
  output logic [DQ_WIDTH-1:0]  dq_o,
  output logic                 dq_oe,
  output logic                 dqs_t_o,
  output logic                 dqs_c_o,
  output logic                 dqs_oe
);
  logic dqs_preamble_q, dqs_burst_q;

  // Register DQ data/OE, DQS preamble flag, and DQS burst enable on posedge
  always_ff @(posedge ck or negedge reset_n) begin
    if (!reset_n) begin
      dq_o          <= '0;
      dq_oe         <= 1'b0;
      dqs_preamble_q <= 1'b0;
      dqs_burst_q   <= 1'b0;
    end else begin
      dq_oe          <= tx_enable;
      dqs_preamble_q <= dqs_preamble;
      dqs_burst_q    <= dqs_enable;
      if (tx_enable) dq_o <= tx_data;
    end
  end

  // DQS OE: active during preamble and burst
  assign dqs_oe  = dqs_preamble_q | dqs_burst_q;

  // DDR DQS strobe: during burst, dqs_t follows ~ck (transitions at every clock edge = DDR rate).
  // During preamble (burst_q=0), dqs_t is held LOW — the required DDR5 preamble level.
  // dqs_c is the differential complement throughout.
  assign dqs_t_o = dqs_burst_q ? ~ck : 1'b0;
  assign dqs_c_o = dqs_burst_q ? ck  : 1'b1;

endmodule

