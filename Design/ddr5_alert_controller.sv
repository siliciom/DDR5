`timescale 1ps/1ps

module ddr5_alert_controller (
  input  logic ck,
  input  logic reset_n,
  input  logic crc_error,
  input  logic ecc_error,
  input  logic training_error,
  input  logic mrw_clear,   // MRW to MR50:OP[3]=0 clears the sticky alert (JESD79-5 §4.37)
  output logic alert_n
);
  // JESD79-5 §4.37: ALERT_n pulses LOW for tCRC_ALERT_PW = 12–20 nCK on a CRC/ECC error.
  // After the pulse, alert_n stays LOW (sticky_q models the MR50:OP[3] error status) until
  // the status is cleared. Per spec the controller clears it with a MRW to MR50:OP[3]=0;
  // that path is now modelled via `mrw_clear` (previously only a reset could clear it).
  localparam int unsigned ALERT_PW = 16;  // mid-spec value (12–20 nCK)
  logic [4:0] pw_count;
  logic       sticky_q;

  always_ff @(posedge ck or negedge reset_n) begin
    if (!reset_n) begin
      pw_count <= '0;
      sticky_q <= 1'b0;
      alert_n  <= 1'b1;
    end else begin
      if (crc_error || ecc_error || training_error) begin
        pw_count <= ALERT_PW[4:0];
        sticky_q <= 1'b1;
        alert_n  <= 1'b0;
      end else if (pw_count != '0) begin
        pw_count <= pw_count - 5'd1;
        alert_n  <= 1'b0;          // hold LOW for remainder of the pulse window
      end else if (mrw_clear) begin
        sticky_q <= 1'b0;          // MRW clears the error status -> release ALERT_n
        alert_n  <= 1'b1;
      end else begin
        alert_n  <= !sticky_q;     // LOW while sticky set; HIGH once cleared
      end
    end
  end
endmodule
