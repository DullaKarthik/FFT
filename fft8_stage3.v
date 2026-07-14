`timescale 1ns/1ps
module fft8_stage3 (
    input clk,
    input rst,

    // inputs from Stage-2
    input signed [10:0] sum_in1_r, sum_in1_i,   // z0 or z1
    input signed [10:0] sum_in2_r, sum_in2_i,   // z2 or z3
    input signed [10:0] diff_in1_r, diff_in1_i, // z4 or z5
    input signed [10:0] diff_in2_r, diff_in2_i, // z6 or z7
    input valid_in,

    // outputs: 4 FFT bins at a time
    output reg signed [12:0] X0_r, X0_i,
    output reg signed [12:0] X4_r, X4_i,
    output reg signed [12:0] X2_r, X2_i,
    output reg signed [12:0] X6_r, X6_i,
    output reg valid_out
);

    // ============================
    // Pair counter: 0 = first pair (z0/z2), 1 = second pair (z1/z3)
    // ============================
    reg pair_cnt;

    // ============================
    // Twiddle constants (Q1.7)
    // ============================
    reg signed [7:0] wr1, wi1; // for diff_in1
    reg signed [7:0] wr2, wi2; // for diff_in2

    always @(*) begin
        case(pair_cnt)
            1'b0: begin
                // first cycle: z0/z2 + z4/z6
                wr1 = 127;  wi1 = 0;    // W0
                wr2 = 0;    wi2 = -127; // W2
            end
            1'b1: begin
                // second cycle: z1/z3 + z5/z7
                wr1 = 91;   wi1 = -91;  // W1
                wr2 = -91;  wi2 = -91;  // W3
            end
        endcase
    end

    // ============================
    // Complex multiply: diff*W
    // ============================
    wire signed [18:0] mult1_r, mult1_i;
    wire signed [18:0] mult2_r, mult2_i;

    assign mult1_r = (diff_in1_r * wr1 - diff_in1_i * wi1) >>> 7;
    assign mult1_i = (diff_in1_r * wi1 + diff_in1_i * wr1) >>> 7;

    assign mult2_r = (diff_in2_r * wr2 - diff_in2_i * wi2) >>> 7;
    assign mult2_i = (diff_in2_r * wi2 + diff_in2_i * wr2) >>> 7;

    // ============================
    // Compute FFT bins
    // ============================
    always @(posedge clk or posedge rst) begin
        if(rst) begin
            X0_r <= 0; X0_i <= 0;
            X4_r <= 0; X4_i <= 0;
            X2_r <= 0; X2_i <= 0;
            X6_r <= 0; X6_i <= 0;
            valid_out <= 0;
            pair_cnt <= 0;
        end else begin
            valid_out <= 0;

            if(valid_in) begin
                // Compute outputs for this pair
                X0_r <= sum_in1_r + mult1_r; // X[0] = z0 + W0*z4
                X0_i <= sum_in1_i + mult1_i;

                X4_r <= sum_in1_r - mult1_r; // X[4] = z0 - W0*z4
                X4_i <= sum_in1_i - mult1_i;

                X2_r <= sum_in2_r + mult2_r; // X[2] = z2 + W2*z6
                X2_i <= sum_in2_i + mult2_i;

                X6_r <= sum_in2_r - mult2_r; // X[6] = z2 - W2*z6
                X6_i <= sum_in2_i - mult2_i;

                valid_out <= 1;

                // Toggle pair counter for next clock
                pair_cnt <= ~pair_cnt;
            end
        end
    end

endmodule