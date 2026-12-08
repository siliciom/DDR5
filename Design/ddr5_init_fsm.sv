`timescale 1ps/1ps

// DDR5 power-up / initialization sequencer (JESD79-5 §3.3). Models the ordered
// init phases: RESET_n LOW stabilisation (tINIT1), CS_n LOW window (tINIT3), CS_n
// handshake (tINIT4), mode-register programming (MR13/MR0/... — N_MRW writes), MPC
// DLL reset, ZQ calibration (start+latch, gated by the ZQ pin and completion), and
// training, before asserting init_done. Phase durations are PARAMETERS and are
// sim-scaled: the real JESD79-5 values (tINIT1=200us, tINIT3=4ms, tINIT4=2us) would
// make simulation unusable. The ZQ and training handshakes are preserved exactly so
// the surrounding DUT sequencing is unchanged.
module ddr5_init_fsm #(
  parameter int unsigned T_INIT1 = 64,    // RESET_n LOW stabilisation (nCK)
  parameter int unsigned T_INIT3 = 2048,  // CS_n LOW after RESET_n HIGH (nCK)
  parameter int unsigned T_INIT4 = 32,    // CS_n handshake window (nCK)
  parameter int unsigned N_MRW   = 8      // mode-register writes issued during init
) (
  input  logic ck,
  input  logic reset_n,
  input  logic zq_present,
  input  logic zq_complete,
  input  logic training_done,
  output logic init_done,
  output logic issue_mrw,
  output logic issue_mpc,
  output logic issue_zq,
  output logic issue_training
);
  typedef enum logic [3:0] {
    S_RESET, S_INIT1, S_INIT3, S_INIT4, S_MRW, S_DLL, S_ZQ, S_TRAIN, S_READY
  } state_t;
  state_t state_q;
  logic [31:0] count_q;

  always_ff @(posedge ck or negedge reset_n) begin
    if (!reset_n) begin
      state_q <= S_RESET;
      count_q <= '0;
    end else begin
      case (state_q)
        S_RESET: begin state_q <= S_INIT1; count_q <= '0; end
        // tINIT1: RESET_n LOW stabilisation period
        S_INIT1: if (count_q >= T_INIT1-1) begin state_q <= S_INIT3; count_q <= '0; end
                 else count_q <= count_q + 1'b1;
        // tINIT3: CS_n held LOW after RESET_n de-asserted
        S_INIT3: if (count_q >= T_INIT3-1) begin state_q <= S_INIT4; count_q <= '0; end
                 else count_q <= count_q + 1'b1;
        // tINIT4: CS_n handshake window
        S_INIT4: if (count_q >= T_INIT4-1) begin state_q <= S_MRW; count_q <= '0; end
                 else count_q <= count_q + 1'b1;
        // Mode-register programming: MR13 (tCCD/tDLLK), MR0, ... (N_MRW writes)
        S_MRW:   if (count_q >= N_MRW-1) begin state_q <= S_DLL; count_q <= '0; end
                 else count_q <= count_q + 1'b1;
        // MPC DLL reset
        S_DLL:   begin state_q <= S_ZQ; count_q <= '0; end
        // ZQ calibration (start + latch), gated by the ZQ pin and completion
        S_ZQ:    if (zq_present && zq_complete) begin state_q <= S_TRAIN; count_q <= '0; end
        // Training (CA/CS/WL/RD/Vref)
        S_TRAIN: if (training_done) state_q <= S_READY;
        S_READY: state_q <= S_READY;
        default: state_q <= S_RESET;
      endcase
    end
  end

  always_comb begin
    init_done      = (state_q == S_READY);
    issue_mrw      = (state_q == S_MRW);
    issue_mpc      = (state_q == S_DLL) || (state_q == S_TRAIN);
    issue_zq       = (state_q == S_ZQ);
    issue_training = (state_q == S_TRAIN);
  end
endmodule
