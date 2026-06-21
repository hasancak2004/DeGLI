`timescale 1ns / 1ps

module SigmoidSymLut_tb;

    // Sinyal Tanımlamaları
    logic        clk;
    logic        rst_n;
    logic [15:0] x_in;
    logic [7:0]  y_out;

    // UUT (Unit Under Test) Entegrasyonu
    SigmoidSymLut uut (
        .clk(clk),
        .rst_n(rst_n),
        .x_in(x_in),
        .y_out(y_out)
    );

    // Clock Üretici (100 MHz -> 10ns periyot)
    always #5 clk = ~clk;

    // Test Senaryoları
    initial begin
        // Başlangıç Koşulları
        clk = 0;
        rst_n = 0;
        x_in = 0;
        #20;
        rst_n = 1; // Resetten çıkar
        #10;

        // Test 1: Merkez Nokta x = 0.0 (Beklenen Çıkış: ~128 yani 0.5)
        x_in = 16'h0000; 
        #10;
        
        // Test 2: Pozitif Kesirli Değer x = +1.0 (Q8.8 karşılığı 0x0100 -> Beklenen: ~187)
        x_in = 16'h0100; 
        #10;

        // Test 3: Negatif Kesirli Değer x = -1.0 (2's complement karşılığı 0xFF00 -> Beklenen: ~69)
        x_in = 16'hFF00; 
        #10;

        // Test 4: Pozitif Doyum (Kırpma) Bölgesi x = +10.0 (0x0A00 -> Beklenen: ~255)
        x_in = 16'h0A00;
        #10;

        // Test 5: Negatif Doyum (Kırpma) Bölgesi x = -10.0 (0xF600 -> Beklenen: ~0)
        x_in = 16'hF600;
        #10;

        #50;
        $finish;
    end

endmodule
