module clk_wiz_mclk(
    input logic  clk,         // 100 MHz System Clock
    input logic  rst_n,       // Active-Low reset 
    
    output logic i2s_mclk     // 12.288 MHz Master Clokc output
    );
    
    // 32 bit  phase accumulator for fractional frequency division
    // INCrement = (desired f/source f) *2^(register width)
    // INC = 12.288 / 100 * 2^32 = 527,785,501
    
   localparam logic [31:0]  INC = 32'd527785501;
   
   logic [31:0] phase_acc ; 
   
    always_ff @ (posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            phase_acc <= '0;
            i2s_mclk <= 1'b0;
        end else begin
            phase_acc <= phase_acc + INC;
            
            //MSB acts as a 50% duty-cycled 12.288 MHz clock 
            i2s_mclk <= phase_acc[31];
        end  
    
   end
        
    
endmodule
