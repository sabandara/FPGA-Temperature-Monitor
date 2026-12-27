`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/09/2026 07:55:47 PM
// Design Name: 
// Module Name: Segment_selection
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


module Segment_selection(
    input clk,
    input signed[28:0] binnumb,
    output seg0,
    output seg1,
    output seg2,
    output seg3,
    output seg4,
    output seg5,
    output seg6,
    output reg an0,
    output reg an1,
    output reg an2,
    output reg an3,
    output dp

    );

    localparam CLOCK_FREQENCY = 100000000;
    localparam REFRESH_RATE = 100;
    localparam NUMBER_OF_SEVENSEGMENT_UNIT = 4;
    localparam CLOCK_CYCLES_PER_DIGIT = CLOCK_FREQENCY/(REFRESH_RATE*4);
    localparam REFRESH_COUNTER_WIDTH = $clog2(CLOCK_CYCLES_PER_DIGIT);

    reg [REFRESH_COUNTER_WIDTH-1 :0]reffresh_counter = 0;

     // Temperature display update: 1 Hz
    localparam DATA_UPDATE_RATE = 1;

    localparam DATA_UPDATE_CYCLES = CLOCK_FREQENCY/(DATA_UPDATE_RATE);

    localparam DATA_COUNTER_WIDTH = $clog2(DATA_UPDATE_CYCLES);

    reg [DATA_COUNTER_WIDTH-1:0]data_update_counter = 0;


    reg [1:0] digit_select = 0;
    reg [3:0] select_digits;


    /* wire[3:0] i_once;
    wire[3:0] i_tence;
    wire[3:0] i_hundred;
    wire[3:0] i_thousend;
    wire[3:0] i_tenthousend;
    wire i_sbit;
 */
    wire [3:0] i_ones, i_tens, i_hund, i_thou, i_tthou;
    wire       i_sign;

    wire [3:0] f_ones, f_tens, f_hund, f_thou, f_tthou;
    //wire       f_sign;


    reg [3:0] i_s_ones, i_s_tens, i_s_hund, i_s_thou, i_s_tthou;
    reg       i_s_sign;


    reg [3:0] f_s_ones, f_s_tens, f_s_hund, f_s_thou, f_s_tthou;
    //reg       f_s_sign;

   /*  reg[3:0] slow_once;
    reg[3:0] slow_tence;
    reg[3:0] slow_hundred;
    reg[3:0] slow_thousend;
    reg[3:0] slow_tenthousend;
    reg slow_sbit; */

    // ********************** convert binary number to 1,10,100,1000,10000 *******

    // (1) Intiger part 
    bin_to_dec #(.BINWIDTH(12))binTodec_intiger(
    .binary_number(binnumb[28:16]),
    .Flag(1'b1),
    .segment_once(i_ones),
    .segment_tence(i_tens),
    .segment_hundred(i_hund),
    .segment_thousend(i_thou),
    .segment_tenthousend(i_tthou),
    .signbit(i_sign)
    );

    // (2) fractional

    bin_to_dec #(.BINWIDTH(15))binTodec_fractional(
    .binary_number(binnumb[15:0]), // binnumb[15:0] //16'd26000
    .Flag(1'b0),
    .segment_once(f_ones),
    .segment_tence(f_tens),
    .segment_hundred(f_hund),
    .segment_thousend(f_thou),
    .segment_tenthousend(f_tthou),
    .signbit()
    );

    always @(posedge clk) begin

        if (data_update_counter == DATA_UPDATE_CYCLES-1) begin

            data_update_counter <= 0;
            i_s_ones <= i_ones;
            i_s_tens <= i_tens;
            i_s_hund <= i_hund;
            i_s_thou <= i_thou;
            i_s_tthou <= i_tthou;
            i_s_sign <= i_sign;

            f_s_ones <= f_ones;
            f_s_tens <= f_tens;
            f_s_hund <= f_hund;
            f_s_thou <= f_thou;
            f_s_tthou <= f_tthou;
            
        end

        else begin

            data_update_counter <= data_update_counter + 1;
            
        end
        
    end

    always @(posedge clk) begin

        if (reffresh_counter == CLOCK_CYCLES_PER_DIGIT-1 ) begin
            reffresh_counter <= 0;
            digit_select <= digit_select + 1'b1;
            
            
        end
        else begin
            reffresh_counter <= reffresh_counter + 1;
        end
    end

    always @(*) begin
        case (digit_select)
            2'b00: begin
                an0 = 1'b0;
                an1 = 1'b1;
                an2 = 1'b1;
                an3 = 1'b1;
                select_digits = f_s_ones;
                
            end
            2'b01:begin
                an0 = 1'b1;
                an1 = 1'b0;
                an2 = 1'b1;
                an3 = 1'b1;
                select_digits = i_s_ones;
                
            end
            2'b10:begin
                an0 = 1'b1;
                an1 = 1'b1;
                an2 = 1'b0;
                an3 = 1'b1;
                select_digits = i_s_tens;
                
            end
            2'b11: begin
                an0 = 1'b1;
                an1 = 1'b1;
                an2 = 1'b1;
                an3 = 1'b0;
                select_digits = i_s_hund;
                if (i_s_sign) begin
                    select_digits = 4'hA; // Minus sign
                    
                end
                
                else begin
                    select_digits = 4'hF; // Blank
                    
                end 
                
                
            end 
            default: begin
                select_digits =  4'hF;
            end 
        endcase
        
    end

seven_segment_encoding sse_inst(
    .i_binary_number(select_digits),
    .o_Segment_A(seg0),
    .o_Segment_B(seg1),
    .o_Segment_C(seg2),
    .o_Segment_D(seg3),
    .o_Segment_E(seg4),
    .o_Segment_F(seg5),
    .o_Segment_G(seg6));


assign dp = (digit_select == 2'b01) ? 1'b0 : 1'b1;

endmodule
