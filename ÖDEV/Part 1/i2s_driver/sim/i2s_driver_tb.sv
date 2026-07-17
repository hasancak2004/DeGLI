`timescale 1ns / 1ps

module i2s_driver_tb;

    parameter DATA_WIDTH = 16;
    
    // Inputs to UUT
    logic clk;
    logic rst_n;
    logic i2s_bclk;
    logic i2s_lrclk;
    logic i2s_din;
    logic rx_ready;
    logic [DATA_WIDTH-1:0] tx_data;
    logic tx_valid;

    // Outputs from UUT
    logic i2s_dout;
    logic i2s_mclk;
    logic [DATA_WIDTH-1:0] rx_data;
    logic rx_valid;
    logic tx_ready;

    int i;

    //---------------------------------------------------------
    // 1. UUT Instantiation (Corrected to match i2s_driver.sv ports)
    //---------------------------------------------------------
    i2s_driver #(
        .DATA_WIDTH(DATA_WIDTH)
    ) UUT (
        .clk(clk),
        .rst_n(rst_n),
        .i2s_bclk(i2s_bclk),
        .i2s_lrclk(i2s_lrclk),
        .i2s_din(i2s_din),
        .i2s_dout(i2s_dout),
        .i2s_mclk(i2s_mclk),
        
        // Parallel Interface Ports
        .rx_data(rx_data),
        .rx_valid(rx_valid),
        .rx_ready(rx_ready),
        
        .tx_data(tx_data),
        .tx_valid(tx_valid),
        .tx_ready(tx_ready)
    );

    //---------------------------------------------------------
    // 2. Clock Generation Loops
    //---------------------------------------------------------
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk; // 100 MHz Master System Clock
    end

    initial begin
        i2s_bclk = 1'b0;
        forever #163 i2s_bclk = ~i2s_bclk; // I2S bit clock (~3.07 MHz)
    end

    //---------------------------------------------------------
    // 3. Simple Stimulus Vector Loop
    //---------------------------------------------------------
    initial begin
        // Reset state
        rst_n    = 1'b0;
        i2s_lrclk = 1'b1;
        i2s_din   = 1'b0;
        rx_ready  = 1'b1;
        tx_data   = 16'hABCD; // Give the transmitter data to send out
        tx_valid  = 1'b1;      // Keep transmitter ready to feed the output FIFO

        #100;
        rst_n = 1'b1;
        #200;

        // --- Start I2S Frame (Left Channel) ---
        @(negedge i2s_bclk);
        i2s_lrclk = 1'b0; 

        // Shift in sample 0x5A3C bit by bit to verify RX
        for (i = DATA_WIDTH-1; i >= 0; i--) begin
            i2s_din = (16'h5A3C >> i) & 1'b1;
            @(negedge i2s_bclk);
        end

        // Pad the remainder of the 32-bit slot with zeros
        repeat(16) begin
            i2s_din = 1'b0;
            @(negedge i2s_bclk);
        end

        // --- Switch to Right Channel Frame ---
        i2s_lrclk = 1'b1;
        
        // Wait another 32 cycles to watch the FIFOs process data domains
        repeat(32) @(negedge i2s_bclk);

        $finish;
    end

endmodule