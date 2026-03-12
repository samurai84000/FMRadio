module fm_radio_top #(
    parameter BITS = 10,
    parameter OUT_WIDTH = 32
)(
    input  logic clk,
    input  logic rst,
    
    // IQ Input
    input  logic [31:0] data_in,
    input  logic        data_valid,
    output logic        ready,
    
    // Final Reconstructed Outputs
    output logic signed [OUT_WIDTH-1:0] audio_left,
    output logic signed [OUT_WIDTH-1:0] audio_right,
    output logic                        audio_valid
);

    // --- Internal Signal Declarations ---
    logic signed [OUT_WIDTH-1:0] reader_i, reader_q, fir_i, fir_q, raw_mpx;
    logic                        reader_valid, fir_valid, mpx_valid;

    logic signed [OUT_WIDTH-1:0] pilot_19k, pilot_sq, pilot_38k, st_diff_raw;
    logic                        v_19k, v_sq, v_38k, st_mix_valid;

    logic signed [OUT_WIDTH-1:0] l_plus_r_raw, l_minus_r_raw;
    logic                        v_lpr_raw, v_lmr_raw;

    // Synchronized signals for Matrixing
    logic signed [OUT_WIDTH-1:0] lpr_sync, lmr_sync;
    logic                        v_sync;

    assign ready = !rst;

    // -------------------------------------------------------------------------
    // 1. FRONT END (Explicit Mappings)
    // -------------------------------------------------------------------------
    iq_reader #(.BITS(BITS), .OUT_WIDTH(OUT_WIDTH)) u_reader (
        .clk(clk), .rst(rst), .data_in(data_in), .data_valid(data_valid),
        .fifo_ready(ready), .i_out(reader_i), .q_out(reader_q), .iq_valid(reader_valid)
    );

    fir_complex #(.TAPS(20), .BITS(BITS)) u_channel_fir (
        .clk(clk), .rst(rst), .i_in(reader_i), .q_in(reader_q), .iq_in_valid(reader_valid),
        .i_out(fir_i), .q_out(fir_q), .iq_out_valid(fir_valid)
    );

    demodulator #(.BITS(BITS)) u_demod (
        .clk(clk), .rst(rst), .i_in(fir_i), .q_in(fir_q), .iq_in_valid(fir_valid),
        .audio_out(raw_mpx), .audio_valid(mpx_valid)
    );

    // -------------------------------------------------------------------------
    // 2. MONO & STEREO PATHS
    // -------------------------------------------------------------------------
    fir_audio_lpr #(.DATA_WIDTH(OUT_WIDTH)) u_fir_lpr (
        .clk(clk), .rst(rst), .in_val(raw_mpx), .in_valid(mpx_valid), 
        .out_val(l_plus_r_raw), .out_valid(v_lpr_raw)
    );

    fir_pilot_bpf u_bpf (
        .clk(clk), .rst(rst), .in_val(raw_mpx), .in_valid(mpx_valid), 
        .out_val(pilot_19k), .out_valid(v_19k)
    );

    pilot_mult u_doubler (
        .clk(clk), .rst(rst), .x_in(pilot_19k), .y_in(pilot_19k), 
        .in_valid(v_19k), .out_val(pilot_sq), .out_valid(v_sq)
    );

    fir_pilot_hp u_hpf (
        .clk(clk), .rst(rst), .in_val(pilot_sq), .in_valid(v_sq), 
        .out_val(pilot_38k), .out_valid(v_38k)
    );
    
    stereo_alignment_mixer #(.DELAY_CYCLES(33)) u_mixer (
        .clk(clk), .rst(rst), .mono_in(raw_mpx), .mono_valid(mpx_valid), 
        .pilot_38k(pilot_38k), .pilot_valid(v_38k), 
        .st_diff_raw(st_diff_raw), .mix_valid(st_mix_valid)
    );

    fir_audio_lmr #(.DATA_WIDTH(OUT_WIDTH)) u_fir_lmr (
        .clk(clk), .rst(rst), .in_val(st_diff_raw), .in_valid(st_mix_valid), 
        .out_val(l_minus_r_raw), .out_valid(v_lmr_raw)
    );

    // -------------------------------------------------------------------------
    // 3. HANDSHAKE (The "Waiting Room")
    // -------------------------------------------------------------------------
    stereo_matrix_sync #(.DATA_WIDTH(OUT_WIDTH)) u_sync (
        .clk(clk), .rst(rst),
        .lpr_in(l_plus_r_raw), .v_lpr(v_lpr_raw),
        .lmr_in(l_minus_r_raw), .v_lmr(v_lmr_raw),
        .lpr_out(lpr_sync), .lmr_out(lmr_sync), 
        .audio_valid(v_sync)
    );

    // -------------------------------------------------------------------------
    // 4. RECONSTRUCTION (Adder & Subtractor)
    // -------------------------------------------------------------------------
    
    stereo_adder #(.DATA_WIDTH(OUT_WIDTH)) u_add (
        .clk(clk), .rst(rst),
        .lpr_in(lpr_sync), .lmr_in(lmr_sync), .valid_in(v_sync),
        .left_out(audio_left), .valid_out(audio_valid) 
    );

    stereo_subtractor #(.DATA_WIDTH(OUT_WIDTH)) u_sub (
        .clk(clk), .rst(rst),
        .lpr_in(lpr_sync), .lmr_in(lmr_sync), .valid_in(v_sync),
        .right_out(audio_right), .valid_out() // Valid from u_add is sufficient
    );

endmodule