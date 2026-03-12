	module fir_decimator #(
    parameter TAPS = 20,
    parameter BITS = 10,
    parameter DECIMATION = 10,
    parameter DATA_WIDTH = 32
)(
    input  logic clk,
    input  logic rst,
    
    // Input Stage
    input  logic signed [DATA_WIDTH-1:0] in_val,
    input  logic                         in_valid,
    
    // Decimated Output Stage
    output logic signed [DATA_WIDTH-1:0] out_val,
    output logic                         out_valid
);

    // Filter Coefficients
    const logic signed [31:0] h [0:19] = {
        32'hFFFFFFFF, 32'hFFFFFFFF, 32'h00000000, 32'h00000002, 
        32'h00000003, 32'h00000001, 32'hFFFFFFF9, 32'hFFFFFFF2, 
        32'hFFFFFFF0, 32'h00000003, 32'h00000028, 32'h00000051, 
        32'h00000063, 32'h00000051, 32'h00000028, 32'h00000003, 
        32'hFFFFFFF0, 32'hFFFFFFF2, 32'hFFFFFFF9, 32'h00000001
    };

    // Delay line (The 'x' array in your C code)
    logic signed [DATA_WIDTH-1:0] dline [0:TAPS-1];
    
    // Decimation Counter
    logic [$clog2(DECIMATION+1):0] count;
    
    // Intermediate accumulator signal
    logic signed [63:0] acc;

    always_ff @(posedge clk) begin
        if (rst) begin
            count     <= '0;
            out_valid <= 1'b0;
            out_val   <= '0;
            for (int i = 0; i < TAPS; i++) begin
                dline[i] <= '0;
            end
        end else if (in_valid) begin
            // 1. Update Shift Register
            // Pushes new data into index 0 and shifts the rest
            for (int i = TAPS-1; i > 0; i--) begin
                dline[i] <= dline[i-1];
            end
            dline[0] <= in_val;

            // 2. Decimation Logic
            if (count == DECIMATION - 1) begin
                count <= '0;
                
                // 3. Multiply-Accumulate logic
                // Using a block-level calculation
                acc = 64'd0;
                for (int j = 0; j < TAPS; j++) begin
                    acc = acc + ($signed(dline[j]) * $signed(h[j]));
                end
                
                // 4. DEQUANTIZE (Right shift by BITS)
                out_val   <= acc >>> BITS;
                out_valid <= 1'b1;
            end else begin
                count     <= count + 1'b1;
                out_valid <= 1'b0;
            end
        end else begin
            out_valid <= 1'b0;
        end
    end

endmodule