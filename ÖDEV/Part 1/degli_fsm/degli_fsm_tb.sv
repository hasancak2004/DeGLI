`timescale 1ns / 1ps

module degli_fsm_tb;

    // --- Parameters ---
    parameter MAX_ITER = 10;
    parameter CLK_PERIOD = 10; // 100 MHz

    // --- Clock & Reset ---
    logic clk;
    logic rst_n;

    // --- Testbench Stimulus Signals ---
    logic       start;
    wire        busy;
    wire        done;
    wire        stft_start;
    logic       stft_done;
    wire        dnn_layer_start;
    wire [3:0]  dnn_layer_id;
    wire        dnn_glu_enable;
    logic       dnn_layer_done;
    wire        istft_start;
    logic       istft_done;
    wire        q15_to_int8;
    wire        int8_to_q15;
    wire [3:0]  iter_count;
    wire [3:0]  state_out;

    // --- Device Under Test (DUT) ---
    degli_fsm #(
        .MAX_ITER(MAX_ITER)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .busy(busy),
        .done(done),
        .stft_start(stft_start),
        .stft_done(stft_done),
        .dnn_layer_start(dnn_layer_start),
        .dnn_layer_id(dnn_layer_id),
        .dnn_glu_enable(dnn_glu_enable),
        .dnn_layer_done(dnn_layer_done),
        .istft_start(istft_start),
        .istft_done(istft_done),
        .q15_to_int8(q15_to_int8),
        .int8_to_q15(int8_to_q15),
        .iter_count(iter_count),
        .state_out(state_out)
    );

    // --- Clock Generation ---
    always #(CLK_PERIOD/2) clk = ~clk;

    // --- Automatic Handshake Tasks ---
    // Simulates the hardware blocks responding to the FSM triggers
    always @(posedge clk) begin
        if (stft_start) begin
            repeat(2) @(posedge clk); // Simulate processing delay
            stft_done <= 1'b1;
        end else begin
            stft_done <= 1'b0;
        end
    end

    always @(posedge clk) begin
        if (dnn_layer_start) begin
            // Verify GLU rules on the fly based on current layer ID
            if (dnn_layer_id < 3 && !dnn_glu_enable) begin
                $error("[ERROR] GLU should be ENABLED for Layer %0d", dnn_layer_id);
            end
            if (dnn_layer_id == 3 && dnn_glu_enable) begin
                $error("[ERROR] GLU should be DISABLED for Layer 3");
            end

            repeat(3) @(posedge clk); // Simulate layer execution delay
            dnn_layer_done <= 1'b1;
        end else begin
            dnn_layer_done <= 1'b0;
        end
    end

    always @(posedge clk) begin
        if (istft_start) begin
            repeat(2) @(posedge clk); 
            istft_done <= 1'b1;
        end else begin
            istft_done <= 1'b0;
        end
    end

    // --- Verification Sequence ---
    initial begin
        // Initialize Signals
        clk   = 1'b0;
        rst_n = 1'b0;
        start = 1'b0;

        // Reset Sequence
        #(CLK_PERIOD * 2);
        rst_n = 1'b1;
        #(CLK_PERIOD);

        // Assert system is ready and resting
        assert(state_out == 4'h0) else $error("FSM failed to boot into IDLE.");
        assert(busy == 1'b0) else $error("Busy flag active during IDLE state.");

        // Start processing execution
        $display("[STATUS] Starting DeGLI FSM Transition and Loop Verification...");
        start = 1'b1;
        @(posedge clk);
        start = 1'b0;

        // Wait for the FSM to navigate the 10 DeGLI iterations
        fork
            begin
                // Timeout watchdog guard
                #(CLK_PERIOD * 500);
                $error("[TIMEOUT] FSM got stuck or failed to exit the loop block.");
                $finish;
            end
            begin
                // Monitor loop execution counts
                while (iter_count < MAX_ITER) begin
                    @(posedge clk);
                    if (state_out == 4'h9) begin
                        $display("[LOOPINFO] Processing DeGLI Iteration Pass: %0d", iter_count);
                    end
                end
                
                // Wait for completion flag
                wait(done == 1'b1);
                $display("[STATUS] FSM successfully completed all %0d loops.", MAX_ITER);
            end
        join_any
        disable fork;

        // Final Verification checks after completion
        @(posedge clk);
        assert(state_out == 4'h0) else $error("FSM failed to loop smoothly back to IDLE.");
        assert(busy == 1'b0) else $error("Busy flag failed to drop after done sequence.");
        assert(iter_count == 4'd0) else $error("Iteration counter did not reset cleanly.");

        $display("[SUCCESS] All state transitions, handshakes, and GLU conditions verified.");
        $finish;
    end

endmodule