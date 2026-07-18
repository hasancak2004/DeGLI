//=======================================
// DeGLI FSM - Ana Kontrol Durum Makinesi 
//=======================================

module degli_fsm #( parameter MAX_ITER = 10 // DeGLI iterasyon sayisi 
    )( 
    input wire clk,
    input wire rst_n,

    // --- Dis kontrol ---
    input  wire                    start,          // Islemi baslat
    output wire                    busy,           // Islem devam ediyor
    output wire                    done,           // Islem bitti
    
    // --- STFT kontrol ---
    output wire                    stft_start,
    input  wire                    stft_done,
    
    // --- DNN kontrol ---
    output wire                    dnn_layer_start,
    output wire [3:0]              dnn_layer_id,   // 0-3 (4 katman)
    output wire                    dnn_glu_enable,
    input  wire                    dnn_layer_done,
    
    // --- iSTFT kontrol ---
    output wire                    istft_start,
    input  wire                    istft_done,
    
    // --- Format donusum ---
    output wire                    q15_to_int8,    // Q1.15 ? INT8 yap
    output wire                    int8_to_q15,    // INT8 ? Q1.15 yap
    
    // --- Durum bilgisi ---
    output wire [3:0]              iter_count,     // Mevcut iterasyon (0..9)
    output wire [3:0]              state_out       // Mevcut durum (debug)
    );

// =====================================================
//  BURASI DOLDURULACAK
// =====================================================
//

//1) State Enumeration Definitions
    typedef enum logic [3:0]{
        IDLE            = 4'h0,
        STFT_RUN        = 4'h1,
        Q15_TO_INT8     = 4'h2,
        FEATURE_PREP    = 4'h3,
        DNN_LAYER0      = 4'h4,
        DNN_LAYER1      = 4'h5,
        DNN_LAYER2      = 4'h6,
        DNN_LAYER3      = 4'h7,
        RESIDUAL_SUB    = 4'h8,
        ITER_CHECK      = 4'h9,
        INT8_TO_Q15     = 4'hA,
        ISTFT_RUN       = 4'hB,
        DONE_STATE      = 4'hC
    } state_type;
    
    state_type current_state, next_state;
    
//2) Internal Trackking Registers and Counters
    reg [3:0] r_iter_count;
    
  //Continious assignments for status and debug outputs
    assign state_out = current_state;
    assign iter_count = r_iter_count;

//3) Sequential State Reister
    always_ff @(posedge clk or negedge rst_n) begin
        if (rst_n == 0) begin
            current_state <= IDLE;
            r_iter_count <= 0;
        end else begin
            current_state <= next_state;
            if (current_state == ITER_CHECK && next_state == FEATURE_PREP)begin
                r_iter_count <= r_iter_count + 1;
            end else if (current_state == DONE_STATE) begin
                r_iter_count <= 0; //clear the counter for the next 'start' trigger 
            end
        end       
    end

//4) Next State Combinational Logic
    always_comb begin
        next_state = current_state; //default assignment
        case(current_state)
            IDLE: begin
                if (start) next_state = STFT_RUN;
            end   
                       
            STFT_RUN: begin
                if (stft_done) next_state = Q15_TO_INT8;
            end   
                       
            Q15_TO_INT8: begin
                next_state = FEATURE_PREP; //unconditional
            end  
                        
            FEATURE_PREP: begin
                next_state = DNN_LAYER0;
            end              
            
            DNN_LAYER0: begin
                if (dnn_layer_done)next_state = DNN_LAYER1;
            end          
            DNN_LAYER1: begin
                if (dnn_layer_done)next_state = DNN_LAYER2;
            end          
            DNN_LAYER2: begin
                if (dnn_layer_done)next_state = DNN_LAYER3;
            end          
            DNN_LAYER3: begin
                if (dnn_layer_done)next_state = RESIDUAL_SUB;
            end  
            RESIDUAL_SUB: begin
                next_state = ITER_CHECK;
            end   
            
            ITER_CHECK: begin
                if (r_iter_count < MAX_ITER)
                    next_state = FEATURE_PREP;
                else
                    next_state = INT8_TO_Q15;
            end 
            
            INT8_TO_Q15: begin
                next_state = ISTFT_RUN;
            end 
                 
            ISTFT_RUN: begin
                if (istft_done)next_state = DONE_STATE;
            end 
                 
            DONE_STATE: begin
                next_state = IDLE;
            end    
                         
            default: begin
                next_state = IDLE;
            end
        endcase 
    end

