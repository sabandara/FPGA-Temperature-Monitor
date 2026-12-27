`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/21/2026 10:24:02 PM
// Design Name: SAMPATH ASIRI BANDARA
// Module Name: XADC_Read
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


module XADC_Read(
    input wire clk,
    // input
    input wire [15:0] DI, // 16-bit input: DRP input data bus
    input wire [6:0] DADDR, // 1-bit output: DRP data ready
    input wire DEN, // 1-bit input: DRP enable signal
    input wire DWE, // 1-bit input: DRP write enable
    input wire RESET, //1-bit input: Active-high reset
    // Output 
    output wire [15:0] DO, // 16-bit output: DRP output data bus
    output wire DRDY, // 1-bit output: DRP data ready
    output wire BUSY, // 1-bit output: ADC busy output
    output wire EOC, // 1-bit output: End of Conversion
    output wire EOS,  // 1-bit output: End of Sequence
    output wire [4:0] CHANNEL  // 5-bit output: Channel selection
    );


   XADC #(
      // INIT_40 - INIT_42: XADC configuration registers
      .INIT_40(16'h1000),   // CAVG=0: Enable calibration coefficient averaging (16 samples).
                            // AVG1:AVG0 = 01: Select 16-sample averaging for selected channels.

      // INIT_41: Sequencer mode, alarm outputs, and calibration enables
      .INIT_41(16'h2fff),   // SEQ3:SEQ0 = 0010: Continuous Sequencer Mode.
                            // ALM0-ALM6 and OT = 1: Disable all alarm outputs.
                            // CAL0-CAL3 = 1: Enable ADC and supply-sensor calibration.

       // INIT_42: ADC clock divider configuration                  
      .INIT_42(16'h0800),   // CD[7:0] = 8: DCLK division factor = 8.
                            // DCLK = 100 MHz; ADCCLK = 12.5 MHz.
                            // Approx. conversion rate = 480.77 Ksps
                            // (assuming 26 ADCCLK cycles per conversion).
      
      // INIT_48 - INIT_4F: Sequence Registers

      // INIT_48 selects which internal channels are converted.
      .INIT_48(16'h0100),  // (h0100)Enable on-chip temperature (Channel 8) and XADC calibration (Channel 0)

      // INIT_49 selects which auxiliary channels are converted.
      .INIT_49(16'h0000), // All auxiliary channels disabled in this project we forcused on temp read

      // In the previous INIT_48, selects which internal channels are converted,
      // and which internal channels are averaged is decided by INIT_4A.
      // Bit names and values are similar to INIT_48.

      .INIT_4A(16'h0100), //(16'h0100)Here, only ADC Channel 0 (Temperature Sensor) is averaged.

      // In the previous INIT_49, selects which external channels are converted,
      // and which external (Auxiliary input) channels are averaged is decided by INIT_4B.
      // Bit names and values are similar to INIT_49.
      .INIT_4B(16'h0000), // No external auxiliary inputs are used in this project; therefore, set to 0.

      .INIT_4C(16'h0000), // Sequencer Bipolar selection
      .INIT_4D(16'h0000), // Sequencer Bipolar selection
      .INIT_4F(16'h0000), // Sequencer Acq time selection
      .INIT_4E(16'h0000), // Sequencer Acq time selection

      // INIT_50 - INIT_58, INIT5C: Alarm Limit Registers
      // Alarm outputs disabled through INIT_41; threshold limits unused.
      .INIT_50(16'h0000),
      .INIT_51(16'h0000),
      .INIT_52(16'h0000),
      .INIT_53(16'h0000),
      .INIT_54(16'h0000),
      .INIT_55(16'h0000),
      .INIT_56(16'h0000),
      .INIT_57(16'h0000),
      .INIT_58(16'h0000),
      .INIT_5C(16'h0000),
      // Simulation attributes: Set for proper simulation behavior
      .SIM_DEVICE("7SERIES"),            // Select target device (values)
      .SIM_MONITOR_FILE("D:/FPGA_PROJECTS/XADC/XADC_TEMP_READ/design.txt")  // Analog simulation data file name
   )
   
   XADC_inst (
      // ALARMS: 8-bit (each) output: ALM, OT
      .ALM(),                   // 8-bit output: Output alarm for temp, Vccint, Vccaux and Vccbram(not used)
      .OT(),                     // 1-bit output: Over-Temperature alarm (not used)
      // Dynamic Reconfiguration Port (DRP): 16-bit (each) output: Dynamic Reconfiguration Ports
      .DO(DO),                     // 16-bit output: DRP output data bus
      .DRDY(DRDY),                 // 1-bit output: DRP data ready
      // STATUS: 1-bit (each) output: XADC status ports
      .BUSY(BUSY),                 // 1-bit output: ADC busy output
      .CHANNEL(CHANNEL),           // 5-bit output: Channel selection outputs
      .EOC(EOC),                   // 1-bit output: End of Conversion 
      .EOS(EOS),                   // 1-bit output: End of Sequence 
      .JTAGBUSY(),                  // 1-bit output: JTAG DRP transaction in progress output 
      .JTAGLOCKED(),                // 1-bit output: JTAG requested DRP port lock 
      .JTAGMODIFIED(),              // 1-bit output: JTAG Write to the DRP has occurred 
      .MUXADDR(),                   // 5-bit output: External MUX channel decode
      // Auxiliary Analog-Input Pairs: 16-bit (each) input: VAUXP[15:0], VAUXN[15:0]
      .VAUXN(16'b0),                // 16-bit input: N-side auxiliary analog input
      .VAUXP(16'b0),                // 16-bit input: P-side auxiliary analog input
      // CONTROL and CLOCK: 1-bit (each) input: Reset, conversion start and clock inputs
      .CONVST(1'b0),                // 1-bit input: Convert start input 
      .CONVSTCLK(1'b0),             // 1-bit input: Convert start input 
      .RESET(RESET),                 // 1-bit input: Active-high reset 
      // Dedicated Analog Input Pair: 1-bit (each) input: VP/VN
      .VN(1'b0),                     // 1-bit input: N-side analog input
      .VP(1'b0),                     // 1-bit input: P-side analog input
      // Dynamic Reconfiguration Port (DRP): 7-bit (each) input: Dynamic Reconfiguration Ports
      .DADDR(DADDR),               // 7-bit input: DRP address bus
      .DCLK(clk),                 // 1-bit input: DRP clock
      .DEN(EOC),                   // DEN 1-bit input: DRP enable signal
      .DI(DI),                     // 16-bit input: DRP input data bus
      .DWE(DWE)                    // DWE1-bit input: DRP write enable
   );

   // End of XADC_inst instantiation
 

endmodule
