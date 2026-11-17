//1600 mhz frquency 

//`timescale 1ns/1ps

`ifdef DDR5_FREQ_1600

  // INITILIZATION TIMINGS

`define TINIT1 320 //Minimum RESET_n LOW time after completion of voltage 

`define  TINIT3 7 //Minimum CS_n LOW time after RESET_n HIGH

`define  TINIT4 4 //Minimum time for DRAM to register EXIT on CS_n

`define  TINIT5 5 //Minimum cycles required after CS_n HIGH

`define  TXPR 5 //Minimum time from exit reset to 1st valid configuration command

`define  TMRR 23  // Mode Register Read command period

`define  TMRR_P 8 // Mode Register Read Pattern to Mode Register Read Pattern cmd spacing

`define  TMRW 8 // Mode Register Write command period

`define  TMRD 23 //Mode Register Set command delay

  // NORMAL OPERATION TIMINGS  

`define TRAS 52 //ACTIVEto precharge command

`define TRCD 22  //Activate to READ or WRITE command

`define TRC  74    //ACTIVE to ACTIVE/AutoRefresh commandperiod

`define TWTRA (`TWR-`TRTP) //36 NEED TO SEE  //Internal Write to Read Command Delay

`define TWR 48 //Write recovery time

`define TRP 22 //PRECHARGE command period

`define TCL 22  //read cas latency 

`define TCWL 20 // Write  cas Latency

`define TAA  22 //internal read cmd to first data

`define TFAW 32 //Four Activate Window 

`define TRTP 12 //Internal READ to PRECHARGE Delay

`define TPPD 2 // PRECHARGE to PRECHARGE Delay

// for btw to cmd delays

`define TCCD_L 8 // CAS_n to CAS_n Delay (Same BG) rd to rd 

`define TCCD_L_WR 16 //WRITE CAS_n to WRITE CAS_n (Same BG)

`define TCCD_L_WR2 32 //WRITE CAS_n to WRITE CAS_n (Same BG)//////////

`define TCCD_S 	8  // CAS_n to CAS_n Delay (Diff BG) rd to rd and wr to wr

`define TWTR_S 4  //Internal Write to Read Command Delay

`define TWTR_L 16  //Internal Write to Read Command Delay

`define TRTW 15  //Internal Read to Write Command Delay

`define TRRD_S 8    //ACTIVE bankA to ACTIVE bankB command(Diff BG)

`define TRRD_L 8   //ACTIVE bankA to ACTIVE bankB command (same BG)

`define TPW_RESET 1600   //ACTIVE bankA to ACTIVE bankB command (same BG)


`define FAW_CMD_CYCLES 3

`define FAW_RRD_GAP (`TRRD_S - `FAW_CMD_CYCLES)

`define FAW_VIOLATION_GAP ((`TFAW - 1) - (3 * `TRRD_S) - `FAW_CMD_CYCLES)
 
`elsif DDR5_FREQ_2400

//for 2400 mhz(0.416ns)

`timescale 1ns/1ps

   // INITILIZATION TIMINGS 0.416 tp

`define TINIT1 320 //Minimum RESET_n LOW time after completion of voltage 

`define  TINIT3 7 //Minimum CS_n LOW time after RESET_n HIGH

`define  TINIT4 4 //Minimum time for DRAM to register EXIT on CS_n

`define  TINIT5 5 //Minimum cycles required after CS_n HIGH

`define  TXPR 5 //Minimum time from exit reset to 1st valid configuration command

`define  TMRR 23  // Mode Register Read command period

`define  TMRR_P 8 // Mode Register Read Pattern to Mode Register Read Pattern cmd spacing

`define  TMRW 8 // Mode Register Write command period

`define  TMRD 23 //Mode Register Set command delay

  // NORMAL OPERATION TIMINGS  

`define TRAS 77 //ACTIVEto precharge command

`define TRCD  34 //Activate to READ or WRITE command

`define TRC  111    //ACTIVE to ACTIVE/AutoRefresh commandperiod

`define TWTRA (`TWR -`TRTP) //36 NEED TO SEE  //Internal Write to Read Command Delay

`define TWR 72 //Write recovery time

`define TRP 34 //PRECHARGE command period

`define TCL 22  //read cas latency 

`define TCWL 20 // Write  cas Latency

`define TAA  34 //internal read cmd to first data

`define TFAW 32 //Four Activate Window 

`define TRTP 12 //Internal READ to PRECHARGE Delay

`define TPPD 2 // PRECHARGE to PRECHARGE Delay

// for btw to cmd delays

`define TCCD_L 8 // CAS_n to CAS_n Delay (Same BG) rd to rd 

`define TCCD_L_WR 32 //WRITE CAS_n to WRITE CAS_n (Same BG)

`define TCCD_L_WR2 16 //WRITE CAS_n to WRITE CAS_n (Same BG)//////////