//5)OUTPUT SIGNAL GENERATION LOGIC
    logic       r_busy;
    logic       r_done;
    logic       r_stft_start;
    logic       r_dnn_layer_start;
    logic [3:0] r_dnn_layer_id;
    logic       r_dnn_glu_enable;
    logic       r_istft_start;
    logic       r_q15_to_int8;
    logic       r_int8_to_q15;

    always_comb begin
        // --- Default Values (Prevents Latches) ---
        r_busy            = 1'b1; 
        r_done            = 1'b0;
        r_stft_start      = 1'b0;
        r_dnn_layer_start = 1'b0;
        r_dnn_layer_id    = 4'd0;
        r_dnn_glu_enable  = 1'b0;
        r_istft_start     = 1'b0;
        r_q15_to_int8     = 1'b0;
        r_int8_to_q15     = 1'b0;
        
        case (current_state)
            
            IDLE: begin
                r_busy = 1'b0;
            end   
                       
            STFT_RUN: begin
                r_stft_start = 1'b1;
            end   
                       
            Q15_TO_INT8: begin
                r_q15_to_int8 = 1'b1;
            end                      
           
            DNN_LAYER0: begin
                r_dnn_layer_start = 1'b1;
                r_dnn_layer_id    = 4'd0;
                r_dnn_glu_enable  = 1'b1;
            end          
            DNN_LAYER1: begin
                r_dnn_layer_start = 1'b1;
                r_dnn_layer_id    = 4'd1;
                r_dnn_glu_enable  = 1'b1;
            end    
            DNN_LAYER2: begin
                r_dnn_layer_start = 1'b1;
                r_dnn_layer_id    = 4'd2;
                r_dnn_glu_enable  = 1'b1;
            end    
            DNN_LAYER3: begin
                r_dnn_layer_start = 1'b1;
                r_dnn_layer_id    = 4'd3;
                r_dnn_glu_enable  = 1'b0;
            end    
            
            INT8_TO_Q15: begin
                r_int8_to_q15     = 1'b1;
            end 
                 
            ISTFT_RUN: begin
                r_istft_start     = 1'b1;
            end 
                 
            DONE_STATE: begin
               r_done             = 1'b1;
            end    
                         
            default: begin
                r_busy = 1'b1;
            end           
        endcase
    end
    
    assign busy            = r_busy;
    assign done            = r_done;
    assign stft_start      = r_stft_start;
    assign dnn_layer_start = r_dnn_layer_start;
    assign dnn_layer_id    = r_dnn_layer_id;
    assign dnn_glu_enable  = r_dnn_glu_enable;
    assign istft_start     = r_istft_start;
    assign q15_to_int8     = r_q15_to_int8;
    assign int8_to_q15     = r_int8_to_q15;






//  Durum gecisleri:
//
//  IDLE
//    ?? start=1 ? STFT_RUN
//
//  STFT_RUN
//    ?? stft_done=1 ? Q15_TO_INT8
//
//  Q15_TO_INT8
//    ?? donusum bitti ? FEATURE_PREP
//
//  FEATURE_PREP
//    ?? 6-ch giris hazir ? DNN_LAYER0
//
//  DNN_LAYER0 ? DNN_LAYER1 ? DNN_LAYER2 ? DNN_LAYER3
//    (her katman: layer_start=1, layer_done bekle)
//
//  RESIDUAL_SUB
//    ?? Pc1 - DNN cikisi hesapla ? ITER_CHECK
//
//  ITER_CHECK
//    ?? iter_count < MAX_ITER ? FEATURE_PREP (dongu)
//    ?? iter_count == MAX_ITER ? INT8_TO_Q15
//
//  INT8_TO_Q15
//    ?? donusum bitti ? ISTFT_RUN
//
//  ISTFT_RUN
//    ?? istft_done=1 ? DONE_STATE
//
//  DONE_STATE
//    ?? done=1 ? IDLE
//
endmodule