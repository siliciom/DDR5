
//==============================================================================
// Component Name : DDR_defines
// Description    : Configures core memory data, column, and address widths
//                  based on the targeted memory chip layout macro.
//==============================================================================

`ifdef DDR_X4

    `define DATA_WIDTH  4
    `define BG_WIDTH    3
    `define BA_WIDTH    2
    `define COL_WIDTH   11
    `define ROW_WIDTH   18

`elsif DDR_X8

    `define DATA_WIDTH  8
    `define BG_WIDTH    3
    `define BA_WIDTH    2
    `define COL_WIDTH   10
    `define ROW_WIDTH   18

`else

    // Default = DDR_X16

    `define DATA_WIDTH  16
    `define BG_WIDTH    2
    `define BA_WIDTH    2
    `define COL_WIDTH   10
    `define ROW_WIDTH   18

`endif


//==============================================================================
// DDR5 Speed Configuration
//==============================================================================

`ifdef DDR5_FREQ_1600

    `define CK_FREQ_MHZ 1600.0

`elsif DDR5_FREQ_2400

    `define CK_FREQ_MHZ 2400.0

`elsif DDR5_FREQ_2800

    `define CK_FREQ_MHZ 2800.0

`elsif DDR5_FREQ_3200

    `define CK_FREQ_MHZ 3200.0

`else

    `define CK_FREQ_MHZ 2400.0

`endif

