// Hardware implementation of your multiply_n function
module pilot_mult #(
    parameter DATA_WIDTH = 32,
    parameter BITS = 10 // Used for DEQUANTIZE scaling
)(
    input  logic clk,
    input  logic signed [DATA_WIDTH-1:0] x_in,
    input  logic signed [DATA_WIDTH-1:0] y_in,
    input  logic                         in_valid,
    output logic signed [DATA_WIDTH-1:0] out_val,
    output logic                         out_valid
);
    // Intermediate product needs double the width to prevent overflow
    logic signed [(2*DATA_WIDTH)-1:0] product;

    always_ff @(posedge clk) begin
        if (in_valid) begin
            product <= x_in * y_in;
            // DEQUANTIZE: Shift right by BITS to restore fixed-point scale
            out_val <= product >>> BITS; 
            out_valid <= 1'b1;
        end else begin
            out_valid <= 1'b0;
        end
    end
endmodule