module pilot_mult #(
    parameter DATA_WIDTH = 32,
    parameter BITS = 10
)(
    input  logic clk,
    input  logic rst,
    input  logic signed [DATA_WIDTH-1:0] x_in,
    input  logic signed [DATA_WIDTH-1:0] y_in,
    input  logic                         in_valid,
    output logic signed [DATA_WIDTH-1:0] out_val,
    output logic                         out_valid
);

    // Internal 64-bit product to prevent overflow during multiplication
    logic signed [63:0] product;

    always_ff @(posedge clk) begin
        if (rst) begin
            out_val   <= '0;
            out_valid <= 1'b0;
            product   <= '0;
        end else if (in_valid) begin
            // 1. Perform signed multiplication
            product <= $signed(x_in) * $signed(y_in);
            
            // 2. Apply Gain-Corrected Scaling
            // Squaring a quantized signal (x * x) results in BITS*2 scaling.
            // Shifting by only (BITS-2) instead of the full (BITS) 
            // provides a 4x gain boost to help the 38kHz carrier 
            // overcome the small amplitudes seen in your simulation.
            out_val <= product >>> (BITS - 2);
            
            out_valid <= 1'b1;
        end else begin
            out_valid <= 1'b0;
        end
    end

endmodule