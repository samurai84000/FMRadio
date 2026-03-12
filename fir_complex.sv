module fir_complex #(
    parameter TAPS = 20,
    parameter BITS = 10,
    parameter DATA_WIDTH = 32
)(
    input  logic clk,
    input  logic rst,
    
    input  logic signed [DATA_WIDTH-1:0] i_in,
    input  logic signed [DATA_WIDTH-1:0] q_in,
    input  logic iq_in_valid,
    
    output logic signed [DATA_WIDTH-1:0] i_out,
    output logic signed [DATA_WIDTH-1:0] q_out,
    output logic iq_out_valid
);

    const logic signed [31:0] h [0:19] = '{
        32'hFFFFFFFF, 32'hFFFFFFFF, 32'h00000000, 32'h00000002, 
        32'h00000003, 32'h00000001, 32'hFFFFFFF9, 32'hFFFFFFF2, 
        32'hFFFFFFF0, 32'h00000003, 32'h00000028, 32'h00000051, 
        32'h00000063, 32'h00000051, 32'h00000028, 32'h00000003, 
        32'hFFFFFFF0, 32'hFFFFFFF2, 32'hFFFFFFF9, 32'h00000001
    };

    logic signed [DATA_WIDTH-1:0] dline_i [0:TAPS-1];
    logic signed [DATA_WIDTH-1:0] dline_q [0:TAPS-1];
    
    logic signed [63:0] acc_i;
    logic signed [63:0] acc_q;

    always_ff @(posedge clk) begin
        if (rst) begin
            iq_out_valid <= 1'b0;
            i_out <= '0;
            q_out <= '0;
            for (int i = 0; i < TAPS; i++) begin
                dline_i[i] <= '0;
                dline_q[i] <= '0;
            end
        end else if (iq_in_valid) begin
            // 1. Shift Register
            dline_i[0] <= i_in;
            dline_q[0] <= q_in;
            for (int i = 1; i < TAPS; i++) begin
                dline_i[i] <= dline_i[i-1];
                dline_q[i] <= dline_q[i-1];
            end

            // 2. MAC Calculation
            acc_i = 0; 
            acc_q = 0;
            for (int j = 0; j < TAPS; j++) begin
                acc_i = acc_i + (dline_i[j] * h[j]);
                acc_q = acc_q + (dline_q[j] * h[j]);
            end

            // 3. Output Assignment
            i_out <= acc_i >>> BITS;
            q_out <= acc_q >>> BITS;
            iq_out_valid <= 1'b1;

            // Debug Print for FIR processing
            $display("@ %0t: [FIR_PROC] IN_I: %0d | FIR_OUT_I: %0d", $time, i_in, acc_i >>> BITS);
        end else begin
            iq_out_valid <= 1'b0;
        end
    end
endmodule