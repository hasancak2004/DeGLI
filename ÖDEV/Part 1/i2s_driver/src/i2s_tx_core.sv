//module i2s_tx_core#(
//    parameter DATA_WIDTH = 16
//    )(
//    input  logic                    bclk,
//    input  logic                    rst_n,
//    input  logic                    lrclk,                 
   
//    output logic                    dout,
//    output logic                    tx_parallel_reg,
    
//    input  logic [DATA_WIDTH-1:0]   tx_parallel_data,
//    input  logic                    tx_fifo_empty        
//    );
    
//    logic [DATA_WIDTH-1:0] shift_reg;
//    logic [5:0]            bit_cnt;
//    logic                  lrclk_delayed;
//    logic                  lrclk_edge;
    
//    always_ff @(posedge bclk or negedge rst_n) begin
//        if(!rst_n)
//            lrclk_delayed <= 1'b0;
//        else    
//            lrclk_delayed <= lrclk;
//    end
    
//    assign lrclk_edge = lrclk ^ lrclk_delayed;
    
//    always_ff @(posedge bclk or negedge rst_n) begin
//        if (!rst_n) begin
//            shift_reg        <= '0;
//            bit_cnt          <= '0;
//            dout             <= 1'b0;
//            tx_parallel_reg  <= 1'b0;
            
//        end else begin
//            tx_parallel_reg <= 1'b0;
            
//            if(lrclk_edge) begin
//                bit_cnt <= '0;
//                // Fetch next sample right at the beginning of the Left channel slot transition
//                if(!lrclk && !tx_fifo_empty) begin
//                    shift_reg        <= tx_parallel_data;
//                    tx_parallel_reg <= 1'b1; // Pulse read to FIFO
//                end
//                dout <= 1'b0; // Force cycle 0 to be the mandatory I2S setup 0 delay
//            end else begin
//                bit_cnt <= bit_cnt + 1'b1;
            
//                // Transmit bits serially over the first 16 valid data cycles (Cycles 1 to 16)
//                if (bit_cnt >= 1'b1 && bit_cnt <= DATA_WIDTH) begin
//                    dout      <= shift_reg[DATA_WIDTH-1];
//                    shift_reg <= {shift_reg[DATA_WIDTH-2:0], 1'b0};           
//                end else begin
//                    // Force pad the remaining bits to zero for the rest of the 32-bit slot
//                    dout <= 1'b0;  
//                end
//            end          
//        end
//    end   
//endmodule

module i2s_tx_core#(
    parameter DATA_WIDTH = 16
    )(
    input  logic                    bclk,
    input  logic                    rst_n,
    input  logic                    lrclk,                 
   
    output logic                    dout,
    output logic                    tx_parallel_reg,
    
    input  logic [DATA_WIDTH-1:0]   tx_parallel_data,
    input  logic                    tx_fifo_empty        
    );
    
    logic [DATA_WIDTH-1:0] shift_reg;
    logic [5:0]            bit_cnt;
    logic                  lrclk_delayed;
    logic                  lrclk_edge;
    logic                  fetch_pending; // waiting to pull the sample for this frame
    
    always_ff @(posedge bclk or negedge rst_n) begin
        if(!rst_n)
            lrclk_delayed <= 1'b0;
        else    
            lrclk_delayed <= lrclk;
    end
    
    assign lrclk_edge = lrclk ^ lrclk_delayed;
    
    always_ff @(posedge bclk or negedge rst_n) begin
        if (!rst_n) begin
            shift_reg        <= '0;
            bit_cnt          <= '0;
            dout             <= 1'b0;
            tx_parallel_reg  <= 1'b0;
            fetch_pending    <= 1'b0;
            
        end else begin
            tx_parallel_reg <= 1'b0;
            
            if(lrclk_edge) begin
                bit_cnt <= '0;
                dout <= 1'b0; // Force cycle 0 to be the mandatory I2S setup 0 delay
                // Arm a fetch request at the start of the Left channel slot.
                // Don't gate this on tx_fifo_empty here - that flag comes
                // through a CDC synchronizer and may not have settled yet.
                if (!lrclk)
                    fetch_pending <= 1'b1;
            end else begin
                bit_cnt <= bit_cnt + 1'b1;
            
                // Transmit bits serially over the first 16 valid data cycles (Cycles 1 to 16)
                if (bit_cnt >= 1'b1 && bit_cnt <= DATA_WIDTH) begin
                    dout      <= shift_reg[DATA_WIDTH-1];
                    shift_reg <= {shift_reg[DATA_WIDTH-2:0], 1'b0};           
                end else begin
                    // Force pad the remaining bits to zero for the rest of the 32-bit slot
                    dout <= 1'b0;  
                end
            end

            // Keep retrying every cycle (instead of only once, right at
            // lrclk_edge) until the FIFO actually has data - this avoids
            // racing the empty-flag's CDC synchronizer.
            if (fetch_pending && !tx_fifo_empty) begin
                shift_reg       <= tx_parallel_data;
                tx_parallel_reg <= 1'b1; // Pulse read to FIFO
                fetch_pending   <= 1'b0;
            end
        end
    end   
endmodule