`timescale 1 ns / 1 ns

module fm_radio_tb ();

    localparam string INPUT_NAME = "packed_usrp.txt"; 
    localparam string LOG_NAME   = "sim_results.csv";
    localparam CLOCK_PERIOD = 10;
    localparam TEST_SIZE    = 50000; // Increased to ensure FIFO fills and sync stabilizes

    logic clk = 1'b0;
    logic rst = 1'b0;
    logic [31:0] data_in;
    logic        data_valid, ready;

    // Final Reconstructed Outputs from DUT
    logic signed [31:0] audio_left;
    logic signed [31:0] audio_right;
    logic               audio_valid;

    logic [31:0] test_mem [0:TEST_SIZE-1]; 
    integer i, file_h;

    always #(CLOCK_PERIOD/2) clk = ~clk; 

    // Instantiate the Top Level with the new Adder/Subtractor architecture
    fm_radio_top #(
        .BITS(10),
        .OUT_WIDTH(32)
    ) dut (
        .clk(clk),
        .rst(rst),
        .data_in(data_in),
        .data_valid(data_valid),
        .ready(ready),
        .audio_left(audio_left),
        .audio_right(audio_right),
        .audio_valid(audio_valid)
    );

    initial begin
        // Load USRP hex data
        $readmemh(INPUT_NAME, test_mem);
        
        // Open log file
        file_h = $fopen(LOG_NAME, "w");
        if (!file_h) begin
            $display("Error: Could not open log file %s", LOG_NAME);
            $finish;
        end
        
        // CSV Header for easy import into Excel/MATLAB
        $fdisplay(file_h, "time,left_2L,right_2R");

        // Global Reset
        rst = 1'b1;
        data_valid = 1'b0;
        #(CLOCK_PERIOD * 10);
        rst = 1'b0;
        $display("Starting Simulation...");

        // Feed data into the pipeline
        for (i = 0; i < TEST_SIZE; i++) begin 
            @(posedge clk);
            if (ready) begin 
                data_in = test_mem[i];
                data_valid = 1'b1; 
            end else begin
                i = i - 1; // Wait for DUT ready
                data_valid = 1'b0; 
            end
        end

        // Allow pipeline to flush
        data_valid = 1'b0;
        #(CLOCK_PERIOD * 2000); 
        
        $display("Simulation Complete. Results saved to %s", LOG_NAME);
        $fclose(file_h);
        $finish; 
    end

    // Monitor and Log Output
    // Since we are using the sync-handshake, audio_valid triggers 
    // only when LPR and LMR are perfectly matched.
    always @(posedge clk) begin
        if (!rst && audio_valid) begin
            $fdisplay(file_h, "%0t,%d,%d", $time, $signed(audio_left), $signed(audio_right));
        end
    end

endmodule