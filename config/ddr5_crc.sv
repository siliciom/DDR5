//==============================================================================
// Component Name : ddr5_crc8_64
// Type           : CRC Function
//==============================================================================

function bit [7:0] ddr5_crc8_64(
  input bit [63:0] data,
  input bit crc_corrupt_en
);

  bit [7:0] crc;

  crc[0] = data[63] ^ data[60] ^ data[56] ^ data[54] ^
           data[53] ^ data[52] ^ data[50] ^ data[49] ^
           data[48] ^ data[45] ^ data[43] ^ data[40] ^
           data[39] ^ data[35] ^ data[34] ^ data[31] ^
           data[30] ^ data[28] ^ data[23] ^ data[21] ^
           data[19] ^ data[18] ^ data[16] ^ data[14] ^
           data[12] ^ data[8]  ^ data[7]  ^ data[6]  ^
           data[0];

  crc[1] = data[63] ^ data[61] ^ data[60] ^ data[57] ^
           data[56] ^ data[55] ^ data[52] ^ data[51] ^
           data[48] ^ data[46] ^ data[45] ^ data[44] ^
           data[43] ^ data[41] ^ data[39] ^ data[36] ^
           data[34] ^ data[32] ^ data[30] ^ data[29] ^
           data[28] ^ data[24] ^ data[23] ^ data[22] ^
           data[21] ^ data[20] ^ data[18] ^ data[17] ^
           data[16] ^ data[15] ^ data[14] ^ data[13] ^
           data[12] ^ data[9]  ^ data[6]  ^ data[1] ^
           data[0];

  crc[2] = data[63] ^ data[62] ^ data[61] ^ data[60] ^
           data[58] ^ data[57] ^ data[54] ^ data[50] ^
           data[48] ^ data[47] ^ data[46] ^ data[44] ^
           data[43] ^ data[42] ^ data[39] ^ data[37] ^
           data[34] ^ data[33] ^ data[29] ^ data[28] ^
           data[25] ^ data[24] ^ data[22] ^ data[17] ^
           data[15] ^ data[13] ^ data[12] ^ data[10] ^
           data[8]  ^ data[6]  ^ data[2]  ^ data[1] ^
           data[0];

  crc[3] = data[63] ^ data[62] ^ data[61] ^ data[59] ^
           data[58] ^ data[55] ^ data[51] ^ data[49] ^
           data[48] ^ data[47] ^ data[45] ^ data[44] ^
           data[43] ^ data[40] ^ data[38] ^ data[35] ^
           data[34] ^ data[30] ^ data[29] ^ data[26] ^
           data[25] ^ data[23] ^ data[18] ^ data[16] ^
           data[14] ^ data[13] ^ data[11] ^ data[9]  ^
           data[7]  ^ data[3]  ^ data[2]  ^ data[1];

  crc[4] = data[63] ^ data[62] ^ data[60] ^ data[59] ^
           data[56] ^ data[52] ^ data[50] ^ data[49] ^
           data[48] ^ data[46] ^ data[45] ^ data[44] ^
           data[41] ^ data[39] ^ data[36] ^ data[35] ^
           data[31] ^ data[30] ^ data[27] ^ data[26] ^
           data[24] ^ data[19] ^ data[17] ^ data[15] ^
           data[14] ^ data[12] ^ data[10] ^ data[8]  ^
           data[4]  ^ data[3]  ^ data[2];

  crc[5] = data[63] ^ data[61] ^ data[60] ^ data[57] ^
           data[53] ^ data[51] ^ data[50] ^ data[49] ^
           data[47] ^ data[46] ^ data[45] ^ data[42] ^
           data[40] ^ data[37] ^ data[36] ^ data[32] ^
           data[31] ^ data[28] ^ data[27] ^ data[25] ^
           data[20] ^ data[18] ^ data[16] ^ data[15] ^
           data[13] ^ data[11] ^ data[9]  ^ data[5]  ^
           data[4]  ^ data[3];

  crc[6] = data[62] ^ data[61] ^ data[58] ^ data[54] ^
           data[52] ^ data[51] ^ data[50] ^ data[48] ^
           data[47] ^ data[46] ^ data[43] ^ data[41] ^
           data[38] ^ data[37] ^ data[33] ^ data[32] ^
           data[29] ^ data[28] ^ data[26] ^ data[21] ^
           data[19] ^ data[17] ^ data[16] ^ data[14] ^
           data[12] ^ data[10] ^ data[6]  ^ data[5]  ^
           data[4];

  crc[7] = data[63] ^ data[62] ^ data[59] ^ data[55] ^
           data[53] ^ data[52] ^ data[51] ^ data[49] ^
           data[48] ^ data[47] ^ data[44] ^ data[42] ^
           data[39] ^ data[38] ^ data[34] ^ data[33] ^
           data[30] ^ data[29] ^ data[27] ^ data[22] ^
           data[20] ^ data[18] ^ data[17] ^ data[15] ^
           data[13] ^ data[11] ^ data[7]  ^ data[6]  ^
           data[5];

  if (crc_corrupt_en) begin
    crc[0] = ~crc[0];
  end

  return crc;

endfunction
