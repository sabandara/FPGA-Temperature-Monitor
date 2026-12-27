`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/22/2026 09:29:32 PM
// Design Name: SAMPATH ASIRI BANDARA
// Module Name: Binary_To_Celsius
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


module Binary_To_Celsius(
    input clk,
    input wire [11:0] ADC_BINARY, // U12.0
    output wire [28:0]O_RESULT
    );
    reg [15:0] MULTIPLICATION_FACTOR = 16'd8065; // U0.16
    reg [27:0] SUBSTRACTION_FACTOR = 28'd17901158; //U12.16
    reg [27:0] MULT_RESULT; //U12.16
    reg signed [28:0] TEMP_RESULT; // U13.16 // Signed fixed-point: 12 integer bits + 16 fractional bits

    always @(posedge clk) begin

        MULT_RESULT <= ADC_BINARY *MULTIPLICATION_FACTOR;
        TEMP_RESULT <= $signed({1'b0,MULT_RESULT}) - $signed({1'b0,SUBSTRACTION_FACTOR}); 
    end

    assign O_RESULT = TEMP_RESULT;
endmodule