`define TCCD_S 	8  // CAS_n to CAS_n Delay (Diff BG) rd to rd and wr to wr

`define TWTR_S 4  //Internal Write to Read Command Delay

`define TWTR_L 16  //Internal Write to Read Command Delay

`define TRTW 15  //Internal Read to Write Command Delay

`define TRRD_S 8    //ACTIVE bankA to ACTIVE bankB command(Diff BG)

`define TRRD_L 8   //ACTIVE bankA to ACTIVE bankB command (same BG)

`define TPW_RESET 416 //   


`define FAW_CMD_CYCLES 3

`define FAW_RRD_GAP (`TRRD_S - `FAW_CMD_CYCLES)

`define FAW_VIOLATION_GAP ((`TFAW - 1) - (3 * `TRRD_S) - `FAW_CMD_CYCLES)
 
 
`elsif DDR5_FREQ_2800

//for 2800 mhz(0.357ns)

`timescale 1ns/1ps

   // INITILIZATION TIMINGS 0.416 tp

`define TINIT1 320 //Minimum RESET_n LOW time after completion of voltage 

`define  TINIT3 7 //Minimum CS_n LOW time after RESET_n HIGH

`define  TINIT4 4 //Minimum time for DRAM to register EXIT on CS_n

`define  TINIT5 5 //Minimum cycles required after CS_n HIGH

`define  TXPR 5 //Minimum time from exit reset to 1st valid configuration command

`define  TMRR 23  // Mode Register Read command period

`define  TMRR_P 8 // Mode Register Read Pattern to Mode Register Read Pattern cmd spacing

`define  TMRW 8 // Mode Register Write command period

`define  TMRD 23 //Mode Register Set command delay

  // NORMAL OPERATION TIMINGS  

`define TRAS 90 //ACTIVEto precharge command

`define TRCD 40  //Activate to READ or WRITE command

`define TRC  127    //ACTIVE to ACTIVE/AutoRefresh commandperiod

`define TWTRA (`TWR -`TRTP) //36 NEED TO SEE  //Internal Write to Read Command Delay

`define TWR 72 //Write recovery time

`define TRP 40 //PRECHARGE command period

`define TCL 22  //read cas latency 

`define TCWL 20 // Write  cas Latency

`define TAA  40 //internal read cmd to first data

`define TFAW 32 //Four Activate Window 

`define TRTP 21 //Internal READ to PRECHARGE Delay

`define TPPD 2 // PRECHARGE to PRECHARGE Delay

// for btw to cmd delays

`define TCCD_L 8 // CAS_n to CAS_n Delay (Same BG) rd to rd 

`define TCCD_L_WR 32 //WRITE CAS_n to WRITE CAS_n (Same BG)

`define TCCD_L_WR2 16 //WRITE CAS_n to WRITE CAS_n (Same BG)//////////

`define TCCD_S 	8  // CAS_n to CAS_n Delay (Diff BG) rd to rd and wr to wr

`define TWTR_S 4  //Internal Write to Read Command Delay

`define TWTR_L 16  //Internal Write to Read Command Delay

`define TRTW 15  //Internal Read to Write Command Delay

`define TRRD_S 8    //ACTIVE bankA to ACTIVE bankB command(Diff BG)

`define TRRD_L 8   //ACTIVE bankA to ACTIVE bankB command (same BG)

`define TPW_RESET 416 //   


`define FAW_CMD_CYCLES 3

`define FAW_RRD_GAP (`TRRD_S - `FAW_CMD_CYCLES)

`define FAW_VIOLATION_GAP ((`TFAW - 1) - (3 * `TRRD_S) - `FAW_CMD_CYCLES)
 
`elsif DDR5_FREQ_3200

//for 3200 mhz(0.3125)

`timescale 1ns/1ps

   // INITILIZATION TIMINGS 0.416 tp

`define TINIT1 320 //Minimum RESET_n LOW time after completion of voltage 

`define  TINIT3 7 //Minimum CS_n LOW time after RESET_n HIGH

`define  TINIT4 4 //Minimum time for DRAM to register EXIT on CS_n

`define  TINIT5 5 //Minimum cycles required after CS_n HIGH

`define  TXPR 5 //Minimum time from exit reset to 1st valid configuration command

`define  TMRR 23  // Mode Register Read command period

`define  TMRR_P 8 // Mode Register Read Pattern to Mode Register Read Pattern cmd spacing

`define  TMRW 8 // Mode Register Write command period

`define  TMRD 23 //Mode Register Set command delay

  // NORMAL OPERATION TIMINGS  

`define TRAS 102 //ACTIVEto precharge command

`define TRCD 40  //Activate to READ or WRITE command

`define TRC  148    //ACTIVE to ACTIVE/AutoRefresh commandperiod

