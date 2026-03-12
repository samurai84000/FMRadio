module fir_pilot_hp #(
    parameter TAPS = 32,
    parameter BITS = 10,
    parameter DATA_WIDTH = 32
)(
    input  logic clk,
    input  logic rst,
    input  logic signed [DATA_WIDTH-1:0] in_val,
    input  logic                         in_valid,
    output logic signed [DATA_WIDTH-1:0] out_val,
    output logic                         out_valid
);

    // HP_COEFFS from fm_radio.h (Clean up filter for 38kHz)
    const logic signed [31:0] h [0:31] = '{
        32'hfffffff2, 32'hffffffec, 32'hffffffe9, 32'hffffffe9, 
        32'hfffffff0, 32'h00000000, 32'h0000001a, 32'h0000003b, 
        32'h0000005a, 32'h0000006b, 32'h00000065, 32'h00000042, 
        32'hffffffff, 32'hffffff9f, 32'hffffff32, 32'hffffff00, 
        32'hffffff00, 32'hffffff32, 32'hffffff9f, 32'hffffffff, 
        32'h00000042, 32'h00000065, 32'h0000006b, 32'h0000005a, 
        32'h0000003b, 32'h0000001a, 32'h00000000, 32'hfffffff0, 
        32'hffffffe9, 32'hffffffe9, 32'hffffffec, 32'hfffffff2
    };

    logic signed [DATA_WIDTH-1:0] dline [0:TAPS-1];
    logic signed [63:0] acc;

    always_ff @(posedge clk) begin
        if (rst) begin
            out_valid <= 1'b0;
            out_val   <= '0;
            for (int i = 0; i < TAPS; i++) dline[i] <= '0;
        end else if (in_valid) begin
            // Shift Register
            for (int i = TAPS-1; i > 0; i--) dline[i] <= dline[i-1];
            dline[0] <= in_val;

            // Multiply-Accumulate
            acc = 64'd0;
            for (int j = 0; j < TAPS; j++) begin
                acc = acc + ($signed(dline[j]) * $signed(h[j]));
            end
            
            // Scaling (Dequantize)
            out_val   <= acc >>> BITS;
            out_valid <= 1'b1;
        end else begin
            out_valid <= 1'b0;
        end
    end
endmodule