//Module Definiton, 
//Declaration of parameters and ports

module async_fifo #(
    parameter DATA_WIDTH = 16,
    parameter ADDR_WIDTH = 4
    )(
    //Write Domain / Intake
    input  logic                     wr_clk, 
    input  logic                     wr_rst_n,
    input  logic                     wr_en ,
    input  logic [DATA_WIDTH-1:0]    wr_data, 
    
    output logic                     full,
    
    //Read Domain / Discharge
    input  logic                     rd_clk,   
    input  logic                     rd_rst_n,   
    input  logic                     rd_en,   
    
    output logic [DATA_WIDTH-1:0]    rd_data,
    output logic                     empty
    );
    
    //Calculating the total # of phys. memory rows.
    localparam int DEPTH = 1 << ADDR_WIDTH; //left-shift to gain 2^addr_width
    
    // Dual-Port Memory Array, Storage Gri
    // Can be written and read at the same time
    logic [DATA_WIDTH-1:0] mem [0: DEPTH-1]; //16X16 matrix
    
    //3) Pointer and Synchronizer Register Decleration
    // pointers are 1-bit wider to count the laps
    logic [ADDR_WIDTH:0] wr_ptr, rd_ptr;
    logic [ADDR_WIDTH:0] wr_ptr_gray, rd_ptr_gray; // gray code pointers are used to avoid fake pointer values
        
    
    // Multi= Stage Synchronzier Chains
    logic [ADDR_WIDTH:0] wr_ptr_gray_sync1, wr_ptr_gray_sync2;
    logic [ADDR_WIDTH:0] rd_ptr_gray_sync1, rd_ptr_gray_sync2;
    
    // 4) Memory Write and Read Logic
    always_ff @(posedge wr_clk) begin
        if(wr_en && !full) 
            mem[wr_ptr[ADDR_WIDTH-1:0]] <= wr_data;   //part-select slicing we only look th elowest 4 bits for the equal row in mem.
                                                      //5'b0_0000 => row 0, 5'b0_1110 => row 14, 5'b1_0010 => row 2(loops back to start)                                                                                               
    end
    
    // Cont. Assignment reads the data pointed to by the read register
    // it is combinational logic => the door is kept open 
    // no need to wait a cc. to read data
    assign rd_data = mem[rd_ptr[ADDR_WIDTH-1:0]];
    
    //5. Write Domain Engine: handles writing, Gray Conversion and syncing the reader pointer
    always_ff @(posedge wr_clk or negedge wr_rst_n) begin
        if(!wr_rst_n) begin
            wr_ptr             <= '0;
            wr_ptr_gray        <= '0;
            rd_ptr_gray_sync1  <= '0;
            rd_ptr_gray_sync2  <= '0;     
                   
        end else begin
            if(wr_en && !full) begin
                wr_ptr       <=  wr_ptr + 1'b1;
                wr_ptr_gray  <= (wr_ptr + 1'b1) ^ ((wr_ptr +1'b1)>> 1); //binary to gray formula
            end
            //Passing the read pointer across the border into the write domain.2-FF buffer is used to prevent jumping bit values between 2 asynchronous domains.
            rd_ptr_gray_sync1 <= rd_ptr_gray;
            rd_ptr_gray_sync2 <= rd_ptr_gray_sync1;
        end
    end
    
    //6) Read Domain Engine: 
    //Handles reading, gray conversion, and syncing writer/pointer
    always_ff @(posedge rd_clk or negedge rd_rst_n) begin
        if(!rd_rst_n) begin
            rd_ptr             <= '0;
            rd_ptr_gray        <= '0;
            wr_ptr_gray_sync1  <= '0;
            wr_ptr_gray_sync2  <= '0;
        end else begin 
            if(rd_en && !empty) begin
                rd_ptr <= rd_ptr + 1'b1;
                rd_ptr_gray <= (rd_ptr + 1'b1) ^ ((rd_ptr + 1'b1) >>1 ); //Binary to gray formula
            end        
            
            //Pass the Write Pointer acrros the boundary to intp the read domain via 2 registers/ FF's
            wr_ptr_gray_sync1 <= wr_ptr_gray;
            wr_ptr_gray_sync2 <= wr_ptr_gray_sync1;
        
        end
    end
    
    //7) Status Flag Geneative Logic
    
    assign empty = (rd_ptr_gray == wr_ptr_gray_sync2);
    
    assign full = (wr_ptr_gray == {~rd_ptr_gray_sync2[ADDR_WIDTH:ADDR_WIDTH - 1],
                                    rd_ptr_gray_sync2[ADDR_WIDTH-2:0]});     
    
    
    
    


endmodule
