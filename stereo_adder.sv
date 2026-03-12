module stereo_adder #(
    parameter DATA_WIDTH = 32
)(
    input  logic                         clk,
    input  logic                         rst,
    input  logic signed [DATA_WIDTH-1:0] lpr_in,
    input  logic signed [DATA_WIDTH-1:0] lmr_in,
    input  logic                         valid_in,
    output logic signed [DATA_WIDTH-1:0] left_out,
    output logic                         valid_out
);

    always_ff @(posedge clk) begin
        if (rst) begin
            left_out  <= '0;
            valid_out <= 1'b0;
        end else if (valid_in) begin
            left_out  <= lpr_in + lmr_in;
            valid_out <= 1'b1;
        end else begin
            valid_out <= 1'b0;
        end
    end

endmodule