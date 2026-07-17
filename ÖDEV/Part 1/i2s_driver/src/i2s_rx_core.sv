//module i2s_rx_core#(
//    parameter DATA_WIDTH = 16
//)(
//    input  logic                      bclk,
//    input  logic                      rst_n,
//    input  logic                      lrclk,
//    input  logic                      din, 
       
//    output logic [DATA_WIDTH-1:0]    rx_parallel_data,
//    output logic                      rx_parallel_valid
//    );
    
//    // Match the shift register length exactly to your target word size to prevent bit scattering
//    logic [DATA_WIDTH-1:0]  shift_reg; 
//    logic [5:0]      bit_cnt;
//    logic            lrclk_delayed;
//    logic            lrclk_edge;
    
//    always_ff @(posedge bclk or negedge rst_n) begin
//        if(!rst_n)
//            lrclk_delayed <= 1'b0;
//        else
//            lrclk_delayed <= lrclk;
//    end    
    
//    assign lrclk_edge = lrclk ^ lrclk_delayed;
    
//    always_ff @(posedge bclk or negedge rst_n)begin
//        if(!rst_n) begin
//        shift_reg        <= '0;
//        bit_cnt          <= '0;
//        rx_parallel_data <= '0;
//        rx_parallel_valid <= 1'b0;
//        end else begin
//            rx_parallel_valid <= 1'b0;
            
//            if(lrclk_edge) 
//                bit_cnt <= '0;
//            else
//                bit_cnt <= bit_cnt + 1;     
            
//            // Restricting the shift window to cycles 1 to 16 keeps data perfectly bounded
//            if (bit_cnt >= 1 && bit_cnt <= DATA_WIDTH) begin
//                shift_reg <= {shift_reg[DATA_WIDTH-2:0], din}; //newly arrived serial din bit is added to the register as LSB
//            end
            
//            //only left channel is captured
//            if(!lrclk && (bit_cnt == DATA_WIDTH )) begin
//                rx_parallel_data <= {shift_reg[DATA_WIDTH-2:0], din}; // newly arrived din is added and then parallel 16-bit data isready for transmission
//                rx_parallel_valid <= 1'b1; // gives a signal to FIFO to send the parallel 16 bit data
//            end   
//        end 
//    end
    
    
//endmodule

module i2s_rx_core#(
    parameter DATA_WIDTH = 16
)(
    input  logic                       bclk,
    input  logic                       rst_n,
    input  logic                       lrclk,
    input  logic                       din, 
       
    output logic [DATA_WIDTH-1:0]    rx_parallel_data,
    output logic                      rx_parallel_valid
    );
    
    logic [DATA_WIDTH-1:0]  shift_reg; 
    logic [5:0]      bit_cnt;
    logic            lrclk_delayed;
    logic            lrclk_edge;
    
    always_ff @(posedge bclk or negedge rst_n) begin
        if(!rst_n)
            lrclk_delayed <= 1'b0;
        else
            lrclk_delayed <= lrclk;
    end    
    
    assign lrclk_edge = lrclk ^ lrclk_delayed;
    
    always_ff @(posedge bclk or negedge rst_n)begin
        if(!rst_n) begin
        shift_reg        <= '0;
        bit_cnt          <= '0;
        rx_parallel_data <= '0;
        rx_parallel_valid <= 1'b0;
        end else begin
            rx_parallel_valid <= 1'b0;

            if (!lrclk) begin
                // Left channel: shift a bit in on every cycle, including the
                // very cycle the LRCLK edge is detected (MSB arrives here).
                shift_reg <= {shift_reg[DATA_WIDTH-2:0], din};

                if (lrclk_edge)
                    bit_cnt <= 6'd1;
                else
                    bit_cnt <= bit_cnt + 1'b1;

                // After DATA_WIDTH bits have been shifted in (this cycle
                // being the last one), the freshly-shifted value is ready.
                if (!lrclk_edge && (bit_cnt == DATA_WIDTH - 1)) begin
                    rx_parallel_data  <= {shift_reg[DATA_WIDTH-2:0], din};
                    rx_parallel_valid <= 1'b1;
                end
            end else begin
                bit_cnt <= '0;
            end
        end 
    end
endmodule