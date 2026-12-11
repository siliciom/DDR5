//==============================================================================
// Component Name : ddr5_timingpar
// Type           : DDR5 Timing Parameter File
//==============================================================================

//------------------------------------------------------------------------------
// 1600 MHz Frequency
//------------------------------------------------------------------------------

`ifdef DDR5_FREQ_1600

// INITIALIZATION TIMINGS

`define TINIT1 320   // Minimum RESET_n LOW time after completion of voltage
`define TINIT3 7     // Minimum CS_n LOW time after RESET_n HIGH
`define TINIT4 4     // Minimum time for DRAM to register EXIT on CS_n
`define TINIT5 3     // Minimum cycles required after CS_n HIGH
`define TXPR 5       // Minimum time from exit reset to first valid configuration command
`define TMRR 23      // Mode Register Read command period
`define TMRR_P 8     // Mode Register Read Pattern to Mode Register Read Pattern command spacing
`define TMRW 8       // Mode Register Write command period
`define TMRD 23      // Mode Register Set command delay

// NORMAL OPERATION TIMINGS

`define TRAS 52      // ACTIVE to PRECHARGE command
`define TRCD 22      // ACTIVATE to READ or WRITE command
`define TRC 74       // ACTIVE to ACTIVE/AUTO REFRESH command period
`define TWTRA (`TWR - `TRTP) // Internal WRITE to READ command delay
`define TWR 48       // WRITE recovery time
`define TRP 22       // PRECHARGE command period
`define TCL 22       // Read CAS latency
`define TCWL 20      // Write CAS latency
`define TAA 22       // Internal READ command to first data
`define TFAW 32      // Four Activate Window
`define TRTP 12      // Internal READ to PRECHARGE delay
`define TPPD 2       // PRECHARGE to PRECHARGE delay

// CAS COMMAND TO COMMAND DELAYS

`define TCCD_L 8       // CAS_n to CAS_n delay (Same BG), READ to READ
`define TCCD_L_WR 16   // WRITE CAS_n to WRITE CAS_n (Same BG)
`define TCCD_L_WR2 32  // WRITE CAS_n to WRITE CAS_n (Same BG)
`define TCCD_S 8       // CAS_n to CAS_n delay (Different BG), READ to READ and WRITE to WRITE
`define TWTR_S 4       // Internal WRITE to READ command delay (Different BG)
`define TWTR_L 16      // Internal WRITE to READ command delay (Same BG)
`define TRTW 15        // Internal READ to WRITE command delay
`define TRRD_S 8       // ACTIVE bank to ACTIVE bank command (Different BG)
`define TRRD_L 8       // ACTIVE bank to ACTIVE bank command (Same BG)
`define TPW_RESET 1600 // Power-up reset timing parameter

`define FAW_CMD_CYCLES 3
`define FAW_RRD_GAP (`TRRD_S - `FAW_CMD_CYCLES)
`define FAW_VIOLATION_GAP ((`TFAW - 1) - (3 * `TRRD_S) - `FAW_CMD_CYCLES)

//------------------------------------------------------------------------------
// 2400 MHz Frequency
//------------------------------------------------------------------------------

`elsif DDR5_FREQ_2400

// INITIALIZATION TIMINGS

`define TINIT1 320
`define TINIT3 7
`define TINIT4 2048
`define TINIT5 5
`define TXPR 5
`define TMRR 23
`define TMRR_P 8
`define TMRW 8
`define TMRD 23

// NORMAL OPERATION TIMINGS

`define TRAS 77
`define TRCD 39
`define TRC 111
`define TWTRA (`TWR - `TRTP)
`define TWR 72
`define TRP 34
`define TCL 40
`define TCWL 38
`define TAA 34
`define TFAW 32
`define TRTP 12
`define TPPD 2

// CAS COMMAND TO COMMAND DELAYS

`define TCCD_L 8
`define TCCD_L_WR 49
`define TCCD_L_WR2 16
`define TCCD_S 8
`define TWTR_S 6
`define TWTR_L 24
`define TRTW 15
`define TRRD_S 8
`define TRRD_L 8
`define TPW_RESET 416

`define FAW_CMD_CYCLES 3
`define FAW_RRD_GAP (`TRRD_S - `FAW_CMD_CYCLES)
`define FAW_VIOLATION_GAP ((`TFAW - 1) - (3 * `TRRD_S) - `FAW_CMD_CYCLES)

//------------------------------------------------------------------------------
// 2800 MHz Frequency
//------------------------------------------------------------------------------

