//==============================================================================
// Component Name : ddr5_error_timing_par
// Type           : DDR5 Error Timing Parameter File
//==============================================================================


//1600 mhz frequency

//`timescale 1ns/1ps

`ifdef DDR5_FREQ_1600

  // INITIALIZATION TIMINGS

`define TINIT1 320
`define TINIT3 7
`define TINIT4 4
`define TINIT5 5
`define TXPR 2
`define TMRR 5
`define TMRR_P 2
`define TMRW 2
`define TMRD 5

  // NORMAL OPERATION TIMINGS

`define TRAS 0
`define TRCD 0
`define TRC 0
`define TWTRA 0
`define TWR 0
`define TRP 0
`define TCL 22
`define TCWL 16
`define TAA 0
`define TFAW 0
`define TRTP 0
`define TPPD 1

// BETWEEN COMMAND DELAYS

`define TCCD_L 0
`define TCCD_L_WR 0
`define TCCD_L_WR2 0
`define TCCD_S 0
`define TWTR_S 0
`define TWTR_L 0
`define TRTW 0
`define TRRD_S 0
`define TRRD_L 0
`define TPW_RESET 0

`define FAW_CMD_CYCLES 0
`define FAW_RRD_GAP 0
`define FAW_VIOLATION_GAP 0

`elsif DDR5_FREQ_2400

//for 2400 mhz (0.416ns)

`timescale 1ns/1ps

  // INITIALIZATION TIMINGS

`define TINIT1 320
`define TINIT3 7
`define TINIT4 4
`define TINIT5 5
`define TXPR 0
`define TMRR 0
`define TMRR_P 0
`define TMRW 0
`define TMRD 0

  // NORMAL OPERATION TIMINGS

`define TRAS 1
`define TRCD 0
`define TRC 0
`define TWTRA 0
`define TWR 0
`define TRP 0
`define TCL 40
`define TCWL 20
`define TAA 0
`define TFAW 0
`define TRTP 0
`define TPPD 0

// BETWEEN COMMAND DELAYS

`define TCCD_L 0
`define TCCD_L_WR 0
`define TCCD_L_WR2 0
`define TCCD_S 0
`define TWTR_S 0
`define TWTR_L 0
`define TRTW 0
`define TRRD_S 0
`define TRRD_L 0
`define TPW_RESET 0

`define FAW_CMD_CYCLES 0
`define FAW_RRD_GAP 0
`define FAW_VIOLATION_GAP 0

`elsif DDR5_FREQ_2800

//for 2800 mhz (0.357ns)

`timescale 1ns/1ps

  // INITIALIZATION TIMINGS

`define TINIT1 320
`define TINIT3 7
`define TINIT4 4
`define TINIT5 5
`define TXPR 0
`define TMRR 0
`define TMRR_P 0
`define TMRW 0
`define TMRD 0

  // NORMAL OPERATION TIMINGS

`define TRAS 0
`define TRCD 0
`define TRC 0
`define TWTRA 0
`define TWR 0
`define TRP 0
`define TCL 22
`define TCWL 16
`define TAA 0
`define TFAW 0
`define TRTP 0
`define TPPD 1

// BETWEEN COMMAND DELAYS

`define TCCD_L 0
`define TCCD_L_WR 0
`define TCCD_L_WR2 0
`define TCCD_S 0
`define TWTR_S 0
`define TWTR_L 0
`define TRTW 0
`define TRRD_S 0
`define TRRD_L 0
`define TPW_RESET 0

`define FAW_CMD_CYCLES 0
`define FAW_RRD_GAP 0
`define FAW_VIOLATION_GAP 0

`elsif DDR5_FREQ_3200

//for 3200 mhz (0.3125ns)

`timescale 1ns/1ps

  // INITIALIZATION TIMINGS

`define TINIT1 320
`define TINIT3 7
`define TINIT4 4
`define TINIT5 5
`define TXPR 2
`define TMRR 5
`define TMRR_P 2
`define TMRW 2
`define TMRD 5

  // NORMAL OPERATION TIMINGS

`define TRAS 0
`define TRCD 0
`define TRC 0
`define TWTRA 0
`define TWR 0
`define TRP 0
`define TCL 22
`define TCWL 16
`define TAA 0
`define TFAW 0
`define TRTP 0
`define TPPD 1
// BETWEEN COMMAND DELAYS

`define TCCD_L 0
`define TCCD_L_WR 0
`define TCCD_L_WR2 0
`define TCCD_S 0
`define TWTR_S 0
`define TWTR_L 0
`define TRTW 0
`define TRRD_S 0
`define TRRD_L 0
`define TPW_RESET 0

`define FAW_CMD_CYCLES 0
`define FAW_RRD_GAP 0
`define FAW_VIOLATION_GAP 0

`else

  // INITIALIZATION TIMINGS

`define TINIT1 320
`define TINIT3 7
`define TINIT4 4
`define TINIT5 5
`define TXPR 0
`define TMRR 0
`define TMRR_P 0
`define TMRW 0
`define TMRD 0

  // NORMAL OPERATION TIMINGS

`define TRAS 0
`define TRCD 0
`define TRC 0
`define TWTRA 0
`define TWR 0
`define TRP 0
`define TCL 0
`define TCWL 0
`define TAA 0
`define TFAW 0
`define TRTP 0
`define TPPD 1

// BETWEEN COMMAND DELAYS

`define TCCD_L 0
`define TCCD_L_WR 0
`define TCCD_L_WR2 0
`define TCCD_S 0
`define TWTR_S 0
`define TWTR_L 0
`define TRTW 0
`define TRRD_S 0
`define TRRD_L 0
`define TPW_RESET 0

`define FAW_CMD_CYCLES 0
`define FAW_RRD_GAP 0
`define FAW_VIOLATION_GAP 0

`endif

// BL32

`define BL32_SECOND_CMD 0

// POWERDOWN TIMING PARAMETERS

`define TCPDED 0
`define TPD 0
`define TXP 0
`define TACTPDEN 0
`define TPRPDEN 0
`define TREFI1 0
`define MAX_PD_CYCLES 0



