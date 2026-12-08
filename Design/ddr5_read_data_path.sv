`timescale 1ps/1ps

module ddr5_read_data_path (
  input  logic [127:0] data_i,
  input  logic [5:0]   beat_i,
  input  logic [3:0]   burst_col_i,  // burst-ordered byte index from ddr5_burst_controller
  input  logic         valid_i,
  output logic [7:0]   data_o
);

  always_comb begin
    data_o = 8'h00;
    if (valid_i) data_o = data_i[burst_col_i * 8 +: 8];
  end
endmodule

