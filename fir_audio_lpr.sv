module fir_audio_lpr #(
    parameter TAPS = 32,
    parameter BITS = 10,
    parameter DECIMATION = 8,
    parameter DATA_WIDTH = 32
)(
    input  logic clk,
    input  logic rst,
    input  logic signed [DATA_WIDTH-1:0] in_val,
    input  logic                         in_valid,
    output logic signed [DATA_WIDTH-1:0] out_val,
    output logic                         out_valid
);

    // Coefficients from fm_radio.h (LPR_COEFFS)
    const logic signed [31:0] h [0:31] = '{
        32'h00000002, 32'h00000005, 32'h0000000a, 32'h00000015,
        32'h00000024, 32'h00000038, 32'h00000051, 32'h0000006c,
        32'h00000086, 32'h0000009e, 32'h000000b0, 32'h000000ba,
        32'h000000be, 32'h000000be, 32'h000000ba, 32'h000000b0,
        32'h000000b0, 32'h000000ba, 32'h000000be, 32'h000000be,
        32'h000000ba, 32'h000000b0, 32'h0000009e, 32'h00000086,
        32'h0000006c, 32'h00000051, 32'h00000038, 32'h00000024,
        32'h00000015, 32'h0000000a, 32'h00000005, 32'h00000002
    };

    logic signed [DATA_WIDTH-1:0] dline [0:TAPS-1];
    logic [3:0] count;

    // Forces a synchronous boundary that the RTL viewer will recognize as a block
    always_ff @(posedge clk) begin
        if (rst) begin
            out_val   <= '0;
            out_valid <= 1'b0;
            count     <= '0;
            for (int i = 0; i < TAPS; i++) dline[i] <= '0;
        end else if (in_valid) begin
            // Shift register (Sequential state)
            for (int i = TAPS-1; i > 0; i--) dline[i] <= dline[i-1];
            dline[0] <= in_val;

            if (count == DECIMATION - 1) begin
                logic signed [63:0] acc;
                acc = 64'd0;
                for (int j = 0; j < TAPS; j++) begin
                    acc = acc + (dline[j] * h[j]);
                end
                out_val   <= acc >>> BITS; // Registered Output
                out_valid <= 1'b1;
                count     <= '0;
            end else begin
                count     <= count + 4'd1;
                out_valid <= 1'b0;
            end
        end else begin
            out_valid <= 1'b0;
        end
    end
endmodule