module fir_audio_lmr #(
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

    // AUDIO_LMR_COEFFS from fm_radio.h
    const logic signed [31:0] h [0:31] = '{
        32'hFFFFFFFD, 32'hFFFFFFFA, 32'hFFFFFFF5, 32'hFFFFFFEB,
        32'hFFFFFFDB, 32'hFFFFFFC7, 32'hFFFFFFAE, 32'hFFFFFF93,
        32'hFFFFFF79, 32'hFFFFFF61, 32'hFFFFFF4F, 32'hFFFFFF45,
        32'hFFFFFF41, 32'hFFFFFF41, 32'hFFFFFF45, 32'hFFFFFF4F,
        32'hFFFFFF4F, 32'hFFFFFF45, 32'hFFFFFF41, 32'hFFFFFF41,
        32'hFFFFFF45, 32'hFFFFFF4F, 32'hFFFFFF61, 32'hFFFFFF79,
        32'hFFFFFF93, 32'hFFFFFFAE, 32'hFFFFFFC7, 32'hFFFFFFDB,
        32'hFFFFFFEB, 32'hFFFFFFF5, 32'hFFFFFFFA, 32'hFFFFFFFD
    };

    logic signed [DATA_WIDTH-1:0] dline [0:TAPS-1];
    logic [3:0] count;

    always_ff @(posedge clk) begin
        if (rst) begin
            out_valid <= 1'b0;
            count     <= 0;
            for (int i = 0; i < TAPS; i++) dline[i] <= '0;
        end else if (in_valid) begin
            for (int i = TAPS-1; i > 0; i--) dline[i] <= dline[i-1];
            dline[0] <= in_val;

            if (count == DECIMATION - 1) begin
                logic signed [63:0] acc;
                acc = 64'd0;
                for (int j = 0; j < TAPS; j++) begin
                    acc = acc + (dline[j] * h[j]);
                end
                out_val   <= acc >>> BITS;
                out_valid <= 1'b1;
                count     <= 0;
            end else begin
                count     <= count + 1;
                out_valid <= 1'b0;
            end
        end else begin
            out_valid <= 1'b0;
        end
    end
endmodule