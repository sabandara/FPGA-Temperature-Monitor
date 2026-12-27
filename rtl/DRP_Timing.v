`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/21/2026 10:24:32 PM
// Design Name: SAMPATH ASIRI BANDARA
// Module Name: DRP_Timing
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


module DRP_Timing(
    input clk,
    output reg [15:0] O_DATA_CAPTURE,
    input wire [15:0] DO,
    input wire I_DRP_Data_Ready
    );

    always @(posedge clk) begin
        if (I_DRP_Data_Ready) begin
            O_DATA_CAPTURE <= DO;
        end
    end

endmodule