`define TWTRA (`TWR -`TRTP) //36 NEED TO SEE  //Internal Write to Read Command Delay

`define TWR 72 //Write recovery time

`define TRP 40 //PRECHARGE command period

`define TCL 22  //read cas latency 

`define TCWL 20 // Write  cas Latency

`define TAA  40 //internal read cmd to first data

`define TFAW 32 //Four Activate Window 

`define TRTP 21 //Internal READ to PRECHARGE Delay

`define TPPD 2 // PRECHARGE to PRECHARGE Delay

// for btw to cmd delays

`define TCCD_L 8 // CAS_n to CAS_n Delay (Same BG) rd to rd 

`define TCCD_L_WR 32 //WRITE CAS_n to WRITE CAS_n (Same BG)

`define TCCD_L_WR2 16 //WRITE CAS_n to WRITE CAS_n (Same BG)//////////

`define TCCD_S 	8  // CAS_n to CAS_n Delay (Diff BG) rd to rd and wr to wr

`define TWTR_S 4  //Internal Write to Read Command Delay

`define TWTR_L 16  //Internal Write to Read Command Delay

`define TRTW 15  //Internal Read to Write Command Delay

`define TRRD_S 8    //ACTIVE bankA to ACTIVE bankB command(Diff BG)

`define TRRD_L 8   //ACTIVE bankA to ACTIVE bankB command (same BG)

`define TPW_RESET 416 //   


`define FAW_CMD_CYCLES 3

`define FAW_RRD_GAP (`TRRD_S - `FAW_CMD_CYCLES)

`define FAW_VIOLATION_GAP ((`TFAW - 1) - (3 * `TRRD_S) - `FAW_CMD_CYCLES)

`else
`define TINIT1 320 //Minimum RESET_n LOW time after completion of voltage 

`define  TINIT3 7 //Minimum CS_n LOW time after RESET_n HIGH

`define  TINIT4 4 //Minimum time for DRAM to register EXIT on CS_n

`define  TINIT5 5 //Minimum cycles required after CS_n HIGH

`define  TXPR 5 //Minimum time from exit reset to 1st valid configuration command

`define  TMRR 23  // Mode Register Read command period

`define  TMRR_P 8 // Mode Register Read Pattern to Mode Register Read Pattern cmd spacing

`define  TMRW 8 // Mode Register Write command period

`define  TMRD 23 //Mode Register Set command delay

  // NORMAL OPERATION TIMINGS  

`define TRAS 52 //ACTIVEto precharge command

`define TRCD 22  //Activate to READ or WRITE command

`define TRC  74    //ACTIVE to ACTIVE/AutoRefresh commandperiod

`define TWTRA (`TWR-`TRTP) //36 NEED TO SEE  //Internal Write to Read Command Delay

`define TWR 48 //Write recovery time

`define TRP 22 //PRECHARGE command period

`define TCL 22  //read cas latency 

`define TCWL 20 // Write  cas Latency

`define TAA  22 //internal read cmd to first data

`define TFAW 32 //Four Activate Window 

`define TRTP 12 //Internal READ to PRECHARGE Delay

`define TPPD 2 // PRECHARGE to PRECHARGE Delay

// for btw to cmd delays

`define TCCD_L 8 // CAS_n to CAS_n Delay (Same BG) rd to rd 

`define TCCD_L_WR 16 //WRITE CAS_n to WRITE CAS_n (Same BG)

`define TCCD_L_WR2 32 //WRITE CAS_n to WRITE CAS_n (Same BG)//////////

`define TCCD_S 	8  // CAS_n to CAS_n Delay (Diff BG) rd to rd and wr to wr

`define TWTR_S 4  //Internal Write to Read Command Delay

`define TWTR_L 16  //Internal Write to Read Command Delay

`define TRTW 15  //Internal Read to Write Command Delay

`define TRRD_S 8    //ACTIVE bankA to ACTIVE bankB command(Diff BG)

`define TRRD_L 8   //ACTIVE bankA to ACTIVE bankB command (same BG)

`define TPW_RESET 1600   //ACTIVE bankA to ACTIVE bankB command (same BG)

`define FAW_CMD_CYCLES 3

`define FAW_RRD_GAP (`TRRD_S - `FAW_CMD_CYCLES)

`define FAW_VIOLATION_GAP ((`TFAW - 1) - (3 * `TRRD_S) - `FAW_CMD_CYCLES)
 


`endif

`define BL32_SECOND_CMD 8 // Delay between two BL32 commands

 

//POWERDOWN TIMING PARAMETERS
`define TCPDED 8
`define TPD 8
`define TXP 8
`define TACTPDEN 2 //Timing of ACT command to Power Down Entry command
`define TPRPDEN 2 //Timing of PREab, PREsb or PREpb to Power Down Entry command
`define TREFI1 4
`define MAX_PD_CYCLES (5 * `TREFI1)
