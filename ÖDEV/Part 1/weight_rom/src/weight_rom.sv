//=========================================
//=== Weight ROM - INT8 katsayi bellegi ===
//=========================================

//1) Structural Components

module weight_rom #(
    parameter    DATA_WIDTH = 8, 
    parameter    ADDR_WIDTH = 17,      // 2^17 = 131072 > 112000 parametre 
    parameter    TOTAL_WORDS = 112000  // Toplam parametre sayisi 
    )( 
    input  wire                  clk, 
    input  wire [ADDR_WIDTH-1:0] addr, 
    output reg [DATA_WIDTH-1:0]  dout
    );
    
    localparam string HEX_FILE_PATH = "C:/YONGA/OpenHardware/HW1/WeightRom/weights.hex";

// =====================================================
//  BURASI DOLDURULACAK
// =====================================================

    (*rom_style = "block"*) logic [DATA_WIDTH-1:0] memory_matrix [0:(1<<ADDR_WIDTH)-1];
    

//2) Initializatiion Method
    initial begin
        for (int i = 0; i <= (1<< ADDR_WIDTH) -1; i++) begin
            memory_matrix[i] = 8'd0;
        end
        
        $readmemh(,memory_matrix);
    end

//3) Synchronous Read Logic
    always_ff @ (posedge clk) begin
        dout     <=    memory_matrix[addr];
    end
    

endmodule