`elsif DDR5_FREQ_2800

// INITIALIZATION TIMINGS

`define TINIT1 320
`define TINIT3 7
`define TINIT4 4
`define TINIT5 3
`define TXPR 5
`define TMRR 23
`define TMRR_P 8
`define TMRW 8
`define TMRD 23

// NORMAL OPERATION TIMINGS

`define TRAS 90
`define TRCD 40
`define TRC 127
`define TWTRA (`TWR - `TRTP)
`define TWR 72
`define TRP 40
`define TCL 22
`define TCWL 20
`define TAA 40
`define TFAW 32
`define TRTP 21
`define TPPD 2

// CAS COMMAND TO COMMAND DELAYS

`define TCCD_L 8
`define TCCD_L_WR 32
`define TCCD_L_WR2 16
`define TCCD_S 8
`define TWTR_S 4
`define TWTR_L 16
`define TRTW 15
`define TRRD_S 8
`define TRRD_L 8
`define TPW_RESET 416

`define FAW_CMD_CYCLES 3
`define FAW_RRD_GAP (`TRRD_S - `FAW_CMD_CYCLES)
`define FAW_VIOLATION_GAP ((`TFAW - 1) - (3 * `TRRD_S) - `FAW_CMD_CYCLES)

//------------------------------------------------------------------------------
// 3200 MHz Frequency
//------------------------------------------------------------------------------

`elsif DDR5_FREQ_3200

// INITIALIZATION TIMINGS

`define TINIT1 320
`define TINIT3 7
`define TINIT4 4
`define TINIT5 3
`define TXPR 5
`define TMRR 23
`define TMRR_P 8
`define TMRW 8
`define TMRD 23

// NORMAL OPERATION TIMINGS

`define TRAS 102
`define TRCD 40
`define TRC 148
`define TWTRA (`TWR - `TRTP)
`define TWR 72
`define TRP 40
`define TCL 22
`define TCWL 20
`define TAA 40
`define TFAW 32
`define TRTP 21
`define TPPD 2

// CAS COMMAND TO COMMAND DELAYS

`define TCCD_L 8
`define TCCD_L_WR 32
`define TCCD_L_WR2 16
`define TCCD_S 8
`define TWTR_S 4
`define TWTR_L 16
`define TRTW 15
`define TRRD_S 8
`define TRRD_L 8
`define TPW_RESET 416

`define FAW_CMD_CYCLES 3
`define FAW_RRD_GAP (`TRRD_S - `FAW_CMD_CYCLES)
`define FAW_VIOLATION_GAP ((`TFAW - 1) - (3 * `TRRD_S) - `FAW_CMD_CYCLES)

//------------------------------------------------------------------------------
// Default Frequency Configuration
//------------------------------------------------------------------------------

`else

// INITIALIZATION TIMINGS

`define TINIT1 320
`define TINIT3 7
`define TINIT4 4
`define TINIT5 3
`define TXPR 5
`define TMRR 23
`define TMRR_P 8
`define TMRW 8
`define TMRD 23

// NORMAL OPERATION TIMINGS

`define TRAS 52
`define TRCD 22
`define TRC 74
`define TWTRA (`TWR - `TRTP)
`define TWR 48
`define TRP 22
`define TCL 22
`define TCWL 20
`define TAA 22
`define TFAW 32
`define TRTP 12
`define TPPD 2

// CAS COMMAND TO COMMAND DELAYS

`define TCCD_L 8
`define TCCD_L_WR 16
`define TCCD_L_WR2 32
`define TCCD_S 8
`define TWTR_S 4
`define TWTR_L 16
`define TRTW 15
`define TRRD_S 8
`define TRRD_L 8
`define TPW_RESET 1600

`define FAW_CMD_CYCLES 3
`define FAW_RRD_GAP (`TRRD_S - `FAW_CMD_CYCLES)
`define FAW_VIOLATION_GAP ((`TFAW - 1) - (3 * `TRRD_S) - `FAW_CMD_CYCLES)

`endif

// BL32 TIMING PARAMETER

`define BL32_SECOND_CMD 8 // Delay between two BL32 commands

// POWER-DOWN TIMING PARAMETERS

`define TCPDED 8
`define TPD 8
`define TXP 8
`define TACTPDEN 2 // ACT command to Power-Down Entry command
`define TPRPDEN 2 // PREab, PREsb or PREpb to Power-Down Entry command
`define TREFI1 4
`define MAX_PD_CYCLES (5 * `TREFI1)
