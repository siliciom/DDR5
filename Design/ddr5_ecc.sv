`timescale 1ps/1ps
// ============================================================================
// DDR5 SDRAM x8 RTL
// Module: ddr5_ecc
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
// PURPOSE: SEC-DED (Single-Error Correct, Double-Error Detect) ECC engine.
// Every time a 64-bit word is read back from the memory array, it passes
// through here. If one bit flipped (e.g. due to a cosmic ray), we fix it
// automatically. If two bits flipped we cannot fix it but we detect it.
// The algorithm used is a Hamming(72,64) code: 64 data bits + 8 check bits.
module ddr5_ecc (
  input  logic [63:0] data_i,     // 64-bit data read from memory array
  input  logic [7:0]  ecc_i,      // 8-bit ECC check bits stored alongside data
  output logic [63:0] data_o,     // Corrected 64-bit data output (1-bit fix applied)
  output logic [7:0]  ecc_o,      // Fresh ECC computed over data_i (for write path)
  output logic        single_error,// 1 = one bit was wrong, we fixed it in data_o
  output logic        double_error,// 1 = two bits wrong, data_o is UNRELIABLE
  output logic [6:0]  syndrome    // Which bit position is bad (0 = no error)
);
  // Functional SEC-DED-style helper used by the project model. It is an RTL
  // abstraction and must be replaced/closed against the exact device ECC
  // behavior before claiming silicon-level ECC equivalence.

  // encode(): compute the 8 ECC check bits for a given 64-bit data word.
  // Positions that are powers-of-2 (1,2,4,8,16,32,64) are parity bits.
  // All other positions hold data bits. The 72nd position is overall parity.
  function automatic logic [7:0] encode(input logic [63:0] data_in);
    logic [71:0] cw;       // 72-bit codeword = 64 data + 7 parity + 1 overall
    logic parity;
    integer pos, di, p;
    begin
      cw = '0;
      di = 0;
      // Step 1: place data bits at non-power-of-2 positions
      for (pos = 1; pos <= 71; pos = pos + 1) begin
        if ((pos & (pos-1)) != 0) begin // non-power-of-2 → data position
          cw[pos-1] = data_in[di];
          di = di + 1;
        end
      end
      // Step 2: compute the 7 Hamming parity bits (p0..p6)
      for (p = 0; p < 7; p = p + 1) begin
        parity = 1'b0;
        // XOR all codeword bits whose position has bit-p set
        for (pos = 1; pos <= 71; pos = pos + 1)
          if (((pos >> p) & 1) != 0) parity = parity ^ cw[pos-1];
        cw[(1 << p)-1] = parity; // write parity into power-of-2 slot
      end
      // Step 3: overall parity bit covers all 71 bits (detects double errors)
      parity = 1'b0;
      for (pos = 0; pos < 71; pos = pos + 1) parity = parity ^ cw[pos];
      cw[71] = parity;
      // Return the 8 parity/check bits at their power-of-2 positions plus
      // the overall parity bit. cw[7:0] mixes data and parity bits; we must
      // extract only the actual check bits so the decoder can place them back
      // at the correct codeword positions (1,2,4,8,16,32,64,72).
      encode = {cw[71], cw[63], cw[31], cw[15], cw[7], cw[3], cw[1], cw[0]};
    end
  endfunction

  logic [71:0] codeword;    // reassembled 72-bit codeword from data_i + ecc_i
  logic overall_parity;     // XOR of all 72 codeword bits
  logic [6:0] syndrome_next;// computed syndrome; non-zero → error at that bit position
  logic parity_check;       // scratch variable for per-bit parity accumulation
  integer pos, di, p;       // loop variables (module scope, single always_comb owner)

  // Combinational ECC check: reassemble codeword, compute syndrome, correct/flag.
  always_comb begin
    // --- Reassemble the 72-bit codeword from inputs ---
    di = 0;
    // Place the 64 data bits back at non-power-of-2 positions
    for (pos = 1; pos <= 71; pos = pos + 1) begin
      if ((pos & (pos-1)) != 0) begin
        codeword[pos-1] = data_i[di];
        di = di + 1;
      end
    end
    // Place the 7 Hamming parity bits at power-of-2 positions
    for (p = 0; p < 7; p = p + 1) codeword[(1 << p)-1] = ecc_i[p];
    codeword[71] = ecc_i[7]; // overall parity bit at position 72

    // --- Compute syndrome (7 parity checks) ---
    // syndrome[p]=1 means parity group p disagrees → syndrome value = error position
    syndrome_next = '0;
    for (p = 0; p < 7; p = p + 1) begin
      parity_check = 1'b0;
      for (pos = 1; pos <= 71; pos = pos + 1)
        if (((pos >> p) & 1) != 0) parity_check = parity_check ^ codeword[pos-1];
      syndrome_next[p] = parity_check;
    end

    // Overall parity: XOR all 72 bits; should be 0 if no error or 1 if odd errors
    overall_parity = 1'b0;
    for (pos = 0; pos < 72; pos = pos + 1) overall_parity = overall_parity ^ codeword[pos];

    syndrome = syndrome_next;
    single_error = 1'b0;
    double_error = 1'b0;

    if ((syndrome_next != 0) && overall_parity) begin
      // Single-bit error: syndrome points to the bad position, overall parity is odd.
      // Correct only data-bit positions. Parity-bit correction does not affect
      // data_o, so there is no need to write an otherwise unused codeword bit.
      if ((syndrome_next <= 7'd71) &&
          ((syndrome_next & (syndrome_next - 7'd1)) != 0)) begin
        codeword[syndrome_next-1] = ~codeword[syndrome_next-1]; // flip the bad bit
      end
      single_error = 1'b1;
    end else if ((syndrome_next == 0) && overall_parity) begin
      // Overall parity error is reported; it is not part of data_o.
      // syndrome=0 + bad overall parity = error is in the overall parity bit itself
      single_error = 1'b1;
    end else if ((syndrome_next != 0) && !overall_parity) begin
      // syndrome non-zero + overall parity OK = two bits flipped, uncorrectable
      double_error = 1'b1;
    end
    // No error case: syndrome=0, overall_parity=0 → data_o = data_i unchanged

    // --- Extract corrected data bits back out of codeword ---
    data_o = '0;
    di = 0;
    for (pos = 1; pos <= 71; pos = pos + 1) begin
      if ((pos & (pos-1)) != 0) begin
        data_o[di] = codeword[pos-1];
        di = di + 1;
      end
    end
    ecc_o = encode(data_i); // fresh ECC for the write path (stores correct ECC)
  end
endmodule

