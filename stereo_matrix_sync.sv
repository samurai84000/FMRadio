module stereo_matrix_sync #(
    parameter DATA_WIDTH = 32,
    parameter FIFO_DEPTH = 128 
)(
    input  logic clk,
    input  logic rst,
    input  logic signed [DATA_WIDTH-1:0] lpr_in,
    input  logic                         v_lpr,
    input  logic signed [DATA_WIDTH-1:0] lmr_in,
    input  logic                         v_lmr,
    // Dual outputs to ensure both components get the same matched pair
    output logic signed [DATA_WIDTH-1:0] lpr_out,
    output logic signed [DATA_WIDTH-1:0] lmr_out,
    output logic                         audio_valid
);

    logic signed [DATA_WIDTH-1:0] lpr_fifo_out;
    logic lpr_fifo_empty;
    logic lpr_fifo_rd_en;

    assign lpr_fifo_rd_en = v_lmr && !lpr_fifo_empty;

    sync_fifo #(.WIDTH(DATA_WIDTH), .DEPTH(FIFO_DEPTH)) u_lpr_buffer (
        .clk(clk), .rst(rst), .din(lpr_in), .wr_en(v_lpr),
        .rd_en(lpr_fifo_rd_en), .dout(lpr_fifo_out), .empty(lpr_fifo_empty), .full()
    );

    always_ff @(posedge clk) begin
        if (rst) begin
            audio_valid <= 1'b0;
            lpr_out     <= '0;
            lmr_out     <= '0;
        end else if (lpr_fifo_rd_en) begin
            lpr_out     <= lpr_fifo_out;
            lmr_out     <= lmr_in;
            audio_valid <= 1'b1;
        end else begin
            audio_valid <= 1'b0;
        end
    end
endmodule