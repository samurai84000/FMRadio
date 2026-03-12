module fir_pilot_bpf #(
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

    // Pilot Tone Band-Pass Filter (19 kHz) Coefficients from fm_radio.h
    const logic signed [31:0] h [0:31] = '{
        32'h0000000e, 32'h0000001f, 32'h00000034, 32'h00000048, 
        32'h0000004e, 32'h00000036, 32'hfffffff8, 32'hffffff98, 
        32'hffffff2d, 32'hfffffeda, 32'hfffffec3, 32'hfffffefe, 
        32'hffffff8a, 32'h0000004a, 32'h0000010f, 32'h000001a1, 
        32'h000001a1, 32'h0000010f, 32'h0000004a, 32'hffffff8a, 
        32'hfffffefe, 32'hfffffec3, 32'hfffffeda, 32'hffffff2d, 
        32'hffffff98, 32'hfffffff8, 32'h00000036, 32'h0000004e, 
        32'h00000048, 32'h00000034, 32'h0000001f, 32'h0000000e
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

            // MAC Operation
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