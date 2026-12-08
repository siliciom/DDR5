`timescale 1ps/1ps
// ============================================================================
// DDR5 SDRAM x8 RTL
// Module: ddr5_crc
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
// PURPOSE: Write-data CRC checker for DDR5.
// When CRC mode is enabled in MR50[0], the host appends 2 extra CRC bytes
// after every BL16 write burst. We compute the CRC of the received data and
// compare it against those bytes. A mismatch means the write data was corrupted
// in transit (e.g. noise on the DQ bus), and we raise alert_n.
//
// CRC-8 checker over one DDR5 write-CRC group (8 UI × 8 DQ = 64 data bits).
// Polynomial: X^8+X^2+X+1 (ATM-8 HEC, 0x07) per JESD79-5 Section 8.
// Usage: instantiate once per CRC group per BL16 burst (2 instances for BL16).
//   data_i   — 64-bit assembled group (write_fifo_data[63:0] or [127:64])
//   crc_recv — 8-bit CRC byte received from the host on the DQ bus
//   crc_o    — computed CRC (for diagnostic visibility)
//   error    — asserted when enabled and crc_o != crc_recv
module ddr5_crc (
  input  logic        enable,    // 1 = CRC checking active (MR50[0]=1 and burst done)
  input  logic [63:0] data_i,    // 64 bits of write data (one half of BL16 burst)
  input  logic [7:0]  crc_recv,  // CRC byte the host sent after the burst
  output logic [7:0]  crc_o,     // CRC we computed over data_i
  output logic        error      // 1 = CRC mismatch, write data is suspect
);
  // crc8_jedec: DDR5 write-CRC generator per JESD79-5 Section 8.
  // Standard JEDEC CRC-8 parity matrix over a 64-bit group — the SAME
  // equations the testbench ddr5_crc8_64() uses, so the DUT and TB agree.
  // Polynomial X^8+X^2+X+1 realised as a parallel XOR tree (the form DDR4/DDR5
  // define for write-data CRC) rather than the earlier bit-serial 0x07 LFSR.
  function automatic logic [7:0] crc8_jedec(input logic [63:0] d);
    logic [7:0] c;
    begin
      c[0] = d[63]^d[60]^d[56]^d[54]^d[53]^d[52]^d[50]^d[49]^d[48]^d[45]^d[43]^
             d[40]^d[39]^d[35]^d[34]^d[31]^d[30]^d[28]^d[23]^d[21]^d[19]^d[18]^
             d[16]^d[14]^d[12]^d[8] ^d[7] ^d[6] ^d[0];
      c[1] = d[63]^d[61]^d[60]^d[57]^d[56]^d[55]^d[52]^d[51]^d[48]^d[46]^d[45]^
             d[44]^d[43]^d[41]^d[39]^d[36]^d[34]^d[32]^d[30]^d[29]^d[28]^d[24]^
             d[23]^d[22]^d[21]^d[20]^d[18]^d[17]^d[16]^d[15]^d[14]^d[13]^d[12]^
             d[9] ^d[6] ^d[1] ^d[0];
      c[2] = d[63]^d[62]^d[61]^d[60]^d[58]^d[57]^d[54]^d[50]^d[48]^d[47]^d[46]^
             d[44]^d[43]^d[42]^d[39]^d[37]^d[34]^d[33]^d[29]^d[28]^d[25]^d[24]^
             d[22]^d[17]^d[15]^d[13]^d[12]^d[10]^d[8] ^d[6] ^d[2] ^d[1] ^d[0];
      c[3] = d[63]^d[62]^d[61]^d[59]^d[58]^d[55]^d[51]^d[49]^d[48]^d[47]^d[45]^
             d[44]^d[43]^d[40]^d[38]^d[35]^d[34]^d[30]^d[29]^d[26]^d[25]^d[23]^
             d[18]^d[16]^d[14]^d[13]^d[11]^d[9] ^d[7] ^d[3] ^d[2] ^d[1];
      c[4] = d[63]^d[62]^d[60]^d[59]^d[56]^d[52]^d[50]^d[49]^d[48]^d[46]^d[45]^
             d[44]^d[41]^d[39]^d[36]^d[35]^d[31]^d[30]^d[27]^d[26]^d[24]^d[19]^
             d[17]^d[15]^d[14]^d[12]^d[10]^d[8] ^d[4] ^d[3] ^d[2];
      c[5] = d[63]^d[61]^d[60]^d[57]^d[53]^d[51]^d[50]^d[49]^d[47]^d[46]^d[45]^
             d[42]^d[40]^d[37]^d[36]^d[32]^d[31]^d[28]^d[27]^d[25]^d[20]^d[18]^
             d[16]^d[15]^d[13]^d[11]^d[9] ^d[5] ^d[4] ^d[3];
      c[6] = d[62]^d[61]^d[58]^d[54]^d[52]^d[51]^d[50]^d[48]^d[47]^d[46]^d[43]^
             d[41]^d[38]^d[37]^d[33]^d[32]^d[29]^d[28]^d[26]^d[21]^d[19]^d[17]^
             d[16]^d[14]^d[12]^d[10]^d[6] ^d[5] ^d[4];
      c[7] = d[63]^d[62]^d[59]^d[55]^d[53]^d[52]^d[51]^d[49]^d[48]^d[47]^d[44]^
             d[42]^d[39]^d[38]^d[34]^d[33]^d[30]^d[29]^d[27]^d[22]^d[20]^d[18]^
             d[17]^d[15]^d[13]^d[11]^d[7] ^d[6] ^d[5];
      crc8_jedec = c;
    end
  endfunction

  // Combinational: compute the JEDEC CRC over the 64-bit group and compare.
  always_comb begin
    crc_o = crc8_jedec(data_i);
    // Only flag an error when CRC checking is enabled AND result doesn't match
    error = enable && (crc_o != crc_recv);
  end
endmodule

