module iq_reader #(
    parameter BITS = 10,
    parameter OUT_WIDTH = 32 
)(
    input  logic clk,
    input  logic rst,
    input  logic [31:0] data_in,
    input  logic        data_valid,
    input  logic        fifo_ready, 
  
    output logic signed [OUT_WIDTH-1:0] i_out,
    output logic signed [OUT_WIDTH-1:0] q_out,
    output logic                        iq_valid
);
    // Internal signals
    logic [15:0] raw_i_bits, raw_q_bits;

    // 1. Reconstruct bytes [cite: 38]
    assign raw_i_bits = {data_in[15:8], data_in[7:0]};
    assign raw_q_bits = {data_in[31:24], data_in[23:16]};

    always_ff @(posedge clk) begin
        if (rst) begin
            i_out    <= '0;
            q_out    <= '0;
            iq_valid <= 1'b0;
        end else if (data_valid && fifo_ready) begin
            // 2. Cast to 32-bit FIRST, then shift to avoid 16-bit truncation
            i_out    <= OUT_WIDTH'($signed(raw_i_bits)) <<< BITS;
            q_out    <= OUT_WIDTH'($signed(raw_q_bits)) <<< BITS;
            iq_valid <= 1'b1;
            
            $display("@ %0t: [HW_FIXED] IN: %h | I: %0d | Q: %0d", 
                     $time, data_in, 
                     OUT_WIDTH'($signed(raw_i_bits)) <<< BITS, 
                     OUT_WIDTH'($signed(raw_q_bits)) <<< BITS);
        end else begin
            iq_valid <= 1'b0;
        end
    end
endmodule