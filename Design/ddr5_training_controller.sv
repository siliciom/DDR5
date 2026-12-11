`timescale 1ps/1ps

// DDR5 training sequencer (JESD79-5 training: CA training, CS training, write
// leveling, read training, Vref training). Each phase now occupies a parameterised
// NUMBER OF CYCLES (its training duration) instead of a single cycle, so the init
// abstraction reflects real ordered training time. The per-phase *_done flags latch
// as each phase completes; `done` asserts when the full ordered sequence finishes.
// Durations are parameters so they can be sim-scaled.
module ddr5_training_controller #(
  parameter int unsigned T_CA   = 16,  // CA training duration   (nCK)
  parameter int unsigned T_CS   = 16,  // CS training duration    (nCK)
  parameter int unsigned T_WL   = 16,  // write-leveling duration (nCK)
  parameter int unsigned T_RD   = 16,  // read-training duration  (nCK)
  parameter int unsigned T_VREF = 16   // Vref training duration  (nCK)
) (
  input  logic ck,
  input  logic reset_n,
  input  logic start,
  input  logic read_training_en,
  input  logic write_leveling_en,
  output logic ca_done,
  output logic cs_done,
  output logic wl_done,
  output logic rd_done,
  output logic vref_done,
  output logic done,
  output logic training_error
);
  typedef enum logic [2:0] {ST_IDLE,ST_CA,ST_CS,ST_WL,ST_RD,ST_VREF,ST_DONE} state_t;
  state_t state_q;
  logic [15:0] cnt;      // cycles remaining in the current training phase

  // Latched per-phase completion flags (set when each phase finishes).
  logic ca_f, cs_f, wl_f, rd_f, vref_f;

  // Phase duration selected by the state being entered.
  function automatic logic [15:0] phase_len(input state_t s);
    case (s)
      ST_CA:   phase_len = T_CA[15:0];
      ST_CS:   phase_len = T_CS[15:0];
      ST_WL:   phase_len = T_WL[15:0];
      ST_RD:   phase_len = T_RD[15:0];
      ST_VREF: phase_len = T_VREF[15:0];
      default: phase_len = 16'd0;
    endcase
  endfunction

  always_ff @(posedge ck or negedge reset_n) begin
    if (!reset_n) begin
      state_q <= ST_IDLE;
      cnt     <= '0;
      ca_f <= 1'b0; cs_f <= 1'b0; wl_f <= 1'b0; rd_f <= 1'b0; vref_f <= 1'b0;
    end else begin
      case (state_q)
        ST_IDLE: begin
          ca_f <= 1'b0; cs_f <= 1'b0; wl_f <= 1'b0; rd_f <= 1'b0; vref_f <= 1'b0;
          if (start) begin state_q <= ST_CA; cnt <= phase_len(ST_CA); end
        end
        ST_CA: if (cnt <= 16'd1) begin ca_f <= 1'b1; state_q <= ST_CS; cnt <= phase_len(ST_CS); end
               else cnt <= cnt - 16'd1;
        ST_CS: if (cnt <= 16'd1) begin
                 cs_f <= 1'b1;
                 if (write_leveling_en) begin state_q <= ST_WL; cnt <= phase_len(ST_WL); end
                 else                   begin state_q <= ST_RD; cnt <= phase_len(ST_RD); end
               end else cnt <= cnt - 16'd1;
        ST_WL: if (cnt <= 16'd1) begin
                 wl_f <= 1'b1;
                 if (read_training_en) begin state_q <= ST_RD;   cnt <= phase_len(ST_RD);   end
                 else                  begin state_q <= ST_VREF; cnt <= phase_len(ST_VREF); end
               end else cnt <= cnt - 16'd1;
        ST_RD: if (cnt <= 16'd1) begin rd_f <= 1'b1; state_q <= ST_VREF; cnt <= phase_len(ST_VREF); end
               else cnt <= cnt - 16'd1;
        ST_VREF: if (cnt <= 16'd1) begin vref_f <= 1'b1; state_q <= ST_DONE; end
                 else cnt <= cnt - 16'd1;
        ST_DONE: state_q <= ST_DONE;
        default: state_q <= ST_IDLE;
      endcase
    end
  end

  always_comb begin
    ca_done        = ca_f;
    cs_done        = cs_f;
    wl_done        = wl_f;
    rd_done        = rd_f;
    vref_done      = vref_f;
    done           = (state_q == ST_DONE);
    training_error = 1'b0;   // no training-failure injection path in this abstraction
  end
endmodule
