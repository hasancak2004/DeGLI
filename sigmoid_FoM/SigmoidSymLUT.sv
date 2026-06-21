`timescale 1ns / 1ps
//memory array size 2^11 x 8 bits

module SigmoidSymLut(
    input logic        clk,
    input logic        rst_n,   // rst_n == 0 => reset.
    input logic [15:0] x_in,    //Q8.8 input.
    
    output logic [7:0] y_out    //Q8.8 output(0.255).

    );
    
    logic        sign_bit;
    logic [14:0] abs_x;         //|x|.
    
    assign sign_bit = x_in[15]; //MSB gives the sign (+, -).
    
    // I) 2's complement of the input.
    always_comb begin
        if (sign_bit) // sign_bit == 1 => x_in <= 0
            abs_x = ~x_in[14:0] + 1'b1; //2's complement to make: - => +
        else          // sign_bit == 0 => x_in >= 0
            abs_x = x_in[14:0];
    end
    
    //II) Saturation and Mapping
    // if 8 < |x| ; |x| = 2047
    logic [10:0] rom_address; //2^11 = 2048: 11 bti addres for 2038 rows of LUT
    
    always_comb begin
        if (abs_x >= 15'd2048)
            rom_address = 11'd2047; // since the output converges and incrmentation is small after 8 we just adress to same adress with the value of the saturation point()
        else
            rom_address = abs_x[10:0]; //if it is between 0 and sat_point; it just holds its own value[10:0] represents [0:2047]
    end
    
    //3) BRAM(ROM) initilization
    // we make vivado define a specific hardware memory block
    //(*...*) == Synthesis Attribute, a direct command to Vivado
    //(* rom_style = "block" *): tells Vivado to use Block RAM(BRAM), not sliced RAMs or LUTs
    (* rom_style = "block" *) logic [7:0] rom [0:2047]; //memory matrix is defined; 2048 rows of 8 bits => ROM a 2D Memory Array/ 2048x8 matrix
    
    //python LUT table file is uploaded to the memory from 0th to 2047th row.
    // initial => happens at t = 0 when FPGA gets power.
    initial begin
        $readmemh("C:/YONGA/OpenHardware/sigmoid_sym_rom.mem",rom);
    end 
    
    //synchron BRAM read
    //1 cycle latency
    logic [7:0]    rom_data_reg; 
    logic          sign_reg; //sign info also should be carried to avoid sign mismatch.
    
    always_ff @(posedge clk) begin
        if(!rst_n) begin //reset
            rom_data_reg <= 8'd0;
            sign_reg     <= 1'b0;
        end else begin
            rom_data_reg <= rom[rom_address];
            sign_reg     <= sign_bit;
        end
    end    
    
    //4) Symmetry correction
    
    always_comb begin
        if (sign_reg)//*
            y_out = 8'd255 - rom_data_reg;
        else
            y_out = rom_data_reg;
    end
    
    
   // *begin-end can be avoidded on 1 line if-else statement
    
    
endmodule
