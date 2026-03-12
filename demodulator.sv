module demodulator #(
    parameter DATA_WIDTH = 32,
    parameter BITS = 10
)(
    input  logic clk,
    input  logic rst,
    
    // Input from FIR Filter
    input  logic signed [DATA_WIDTH-1:0] i_in,
    input  logic signed [DATA_WIDTH-1:0] q_in,
    input  logic iq_in_valid,
    
    // Demodulated Audio Output
    output logic signed [DATA_WIDTH-1:0] audio_out,
    output logic                         audio_valid
);

    // Registers to store the previous sample (delayed by 1)
    logic signed [DATA_WIDTH-1:0] i_prev;
    logic signed [DATA_WIDTH-1:0] q_prev;
    
    // Intermediate products (64-bit to prevent overflow)
    logic signed [63:0] prod1; // Qn * I_{n-1}
    logic signed [63:0] prod2; // In * Q_{n-1}

    always_ff @(posedge clk) begin
        if (rst) begin
            i_prev      <= '0;
            q_prev      <= '0;
            audio_out   <= '0;
            audio_valid <= 1'b0;
        end else if (iq_in_valid) begin
            // 1. Calculate Cross-Products
            prod1 <= $signed(q_in) * $signed(i_prev);
            prod2 <= $signed(i_in) * $signed(q_prev);
            
            // 2. Extract Phase Difference (Numerically approximate dtheta)
            // We shift right by BITS to re-align fixed-point scaling
            audio_out <= (prod1 - prod2) >>> BITS;
            
            // 3. Update Delay Line
            i_prev <= i_in;
            q_prev <= q_in;
            
            audio_valid <= 1'b1;
        end else begin
            audio_valid <= 1'b0;
        end
    end
endmodule