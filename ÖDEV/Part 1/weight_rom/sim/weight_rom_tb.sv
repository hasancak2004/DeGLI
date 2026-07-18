`timescale 1ns / 1ps
module weight_rom_tb;

//1) testbench header
    localparam CLK_PERIOD = 10;
    localparam ADDR_WIDTH = 17;
    localparam DATA_WIDTH = 8;
   
    logic                     clk;
    logic [ADDR_WIDTH-1:0]    addr;
    logic [DATA_WIDTH-1:0]    dout;
//2) Design Under Test DUT
    weight_rom #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) uut (
        .clk(clk),
        .addr(addr),
        .dout(dout)
    );
    
//3) clock generation
    always #(CLK_PERIOD/2) clk = ~clk;
    
//4)
    initial begin 
            clk = 0;
            addr = 0;
            dout = 0;
            #20;
            
         $display("=================================================");
         $display("=================================================");
         //test case 1: check start of conv1r.weight
         addr = 17'd0;
         @(posedge clk); #1; // memory_matrix also read at the rising clock edge; withoout a tiny dealy we might get the old value
         $display("Address 0    | Expected 01 | Got: %h", dout);     
         
         //test case 2: check start of conv1r.weight
         addr = 17'd1439;
         @(posedge clk); #1;
         $display("Address 1439 | Expected fe | Got: %h", dout);
         
       //test case 3: check 2nd adress of conv1r.weight
         addr = 17'd1440;
         @(posedge clk); #1;
         $display("Address 1440 | Expected 00 | Got: %h", dout);
         
       //test case 4: scan a small consecutive window
         $display("--- Scanning first 5 entries of conv1g.weight ---");
         begin
             logic [7:0] expected_values [0:4] = '{8'h01, 8'hff, 8'hfe, 8'hff, 8'h00};
             
             for (int i = 0; i <= 4; i++) begin
                addr =17'd16094 + i;
                @(posedge clk); #1;
                $display("Address%d| Expected %h | Got: %h", addr, expected_values[i] ,dout);
         end        
     end
     



     
    
    #10;
    $display("Simulation completed. Verify the printed 'Got' hex values match your hex file! ");
    $finish;
    end
endmodule
