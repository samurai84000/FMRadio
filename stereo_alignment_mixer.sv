module stereo_alignment_mixer #(
    parameter DATA_WIDTH = 32,
    parameter DELAY_CYCLES = 64 // Adjust based on your filter group delays
)(
    input  logic clk,
    input  logic rst,
    
    // Path 1: Mono (L+R) from fir_decimator
    input  logic signed [DATA_WIDTH-1:0] mono_in,
    input  logic                         mono_valid,
    
    // Path 2: 38kHz Carrier from fir_pilot_hp
    input  logic signed [DATA_WIDTH-1:0] pilot_38k,
    input  logic                         pilot_valid,
    
    // Aligned Outputs for the next stage (L-R extraction)
    output logic signed [DATA_WIDTH-1:0] aligned_mono,
    output logic signed [DATA_WIDTH-1:0] st_diff_raw, // mono * 38k
    output logic                         mix_valid
);

    // Delay line for Mono signal
    logic signed [DATA_WIDTH-1:0] mono_delay [0:DELAY_CYCLES-1];
    
    // Multiplication result (needs extra width)
    logic signed [(DATA_WIDTH*2)-1:0] mult_wide;

    always_ff @(posedge clk) begin
        if (rst) begin
            mix_valid <= 1'b0;
            for (int i = 0; i < DELAY_CYCLES; i++) mono_delay[i] <= '0;
        end else begin
            // Shift the mono data through the "FIFO" delay line
            if (mono_valid) begin
                mono_delay[0] <= mono_in;
                for (int i = 1; i < DELAY_CYCLES; i++) begin
                    mono_delay[i] <= mono_delay[i-1];
                end
            end
            
            // Align and Multiply
            // We only produce an output when the Pilot path has data ready
            if (pilot_valid) begin
                aligned_mono <= mono_delay[DELAY_CYCLES-1];
                
                // Mixing the 38kHz carrier with the MPX signal 
                // This shifts the (L-R) double-sideband back to baseband
                mult_wide <= mono_delay[DELAY_CYCLES-1] * pilot_38k;
                
                // Truncate/Scale based on your BITS (assume 10 for now)
                st_diff_raw <= mult_wide >>> 10; 
                mix_valid <= 1'b1;
            end else begin
                mix_valid <= 1'b0;
            end
        end
    end

endmodule