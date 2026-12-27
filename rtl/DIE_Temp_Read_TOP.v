`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/21/2026 10:25:22 PM
// Design Name: SAMPATH ASIRI BANDARA
// Module Name: DIE_Temp_Read_TOP
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module DIE_Temp_Read_TOP(
    input clk,
    output led0,
    output led1,
    output led2,
    output led3,
    output led4,
    output led5,
    output led6,
    output led7,
    output led8,
    output led9,
    output led10,
    output led11,
    output seg0,
    output seg1,
    output seg2,
    output seg3,
    output seg4,
    output seg5,
    output seg6,
    output an0,
    output an1,
    output an2,
    output an3,
    output dp
    );

    //wire Data_to_Display;
    wire DEN_SIGNAL; // DRP_Enable_Signal
    wire DRDY_SIGNAL;
    wire DWE_SIGNAL = 1'b0;
    wire RESET_SIGNAL = 1'b0;
    reg [6:0] DADDR_SIGNAL = 7'h00;
    wire [15:0] DO_SIGNAL;
    wire [15:0] DATA_CAPTURED;
    wire [15:0] DI_SIGNAL = 16'h0000;
    wire BUSY_SIGNAL;
    wire EOC_SIGNAL;
    wire EOS_SIGNAL;
    wire [4:0] CHANNEL_SIGNAL;
    wire signed [28:0] CELSIUS_SIGNAL;

    
    // ******************** XADC Instantiation *************************

   XADC_Read xadcRead(
    .clk(clk),
    // input
    .DI(DI_SIGNAL), // 16-bit input: DRP input data bus
    .DADDR(DADDR_SIGNAL), // 1-bit output: DRP data ready
    .DEN(DEN_SIGNAL), // 1-bit input: DRP enable signal
    .DWE(DWE_SIGNAL), // 1-bit input: DRP write enable
    .RESET(RESET_SIGNAL), //1-bit input: Active-high reset
    // Output 
    .DO(DO_SIGNAL), // 16-bit output: DRP output data bus
    .DRDY(DRDY_SIGNAL), // 1-bit output: DRP data ready
    .BUSY(BUSY_SIGNAL), // 1-bit output: ADC busy output
    .EOC(EOC_SIGNAL), // 1-bit output: End of Conversion
    .EOS(EOS_SIGNAL),  // 1-bit output: End of Sequence
    .CHANNEL(CHANNEL_SIGNAL)  // 5-bit output: Channel selection
    );

    // ************* Dynamic Reconfiguration Port (DRP) Timing ***********

    DRP_Timing drpTiming(
    .clk(clk),
    .O_DATA_CAPTURE(DATA_CAPTURED),
    .DO(DO_SIGNAL),
    .I_DRP_Data_Ready(DRDY_SIGNAL)
    );

    // ************************* Binary to Celsius *********************

    Binary_To_Celsius binTOcelsius(
    .clk(clk),
    .ADC_BINARY(DATA_CAPTURED[15:4]), // U12.0
    .O_RESULT(CELSIUS_SIGNAL)
    );
    
    // ************************ Seven segment display *********************
    Segment_selection sselection_inst(
    .clk(clk),
    .binnumb(CELSIUS_SIGNAL),
    .seg0(seg0),
    .seg1(seg1),
    .seg2(seg2),
    .seg3(seg3),
    .seg4(seg4),
    .seg5(seg5),
    .seg6(seg6),
    .an0(an0),
    .an1(an1),
    .an2(an2),
    .an3(an3),
    .dp(dp)
    ); 

   

    // ************* ILA Debug Instantiation *************

    ila_0 ila_debug (
    .clk(clk),
    .probe0(DEN_SIGNAL),
    .probe1(DRDY_SIGNAL),
    .probe2(DO_SIGNAL),
    .probe3(DATA_CAPTURED),
    .probe4(BUSY_SIGNAL)
    );

    assign {led11,
    led10,led9,led8,led7,led6,
    led5,led4,led3,led2,led1,
    led0} = DATA_CAPTURED[15:4];



    assign DEN_SIGNAL = EOC_SIGNAL;
    
endmodule
