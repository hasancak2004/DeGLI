`timescale 1ns / 1ps

//========================================= 
//I2S Driver - ADAU1761 Ses Codec Surucu 
//Tasarimci: Hasan 
// Proje: DeGLI FPGA 
//==========================================




module i2s_driver #( parameter DATA_WIDTH = 16 //16-bit PCM 
)( 
    input wire clk, // Sistem clock (100 MHz) 
    input wire rst_n,

    
    // --- I2S fiziksel pinler ---
    // Codec ve FPGA arasindaki iletisim hatti (comm. bus)
    input  wire                    i2s_bclk,      // Bit clock (codec'ten)
    input  wire                    i2s_lrclk,     // Left/Right clock (codec'ten)
    input  wire                    i2s_din,       // Seri veri girisi (codec'ten)
    output wire                    i2s_dout,      // Seri veri cikisi (codec'e)
    output wire                    i2s_mclk,      // Master clock (codec'e, 12.288 MHz)
    
    // --- Paralel veri arayuzu ---
    output wire [DATA_WIDTH-1:0]   rx_data,       // FPGA'ye gelen/Alinan ses verisi (16-bit PCM)
    output wire                    rx_valid,      // Veri gecerli
    input  wire                    rx_ready,
    
    input  wire [DATA_WIDTH-1:0]   tx_data,       // Gonderilecek ses verisi
    input  wire                    tx_valid,
    output wire                    tx_ready
    );
    
// =====================================================
//  BURASI DOLDURULACAK
// =====================================================

//Internal Signal Interconnections
//needed for the communication of seperate sub-modules

    wire [DATA_WIDTH-1:0] rx_core_data;
    wire                  rx_core_valid;
    
    wire [DATA_WIDTH-1:0] tx_core_data;
    wire                  tx_core_reg; 
    wire                  tx_fifo_empty;
    wire                  tx_fifo_full;
    wire                  rx_fifo_empty;


//1. MCLK Generation Instance 
    clk_wiz_mclk u_mclk_gen (
        .clk         (clk),
        .rst_n       (rst_n),
        .i2s_mclk    (i2s_mclk)
    );

//2. I2S Receiver Serial to Parallel Core Instance

    i2s_rx_core #(
        .DATA_WIDTH(DATA_WIDTH)
    ) u_rx_core (
        .bclk                 (i2s_bclk),
        .rst_n                (rst_n),
        .lrclk                (i2s_lrclk),
        .din                  (i2s_din),
        .rx_parallel_data     (rx_core_data),
        .rx_parallel_valid    (rx_core_valid)    
    );

//3. Input CDC Buffer (Input FIFO) Instance
    async_fifo #(
        .DATA_WIDTH (DATA_WIDTH),
        .ADDR_WIDTH (4)
    ) u_input_fifo(
        .wr_clk (i2s_bclk),
        .wr_rst_n (rst_n),
        .wr_en (rx_core_valid),
        .wr_data (rx_core_data),
        
        .full (), // handled by slot bit count calculations, thus we don't have rx_fifo_full
    
        
        .rd_clk (clk),
        .rd_rst_n (rst_n),
        .rd_en (rx_ready),
        .rd_data (rx_data),
        
        .empty(rx_fifo_empty)
    );
    
    // Drive top-level RX valid output from the FIFO empty status flag
    assign rx_valid = !rx_fifo_empty;
    

 
  
//4. Output CDC Buffer ( Output FIFO) Instance

    async_fifo #(
        .DATA_WIDTH (DATA_WIDTH),
        .ADDR_WIDTH (4)
    ) u_output_fifo(
        .wr_clk (clk),
        .wr_rst_n (rst_n),
        .wr_en (tx_valid && tx_ready),
        .wr_data (tx_data),
        
        .full (tx_fifo_full), 
    
        
        .rd_clk (i2s_bclk),
        .rd_rst_n (rst_n),
        .rd_en (tx_core_reg),
        .rd_data (tx_core_data),
        
        .empty(tx_fifo_empty)
    );

//Drive top level TX ready output from the FIFO full stats flag 
    assign tx_ready = !tx_fifo_full;

//5. Instantation of I2S Transmitter Parallel-to-Serial Core
    i2s_tx_core #(
        .DATA_WIDTH (DATA_WIDTH)
    )u_tx_core(
        .bclk                 (i2s_bclk),
        .rst_n                (rst_n),
        .lrclk                (i2s_lrclk),
        .dout                 (i2s_dout),
        .tx_parallel_reg      (tx_core_reg),
        .tx_parallel_data     (tx_core_data),
        .tx_fifo_empty        (tx_fifo_empty)
        );

//  I2S protokolu:
//    - BCLK yukselen kenarinda bit okunur/yazilir
//    - LRCLK = 0: sol kanal, LRCLK = 1: sag kanal
//    - MSB first, 16-bit
//    - MCLK = 256 x fs = 256 x 22050 = 5.6448 MHz
//      (veya 12.288 MHz, codec ayarina bagli)
//
//  Clock domain crossing gerekebilir (I2S clock ? sys clock)
//
endmodule