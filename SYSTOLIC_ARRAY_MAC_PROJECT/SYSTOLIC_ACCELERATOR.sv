`timescale 1ns / 1ps

// Top-level integration of the existing accelerator blocks.
module SYSTOLIC_ACCELERATOR_TOP(
    input clk,
    input reset_n,

    input config_write,
    input [1:0] config_address,
    input [31:0] config_data,

    input signed [3:0] input_data [7:0],
    input signed [3:0] weight_data [7:0],

    output signed [10:0] C0 [7:0],
    output signed [10:0] C1 [7:0],
    output signed [10:0] C2 [7:0],
    output signed [10:0] C3 [7:0],
    output signed [10:0] C4 [7:0],
    output signed [10:0] C5 [7:0],
    output signed [10:0] C6 [7:0],
    output signed [10:0] C7 [7:0],

    output ready,
    output busy,
    output done,
    output activation_enable,
    output output_mem_write,
    output [2:0] output_address
);

    // Control signals
    wire start;
    wire input_mem_write, input_mem_read;
    wire weight_mem_write, weight_mem_read;
    wire input_reg_store, weight_reg_store;
    wire clear_array, compute_enable, shift_enable;
    wire busy_int, done_int;
    
    wire feed_enable;

    // Memory addresses
    wire [2:0] input_address;
    wire [2:0] weight_address;

    // Memory outputs
    wire signed [3:0] input_mem_data [7:0];
    wire signed [3:0] weight_mem_data [7:0];

    // Register outputs
    wire signed [3:0] input_reg_data [7:0];
    wire signed [3:0] weight_reg_data [7:0];

    // Skew outputs
    wire signed [3:0] input_skew_data [7:0];
    wire signed [3:0] weight_skew_data [7:0];

    CONFIGURATION_REG CONFIG_REG (
        .clk(clk),
        .reset_n(reset_n),
        .config_write(config_write),
        .config_address(config_address),
        .config_data(config_data),
        .done(done_int),
        .start(start),
        .activation_enable(activation_enable)
    );

    FSM CONTROL_FSM (
        .clk(clk),
        .reset_n(reset_n),
        .start(start),
        .input_mem_write(input_mem_write),
        .input_mem_read(input_mem_read),
        .weight_mem_write(weight_mem_write),
        .weight_mem_read(weight_mem_read),
        .input_reg_store(input_reg_store),
        .weight_reg_store(weight_reg_store),
        .clear_array(clear_array),
        .compute_enable(compute_enable),
        .shift_enable(shift_enable),
        .feed_enable(feed_enable), 
        .output_mem_write(output_mem_write),
        .done(done_int),
        .busy(busy_int)
    );

    STATUS_REG STATUS (
        .clk(clk),
        .reset_n(reset_n),
        .busy_in(busy_int),
        .done_in(done_int),
        .busy_out(busy),
        .done_out(done),
        .ready(ready)
    );

    ADDRESS_GENERATOR ADDR_GEN (
        .clk(clk),
        .reset_n(reset_n),
        .input_mem_read(input_mem_read),
        .input_mem_write(input_mem_write),
        .weight_mem_read(weight_mem_read),
        .weight_mem_write(weight_mem_write),
        .output_mem_write(output_mem_write),
        .input_address(input_address),
        .weight_address(weight_address),
        .output_address(output_address)
    );

    INPUT_FEATURE_MEMORY INPUT_MEM (
        .clk(clk),
        .write_en(input_mem_write),
        .read_en(input_mem_read),
        .reset_n(reset_n),
        .address(input_address),
        .data_in(input_data),
        .data_out(input_mem_data)
    );

    WEIGHT_MEMORY WEIGHT_MEM (
        .WEIGHT(weight_data),
        .clk(clk),
        .reset_n(reset_n),
        .address(weight_address),
        .write_en(weight_mem_write),
        .read_en(weight_mem_read),
        .WEIGHT_IN(weight_mem_data)
    );

    INPUT_REGISTER INPUT_REG (
        .clk(clk),
        .store(input_reg_store),
        .reset_n(reset_n),
        .data_out(input_mem_data),
        .data_reg(input_reg_data)
    );

    WEIGHT_REGISTER WEIGHT_REG (
        .clk(clk),
        .store(weight_reg_store),
        .reset_n(reset_n),
        .WEIGHT_IN(weight_mem_data),
        .weight_reg(weight_reg_data)
    );

   INPUT_SKEW INPUT_SKEW_UNIT (
    .clk(clk),
    .reset_n(reset_n),
    .shift_enable(shift_enable),
    .feed_enable(feed_enable),
    .din(input_reg_data),
    .dout(input_skew_data)
);

WEIGHT_SKEW WEIGHT_SKEW_UNIT (
    .clk(clk),
    .reset_n(reset_n),
    .shift_enable(shift_enable),
    .feed_enable(feed_enable),
    .weight_reg(weight_reg_data),
    .WEIGHT_OUT(weight_skew_data)
);

    SYSTOLIC_8X8 ARRAY (
        .A0_in(input_skew_data[0]),
        .A1_in(input_skew_data[1]),
        .A2_in(input_skew_data[2]),
        .A3_in(input_skew_data[3]),
        .A4_in(input_skew_data[4]),
        .A5_in(input_skew_data[5]),
        .A6_in(input_skew_data[6]),
        .A7_in(input_skew_data[7]),
        .B0_in(weight_skew_data[0]),
        .B1_in(weight_skew_data[1]),
        .B2_in(weight_skew_data[2]),
        .B3_in(weight_skew_data[3]),
        .B4_in(weight_skew_data[4]),
        .B5_in(weight_skew_data[5]),
        .B6_in(weight_skew_data[6]),
        .B7_in(weight_skew_data[7]),
        .clk(clk),
        .clr(clear_array),
        .reset_n(reset_n),
        .compute_enable(compute_enable),
        .shift_enable(shift_enable),
        .C0(C0), .C1(C1), .C2(C2), .C3(C3),
        .C4(C4), .C5(C5), .C6(C6), .C7(C7)
    );

endmodule


module SYSTOLIC_8X8(

// 8 rows for entering input from input buffer
    input signed [3:0] A0_in,
    input signed [3:0] A1_in,
    input signed [3:0] A2_in,
    input signed [3:0] A3_in,
    input signed [3:0] A4_in,
    input signed [3:0] A5_in,
    input signed [3:0] A6_in,
    input signed [3:0] A7_in,

     //  8 columns for entering weight from weight buffer
    input signed [3:0] B0_in,
    input signed [3:0] B1_in, 
    input signed [3:0] B2_in, 
    input signed [3:0] B3_in,  
    input signed [3:0] B4_in,
    input signed [3:0] B5_in,
    input signed [3:0] B6_in,
    input signed [3:0] B7_in,
 
    input clk, 
    input clr, 
    input reset_n,
    
    input compute_enable, 
    input shift_enable,
      
      //outputs
    output signed [10:0] C0 [7:0],
    output signed [10:0] C1 [7:0],
    output signed [10:0] C2 [7:0],
    output signed [10:0] C3 [7:0],
    output signed [10:0] C4 [7:0],
    output signed [10:0] C5 [7:0],
    output signed [10:0] C6 [7:0],
    output signed [10:0] C7 [7:0]
 
    );
    
    
    // Intermediate wires
    wire signed [3:0] A0_wire [7:0];
    wire signed [3:0] A1_wire [7:0];
    wire signed [3:0] A2_wire [7:0]; 
    wire signed [3:0] A3_wire [7:0];
    wire signed [3:0] A4_wire [7:0];
    wire signed [3:0] A5_wire [7:0];
    wire signed [3:0] A6_wire [7:0];
    wire signed [3:0] A7_wire [7:0];
   
   
   
    wire signed [3:0] B0_wire [7:0]; 
    wire signed [3:0] B1_wire [7:0];  
    wire signed [3:0] B2_wire [7:0]; 
    wire signed [3:0] B3_wire [7:0];  
     wire signed [3:0] B4_wire [7:0];
     wire signed [3:0] B5_wire [7:0];
     wire signed [3:0] B6_wire [7:0];
     wire signed [3:0] B7_wire [7:0];
    
    

// zeroth row

PE PE00(.Data(A0_in), .Weight(B0_in), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A0_wire[0]), .Weight_out(B0_wire[0]), .result(C0[0]));
PE PE01(.Data(A0_wire[0]), .Weight(B1_in), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A0_wire[1]), .Weight_out(B0_wire[1]), .result(C0[1]));
PE PE02(.Data(A0_wire[1]), .Weight(B2_in), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A0_wire[2]), .Weight_out(B0_wire[2]), .result(C0[2]));
PE PE03(.Data(A0_wire[2]), .Weight(B3_in), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A0_wire[3]), .Weight_out(B0_wire[3]), .result(C0[3]));
PE PE04(.Data(A0_wire[3]), .Weight(B4_in), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A0_wire[4]), .Weight_out(B0_wire[4]), .result(C0[4]));
PE PE05(.Data(A0_wire[4]), .Weight(B5_in), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A0_wire[5]), .Weight_out(B0_wire[5]), .result(C0[5]));
PE PE06(.Data(A0_wire[5]), .Weight(B6_in), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A0_wire[6]), .Weight_out(B0_wire[6]), .result(C0[6]));
PE PE07(.Data(A0_wire[6]), .Weight(B7_in), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A0_wire[7]), .Weight_out(B0_wire[7]), .result(C0[7]));


// first row 
PE PE10(.Data(A1_in), .Weight(B0_wire[0]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A1_wire[0]), .Weight_out(B1_wire[0]), .result(C1[0]));     
PE PE11(.Data(A1_wire[0]), .Weight(B0_wire[1]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A1_wire[1]), .Weight_out(B1_wire[1]), .result(C1[1]));
PE PE12(.Data(A1_wire[1]), .Weight(B0_wire[2]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A1_wire[2]), .Weight_out(B1_wire[2]), .result(C1[2]));
PE PE13(.Data(A1_wire[2]), .Weight(B0_wire[3]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A1_wire[3]), .Weight_out(B1_wire[3]), .result(C1[3]));
PE PE14(.Data(A1_wire[3]), .Weight(B0_wire[4]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A1_wire[4]), .Weight_out(B1_wire[4]), .result(C1[4]));
PE PE15(.Data(A1_wire[4]), .Weight(B0_wire[5]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A1_wire[5]), .Weight_out(B1_wire[5]), .result(C1[5]));
PE PE16(.Data(A1_wire[5]), .Weight(B0_wire[6]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A1_wire[6]), .Weight_out(B1_wire[6]), .result(C1[6]));
PE PE17(.Data(A1_wire[6]), .Weight(B0_wire[7]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A1_wire[7]), .Weight_out(B1_wire[7]), .result(C1[7]));


// second row
PE PE20(.Data(A2_in), .Weight(B1_wire[0]), .clk(clk), .clr(clr),.compute_enable(compute_enable), .shift_enable(shift_enable),.reset_n(reset_n), .D_out(A2_wire[0]), .Weight_out(B2_wire[0]), .result(C2[0]));     
PE PE21(.Data(A2_wire[0]), .Weight(B1_wire[1]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A2_wire[1]), .Weight_out(B2_wire[1]), .result(C2[1]));
PE PE22(.Data(A2_wire[1]), .Weight(B1_wire[2]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A2_wire[2]), .Weight_out(B2_wire[2]), .result(C2[2]));
PE PE23(.Data(A2_wire[2]), .Weight(B1_wire[3]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A2_wire[3]), .Weight_out(B2_wire[3]), .result(C2[3]));
PE PE24(.Data(A2_wire[3]), .Weight(B1_wire[4]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A2_wire[4]), .Weight_out(B2_wire[4]), .result(C2[4]));
PE PE25(.Data(A2_wire[4]), .Weight(B1_wire[5]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A2_wire[5]), .Weight_out(B2_wire[5]), .result(C2[5]));
PE PE26(.Data(A2_wire[5]), .Weight(B1_wire[6]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A2_wire[6]), .Weight_out(B2_wire[6]), .result(C2[6]));
PE PE27(.Data(A2_wire[6]), .Weight(B1_wire[7]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A2_wire[7]), .Weight_out(B2_wire[7]), .result(C2[7]));

//third row
PE PE30(.Data(A3_in), .Weight(B2_wire[0]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A3_wire[0]), .Weight_out(B3_wire[0]), .result(C3[0]));      
PE PE31(.Data(A3_wire[0]), .Weight(B2_wire[1]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A3_wire[1]), .Weight_out(B3_wire[1]), .result(C3[1])); 
PE PE32(.Data(A3_wire[1]), .Weight(B2_wire[2]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A3_wire[2]), .Weight_out(B3_wire[2]), .result(C3[2])); 
PE PE33(.Data(A3_wire[2]), .Weight(B2_wire[3]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A3_wire[3]), .Weight_out(B3_wire[3]), .result(C3[3])); 
PE PE34(.Data(A3_wire[3]), .Weight(B2_wire[4]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A3_wire[4]), .Weight_out(B3_wire[4]), .result(C3[4])); 
PE PE35(.Data(A3_wire[4]), .Weight(B2_wire[5]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A3_wire[5]), .Weight_out(B3_wire[5]), .result(C3[5])); 
PE PE36(.Data(A3_wire[5]), .Weight(B2_wire[6]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A3_wire[6]), .Weight_out(B3_wire[6]), .result(C3[6])); 
PE PE37(.Data(A3_wire[6]), .Weight(B2_wire[7]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A3_wire[7]), .Weight_out(B3_wire[7]), .result(C3[7])); 


//fourth row

PE PE40(.Data(A4_in), .Weight(B3_wire[0]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A4_wire[0]), .Weight_out(B4_wire[0]), .result(C4[0]));      
PE PE41(.Data(A4_wire[0]), .Weight(B3_wire[1]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A4_wire[1]), .Weight_out(B4_wire[1]), .result(C4[1])); 
PE PE42(.Data(A4_wire[1]), .Weight(B3_wire[2]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A4_wire[2]), .Weight_out(B4_wire[2]), .result(C4[2])); 
PE PE43(.Data(A4_wire[2]), .Weight(B3_wire[3]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A4_wire[3]), .Weight_out(B4_wire[3]), .result(C4[3])); 
PE PE44(.Data(A4_wire[3]), .Weight(B3_wire[4]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A4_wire[4]), .Weight_out(B4_wire[4]), .result(C4[4])); 
PE PE45(.Data(A4_wire[4]), .Weight(B3_wire[5]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A4_wire[5]), .Weight_out(B4_wire[5]), .result(C4[5])); 
PE PE46(.Data(A4_wire[5]), .Weight(B3_wire[6]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A4_wire[6]), .Weight_out(B4_wire[6]), .result(C4[6])); 
PE PE47(.Data(A4_wire[6]), .Weight(B3_wire[7]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A4_wire[7]), .Weight_out(B4_wire[7]), .result(C4[7])); 


//fifth row
PE PE50(.Data(A5_in), .Weight(B4_wire[0]), .clk(clk), .clr(clr), .compute_enable(compute_enable),.shift_enable(shift_enable),.reset_n(reset_n), .D_out(A5_wire[0]), .Weight_out(B5_wire[0]), .result(C5[0]));     
PE PE51(.Data(A5_wire[0]), .Weight(B4_wire[1]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A5_wire[1]), .Weight_out(B5_wire[1]), .result(C5[1]));
PE PE52(.Data(A5_wire[1]), .Weight(B4_wire[2]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A5_wire[2]), .Weight_out(B5_wire[2]), .result(C5[2]));
PE PE53(.Data(A5_wire[2]), .Weight(B4_wire[3]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A5_wire[3]), .Weight_out(B5_wire[3]), .result(C5[3]));
PE PE54(.Data(A5_wire[3]), .Weight(B4_wire[4]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A5_wire[4]), .Weight_out(B5_wire[4]), .result(C5[4]));
PE PE55(.Data(A5_wire[4]), .Weight(B4_wire[5]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A5_wire[5]), .Weight_out(B5_wire[5]), .result(C5[5]));
PE PE56(.Data(A5_wire[5]), .Weight(B4_wire[6]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A5_wire[6]), .Weight_out(B5_wire[6]), .result(C5[6]));
PE PE57(.Data(A5_wire[6]), .Weight(B4_wire[7]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A5_wire[7]), .Weight_out(B5_wire[7]), .result(C5[7]));


//sixth row
PE PE60(.Data(A6_in), .Weight(B5_wire[0]), .clk(clk), .clr(clr),  .compute_enable(compute_enable),.shift_enable(shift_enable),.reset_n(reset_n), .D_out(A6_wire[0]), .Weight_out(B6_wire[0]), .result(C6[0]));     
PE PE61(.Data(A6_wire[0]), .Weight(B5_wire[1]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A6_wire[1]), .Weight_out(B6_wire[1]), .result(C6[1]));
PE PE62(.Data(A6_wire[1]), .Weight(B5_wire[2]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A6_wire[2]), .Weight_out(B6_wire[2]), .result(C6[2]));
PE PE63(.Data(A6_wire[2]), .Weight(B5_wire[3]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A6_wire[3]), .Weight_out(B6_wire[3]), .result(C6[3]));
PE PE64(.Data(A6_wire[3]), .Weight(B5_wire[4]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A6_wire[4]), .Weight_out(B6_wire[4]), .result(C6[4]));
PE PE65(.Data(A6_wire[4]), .Weight(B5_wire[5]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A6_wire[5]), .Weight_out(B6_wire[5]), .result(C6[5]));
PE PE66(.Data(A6_wire[5]), .Weight(B5_wire[6]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A6_wire[6]), .Weight_out(B6_wire[6]), .result(C6[6]));
PE PE67(.Data(A6_wire[6]), .Weight(B5_wire[7]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A6_wire[7]), .Weight_out(B6_wire[7]), .result(C6[7]));

//seventh row
PE PE70(.Data(A7_in), .Weight(B6_wire[0]), .clk(clk), .clr(clr), .compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A7_wire[0]), .Weight_out(B7_wire[0]), .result(C7[0]));     
PE PE71(.Data(A7_wire[0]), .Weight(B6_wire[1]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A7_wire[1]), .Weight_out(B7_wire[1]), .result(C7[1]));
PE PE72(.Data(A7_wire[1]), .Weight(B6_wire[2]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A7_wire[2]), .Weight_out(B7_wire[2]), .result(C7[2]));
PE PE73(.Data(A7_wire[2]), .Weight(B6_wire[3]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A7_wire[3]), .Weight_out(B7_wire[3]), .result(C7[3]));
PE PE74(.Data(A7_wire[3]), .Weight(B6_wire[4]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A7_wire[4]), .Weight_out(B7_wire[4]), .result(C7[4]));
PE PE75(.Data(A7_wire[4]), .Weight(B6_wire[5]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A7_wire[5]), .Weight_out(B7_wire[5]), .result(C7[5]));
PE PE76(.Data(A7_wire[5]), .Weight(B6_wire[6]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A7_wire[6]), .Weight_out(B7_wire[6]), .result(C7[6]));
PE PE77(.Data(A7_wire[6]), .Weight(B6_wire[7]), .clk(clk), .clr(clr),.compute_enable(compute_enable),.shift_enable(shift_enable), .reset_n(reset_n), .D_out(A7_wire[7]), .Weight_out(B7_wire[7]), .result(C7[7]));


endmodule

module PE(
input   signed [3:0] Data,
    input   signed [3:0] Weight,
    input    clk, 
    input clr, 
    input reset_n, 
    input compute_enable, 
    input shift_enable, 
    output reg signed [3:0] D_out,
    output reg signed [3:0] Weight_out,
    output reg signed [10:0] result
);


wire signed [7:0] PRODUCT;

BOOTH_MULTIPLICATION BM (.Multiplier(Data), .Multiplicand(Weight), .PRODUCT(PRODUCT));

always @(posedge clk or negedge reset_n)
begin

if(!reset_n)
begin

D_out      <= 4'sd0;
Weight_out <= 4'sd0;

result <= 11'sd0;
end

else if(clr)
    begin
        D_out <= 4'sd0;
        Weight_out <= 4'sd0;
        result <= 11'sd0;
    end

else 
begin

if(shift_enable)
begin
 D_out      <= Data;
 Weight_out <= Weight;
 
 if(compute_enable)
result <= result + {{3{PRODUCT[7]}}, PRODUCT};

else
result <= result;

end

end

end



endmodule


module BOOTH_MULTIPLICATION(

input signed [3:0] Multiplier, input signed [3:0] Multiplicand , 
output reg signed [7:0] PRODUCT
);

reg signed [3:0] Q, M;
reg signed [3:0] A;
reg q_1;
integer k;

parameter SHIFT_RIGHT_1 = 2'b00,
          ADD_SHIFT     = 2'b01 , 
          SUB_SHIFT     = 2'b10 ,
          SHIFT_RIGHT_2 = 2'b11;
          
        
always @(*)
begin
A = 4'sd0;
Q = Multiplier;
M = Multiplicand;
q_1 = 0;

for (k = 0; k < 4 ; k = k + 1)
begin
case({Q[0],q_1})
SHIFT_RIGHT_1 : {A, Q, q_1} = {{A[3],A[3:1]} , {A[0], Q[3:1]}, Q[0]}  ;
ADD_SHIFT :
begin
 A = A + M;
{A, Q, q_1} = {{A[3],A[3:1]} , {A[0], Q[3:1]}, Q[0]}  ;
end

SUB_SHIFT :
begin
 A = A - M;
{A, Q, q_1} = {{A[3],A[3:1]} , {A[0], Q[3:1]}, Q[0]}  ;
end

SHIFT_RIGHT_2 : {A, Q, q_1} = {{A[3],A[3:1]} , {A[0], Q[3:1]}, Q[0]} ;



endcase
end

PRODUCT = {A , Q};
end



endmodule










//////////
module CONTROL_ENGINE(

);
endmodule


/////////////
module FSM(

input clk, 
input reset_n, 
input start,

 // Input Feature Memory
    output reg input_mem_write,
    output reg input_mem_read,

    // Weight Memory
    output reg weight_mem_write,
    output reg weight_mem_read,

    // Registers
    output reg input_reg_store,
    output reg weight_reg_store,

    // Systolic Array
    output reg clear_array,
    output reg compute_enable,
    output reg shift_enable, 
    // Output Memory
    output reg output_mem_write,

    // Status
    output reg  done, 
    output reg busy ,

   output reg feed_enable
);

reg [2:0] state, next_state;
parameter IDLE = 3'b000 , LOAD_MEM = 3'b001, READ_MEM = 3'b010,
LOAD_REG = 3'b011, FEED = 3'b111, COMPUTE = 3'b100 , FLUSH = 3'b101,  DONE = 3'b110;
reg [4:0] compute_count;
reg [2:0] mem_count;
reg [2:0] read_mem_count;
reg [2:0] flush_count;
always @(posedge clk or negedge reset_n)
begin
if (!reset_n)
begin
state <= IDLE;
compute_count <= 5'd0;
mem_count <= 3'd0;
flush_count <= 3'b0;
read_mem_count <= 3'b0;
end

else 
begin

state <= next_state;

if(state == COMPUTE)
begin
compute_count <= compute_count + 1;

if(compute_count == 21)
compute_count <= 0;
end


 if(state == LOAD_MEM)
begin
mem_count <= mem_count + 1;

if (mem_count == 7)
mem_count <= 0;
end

 if(state == FLUSH)
begin

flush_count <= flush_count + 1;
if(flush_count == 7)
flush_count <= 0;

end

if(state ==  FEED)
begin
if(read_mem_count == 7)
read_mem_count <= 0;

else
read_mem_count <= read_mem_count + 1;
end



end

end 




always @(*)
begin

case (state)

IDLE:
begin
if(start)
next_state = LOAD_MEM;

else
next_state = IDLE;

end


LOAD_MEM:
begin
if(mem_count == 7)
next_state = READ_MEM;

else
next_state = LOAD_MEM ;
end

READ_MEM:
begin
next_state = LOAD_REG;

end

LOAD_REG:
begin
next_state = FEED;
end

FEED:
begin

if(read_mem_count ==7)
next_state = COMPUTE;

else
next_state = READ_MEM;



end


COMPUTE:
begin
if(compute_count == 21)
next_state = FLUSH;

else
next_state = COMPUTE ;

end

FLUSH:
begin
    if(flush_count == 7)
        next_state = DONE;
    else
        next_state = FLUSH;
end

DONE:
begin
    if(start == 0)
        next_state = IDLE;
    else
        next_state = DONE;
end

default:
    next_state = IDLE;
endcase
end


always @(*)
begin
case(state)
IDLE:
 begin
input_mem_write = 0;  
input_mem_read = 0;   
                       
 weight_mem_write = 0;
 weight_mem_read  = 0;
                                            
input_reg_store = 0;  
weight_reg_store = 0; 
                                        
     clear_array = 1;     
  compute_enable = 0;  
      shift_enable = 0;        
output_mem_write = 0; 
         
         feed_enable = 0;                       
done = 0;   
busy = 0;          
end

LOAD_MEM:
begin
input_mem_write = 1;  
 input_mem_read = 0;   
                       
  weight_mem_write = 1;
 weight_mem_read  = 0;
                                            
 input_reg_store = 0;  
weight_reg_store = 0; 
                                        
     clear_array = 0;     
  compute_enable = 0;  
      shift_enable = 0;                 
output_mem_write = 0; 
       
       feed_enable = 0;                      
done = 0; 
busy = 1;
end

READ_MEM:
begin
input_mem_write = 0;  
input_mem_read = 1;   
                       
weight_mem_write = 0;
weight_mem_read  = 1;
                                            
 input_reg_store = 0;  
weight_reg_store = 0; 
                                        
     clear_array = 0;     
  compute_enable = 0;  
   shift_enable = 0;           
output_mem_write = 0; 
        
        feed_enable = 0;                     
done = 0; 
busy = 1;
end

LOAD_REG:
begin
input_mem_write = 0;  
input_mem_read = 0;   
                       
weight_mem_write = 0;
weight_mem_read  = 0;
                                            
 input_reg_store = 1;  
weight_reg_store = 1; 
                                        
     clear_array = 0;     
  compute_enable = 0;  
    shift_enable = 0;           
output_mem_write = 0; 
       
       feed_enable = 0;                      
done = 0; 
busy = 1;
end

FEED:
begin

    input_mem_write  = 0;
    input_mem_read   = 0;

    weight_mem_write = 0;
    weight_mem_read  = 0;

    input_reg_store  = 0;
    weight_reg_store = 0;

    clear_array      = 0;
    shift_enable     = 0;
    compute_enable   = 0;

    output_mem_write = 0;
    feed_enable = 1;
    done = 0;
    busy = 1;

end
COMPUTE:
begin
input_mem_write = 0;  
 
input_mem_read = 0;    
                       
weight_mem_write = 0;  
weight_mem_read  = 0;  
                       
 input_reg_store = 0;  
weight_reg_store = 0;  
                       
     clear_array = 0;  
  compute_enable = 1;  
    shift_enable = 1;           
output_mem_write = 0;  

feed_enable = 0;
done = 0;
busy = 1;
end



FLUSH:
begin
input_mem_write = 0;  
 
input_mem_read = 0;    
                       
weight_mem_write = 0;  
weight_mem_read  = 0;  
                       
 input_reg_store = 0;  
weight_reg_store = 0;  
                       
     clear_array = 0;  
  compute_enable = 0;  
      shift_enable = 1;                 
output_mem_write = 1; 

feed_enable = 0;
done = 0;
busy = 1;
end

DONE:
begin

input_mem_write = 0;  
 
input_mem_read = 0;    
                       
weight_mem_write = 0;  
weight_mem_read  = 0;  
                       
 input_reg_store = 0;  
weight_reg_store = 0;  
                       
     clear_array = 0;  
  compute_enable = 0;  
    shift_enable = 0;              
output_mem_write = 0; 

feed_enable = 0;
done = 1;
busy = 0;
end

default:
begin
input_mem_write = 0;  
input_mem_read = 0;   
                       
 weight_mem_write = 0;
 weight_mem_read  = 0;
                                            
input_reg_store = 0;  
weight_reg_store = 0; 
                                        
     clear_array = 1;     
  compute_enable = 0;  
  shift_enable = 0;                      
output_mem_write = 0; 
  
  feed_enable = 0;
  busy = 0;                           
done = 0; 

end
endcase
end
endmodule


///////////////
module ADDRESS_GENERATOR(

 input clk,
    input reset_n,

    // Control signals from FSM
    input input_mem_read,
    input input_mem_write,

    input weight_mem_read,
    input weight_mem_write,

    input output_mem_write,

    // Memory addresses
    output reg [2:0] input_address ,
    output reg [2:0] weight_address,
    output reg [2:0] output_address
);

always @(posedge clk or negedge reset_n)
begin

if(!reset_n)
begin
input_address  <= 3'd0;
weight_address <= 3'd0;
output_address <= 3'd0;

end

else
begin

 if(input_mem_read || input_mem_write)
begin

 if (input_address == 3'd7)
    input_address <= 3'd0;

  else
 input_address <= input_address + 1'b1;
               
end

 if(weight_mem_read || weight_mem_write)
begin

 if (weight_address == 3'd7)
    weight_address <= 3'd0;

  else
 weight_address <= weight_address + 1'b1;
                
end

if(output_mem_write)
begin

 if (output_address == 3'd7)
    output_address <= 3'd0;

  else
 output_address <= output_address + 1'b1;
                
end

end

end


endmodule


/////////////
module CONFIGURATION_REG(
input clk, 
input reset_n, 
input config_write,

//DATA FROM RISC V to CONFIGURATION_REG
input [1:0] config_address,
input [31:0] config_data,


input done, 

// DATA FROM CONFIG_REG TO FSM OF ACCELERATOR
output reg start,
output reg activation_enable
);


always @(posedge clk or negedge reset_n)
begin
if(!reset_n)
begin
start <= 0;
activation_enable <= 0;
end

else if(done)
 begin
 start <= 0;
 end
    
    
else if (config_write)
 begin

case(config_address)

2'b00 : start <= config_data[0];
2'b01 : activation_enable <=  config_data[0];
default :  ;


endcase
end


end
endmodule

module STATUS_REG(
input clk , 
input reset_n,

// inputs from FSM to status registers 
input busy_in, 
input done_in, 

// OUTPUTS FROM STATUS REGISTERS BACK TO RISC V 
output reg busy_out , 
output reg done_out , 
output reg ready
);

always @(*)
begin
busy_out = busy_in;
done_out = done_in;
ready    = ~(busy_in | done_in);


end

endmodule






// INPUT MEMORY, WEIGHT MEMORY, INPUT REGISTER, WEIGHT REGISTER , INPUT SKEW, WEIGHT SKEW 

module INPUT_REGISTER(

    input clk, 
    input store, 
    input reset_n, 

    input signed [3:0] data_out [7:0],
    output reg signed [3:0] data_reg [7:0]

);



integer i;

always @(posedge clk or negedge reset_n)
begin

    if (!reset_n)
    begin
        for (i = 0; i < 8; i = i + 1)
        begin
            data_reg[i]  <= 4'sd0;
        end
    end

    else if (store)
    begin
        for (i = 0; i < 8; i = i + 1)
        begin
            data_reg[i] <= data_out[i];
        end
    end

end

endmodule


module WEIGHT_REGISTER(

    input clk, 
    input store, 
    input reset_n, 

    input signed [3:0] WEIGHT_IN [7:0],
    output reg signed [3:0] weight_reg [7:0]

);



integer i;

always @(posedge clk or negedge reset_n)
begin

    if (!reset_n)
    begin
        for (i = 0; i < 8; i = i + 1)
        begin
            weight_reg[i] <= 4'sd0;
           
        end
    end

    else if (store)
    begin
        for (i = 0; i < 8; i = i + 1)
        begin
            weight_reg[i] <= WEIGHT_IN[i];
        end
    end

end

endmodule

////////
module INPUT_FEATURE_MEMORY(
input clk, 
input write_en, 
input read_en,
input reset_n, 
input [2:0] address,
input signed [3:0] data_in [7:0], 
output reg signed [3:0] data_out [7:0]

);
reg signed [3:0] mem [7:0][7:0];
integer i, j, k;


always @(posedge clk or negedge reset_n)
begin


if (!reset_n)
begin
for (i = 0 ; i < 8 ; i = i + 1)
begin
data_out[i] <= 4'sd0;
end

for (j = 0 ; j < 8 ; j = j + 1)
begin
for (k =0; k < 8; k = k + 1)
begin
mem[j][k] <= 4'sd0;
end
end



end

else if(write_en)
begin
for (i = 0; i < 8 ; i = i + 1)
mem[address][i] <=  data_in[i];
end


else if (read_en)
begin

for (i = 0; i < 8 ; i = i + 1)
 data_out[i]  <= mem[address][i];



end


end
endmodule




//////////
// WEIGHT MEMORY
module WEIGHT_MEMORY(

input signed [3:0] WEIGHT [7:0] , 
input clk , 
input reset_n, 
input [2:0] address, 
input write_en, 
input read_en, 
output reg signed [3:0] WEIGHT_IN [7:0]

);

reg signed [3:0] mem[7:0][7:0];
integer i, j, k;

always @(posedge clk or negedge reset_n)
begin
if (!reset_n)
begin

for (i = 0 ; i < 8 ; i = i + 1)
begin
WEIGHT_IN[i] <= 4'sd0;
end

for (j = 0 ; j < 8 ; j = j + 1)
begin
for (k =0; k < 8; k = k + 1)
begin
mem[j][k] <= 4'sd0;
end
end

end


else if (write_en)
begin

for (i = 0; i < 8 ; i = i + 1)
mem[i][address] <= WEIGHT[i];


end

else if (read_en)
begin

for (i = 0; i < 8 ; i = i + 1)
 WEIGHT_IN[i]  <= mem[i][address];

end

end


endmodule


module INPUT_SKEW(
    input clk,
    input reset_n,
    input shift_enable,
    input feed_enable, 
    input signed [3:0] din [7:0],
    output reg  signed [3:0] dout [7:0]
);

reg signed [3:0] buffer [7:0][7:0];

reg [2:0] row_count;
reg [4:0] compute_count;
integer i, j,k;

always @(posedge clk or negedge reset_n)
begin
if(!reset_n)
begin
for(i = 0; i < 8; i = i + 1)
for (j = 0; j < 8; j = j + 1)
buffer[i][j] <=4'sd0;

row_count <= 0;
end

else if(feed_enable)
begin

for(i = 0; i < 8; i=i+1)
buffer[row_count][i] <= din[i];

if(row_count == 7)
row_count <= 0;

else
row_count <= row_count + 1;


end


end

always @(posedge clk or negedge reset_n)
begin
    if (!reset_n)
        compute_count <= 0;

    else if (shift_enable)
        compute_count <= compute_count + 1'b1;

    else
        compute_count <= 0;
end

always @(*) begin

    for (integer k = 0; k < 8; k = k + 1) begin

        if ((compute_count >= k) &&
            (compute_count < k + 8))

            dout[k] = buffer[k][compute_count - k];

        else
            dout[k] = 0;

    end

end
endmodule



module WEIGHT_SKEW(
    input clk,
    input reset_n,
    input shift_enable,
    input feed_enable,

    input signed [3:0] weight_reg [7:0],
    output reg signed [3:0] WEIGHT_OUT [7:0]
);

reg signed [3:0] buffer [7:0][7:0];

reg [2:0] column_count;
reg [4:0] compute_count;

integer i, j;

always @(posedge clk or negedge reset_n)
begin
    if (!reset_n)
    begin
        for(i = 0; i < 8; i = i + 1)
            for(j = 0; j < 8; j = j + 1)
                buffer[i][j] <= 4'sd0;

        column_count <= 0;
    end

    else if(feed_enable)
    begin
        for(i = 0; i < 8; i = i + 1)
            buffer[i][column_count] <= weight_reg[i];

        if(column_count == 7)
            column_count <= 0;
        else
            column_count <= column_count + 1'b1;
    end
end


always @(posedge clk or negedge reset_n)
begin
    if (!reset_n)
        compute_count <= 0;

    else if (shift_enable)
        compute_count <= compute_count + 1'b1;

    else
        compute_count <= 0;
end


always @(*)
begin
    for(integer k = 0; k < 8; k = k + 1)
    begin
        if((compute_count >= k) &&
           (compute_count < k + 8))

            WEIGHT_OUT[k] = buffer[compute_count-k][k];

        else
            WEIGHT_OUT[k] = 0;
    end
end

endmodule



