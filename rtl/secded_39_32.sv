module secded_encoder (
    input  logic [31:0] data_in,
    output logic [38:0] cw_out
);
    logic [37:0] h;
    always_comb begin
        h = 38'b0;
        h[ 2] = data_in[ 0]; // pos 3
        h[ 4] = data_in[ 1]; // pos 5
        h[ 5] = data_in[ 2]; // pos 6
        h[ 6] = data_in[ 3]; // pos 7
        h[ 8] = data_in[ 4]; // pos 9
        h[ 9] = data_in[ 5]; // pos 10
        h[10] = data_in[ 6]; // pos 11
        h[11] = data_in[ 7]; // pos 12
        h[12] = data_in[ 8]; // pos 13
        h[13] = data_in[ 9]; // pos 14
        h[14] = data_in[10]; // pos 15
        h[16] = data_in[11]; // pos 17
        h[17] = data_in[12]; // pos 18
        h[18] = data_in[13]; // pos 19
        h[19] = data_in[14]; // pos 20
        h[20] = data_in[15]; // pos 21
        h[21] = data_in[16]; // pos 22
        h[22] = data_in[17]; // pos 23
        h[23] = data_in[18]; // pos 24
        h[24] = data_in[19]; // pos 25
        h[25] = data_in[20]; // pos 26
        h[26] = data_in[21]; // pos 27
        h[27] = data_in[22]; // pos 28
        h[28] = data_in[23]; // pos 29
        h[29] = data_in[24]; // pos 30
        h[30] = data_in[25]; // pos 31
        h[32] = data_in[26]; // pos 33
        h[33] = data_in[27]; // pos 34
        h[34] = data_in[28]; // pos 35
        h[35] = data_in[29]; // pos 36
        h[36] = data_in[30]; // pos 37
        h[37] = data_in[31]; // pos 38
        h[ 0] = h[2] ^ h[4] ^ h[6] ^ h[8] ^ h[10] ^ h[12] ^ h[14] ^ h[16] ^ h[18] ^ h[20] ^ h[22] ^ h[24] ^ h[26] ^ h[28] ^ h[30] ^ h[32] ^ h[34] ^ h[36]; // p1
        h[ 1] = h[2] ^ h[5] ^ h[6] ^ h[9] ^ h[10] ^ h[13] ^ h[14] ^ h[17] ^ h[18] ^ h[21] ^ h[22] ^ h[25] ^ h[26] ^ h[29] ^ h[30] ^ h[33] ^ h[34] ^ h[37]; // p2
        h[ 3] = h[4] ^ h[5] ^ h[6] ^ h[11] ^ h[12] ^ h[13] ^ h[14] ^ h[19] ^ h[20] ^ h[21] ^ h[22] ^ h[27] ^ h[28] ^ h[29] ^ h[30] ^ h[35] ^ h[36] ^ h[37]; // p4
        h[ 7] = h[8] ^ h[9] ^ h[10] ^ h[11] ^ h[12] ^ h[13] ^ h[14] ^ h[23] ^ h[24] ^ h[25] ^ h[26] ^ h[27] ^ h[28] ^ h[29] ^ h[30]; // p8
        h[15] = h[16] ^ h[17] ^ h[18] ^ h[19] ^ h[20] ^ h[21] ^ h[22] ^ h[23] ^ h[24] ^ h[25] ^ h[26] ^ h[27] ^ h[28] ^ h[29] ^ h[30]; // p16
        h[31] = h[32] ^ h[33] ^ h[34] ^ h[35] ^ h[36] ^ h[37]; // p32
        cw_out[37:0] = h;
        cw_out[38]   = ^h; // overall parity
    end
endmodule

module secded_decoder (
    input  logic [38:0] cw_in,
    output logic [31:0] data_out,
    output logic        single_err,
    output logic        double_err
);
    logic [5:0]  syn;
    logic        overall_p;
    logic [38:0] fixed;

    always_comb begin
        syn[0] = cw_in[0] ^ cw_in[2] ^ cw_in[4] ^ cw_in[6] ^ cw_in[8] ^ cw_in[10] ^ cw_in[12] ^ cw_in[14] ^ cw_in[16] ^ cw_in[18] ^ cw_in[20] ^ cw_in[22] ^ cw_in[24] ^ cw_in[26] ^ cw_in[28] ^ cw_in[30] ^ cw_in[32] ^ cw_in[34] ^ cw_in[36];
        syn[1] = cw_in[1] ^ cw_in[2] ^ cw_in[5] ^ cw_in[6] ^ cw_in[9] ^ cw_in[10] ^ cw_in[13] ^ cw_in[14] ^ cw_in[17] ^ cw_in[18] ^ cw_in[21] ^ cw_in[22] ^ cw_in[25] ^ cw_in[26] ^ cw_in[29] ^ cw_in[30] ^ cw_in[33] ^ cw_in[34] ^ cw_in[37];
        syn[2] = cw_in[3] ^ cw_in[4] ^ cw_in[5] ^ cw_in[6] ^ cw_in[11] ^ cw_in[12] ^ cw_in[13] ^ cw_in[14] ^ cw_in[19] ^ cw_in[20] ^ cw_in[21] ^ cw_in[22] ^ cw_in[27] ^ cw_in[28] ^ cw_in[29] ^ cw_in[30] ^ cw_in[35] ^ cw_in[36] ^ cw_in[37];
        syn[3] = cw_in[7] ^ cw_in[8] ^ cw_in[9] ^ cw_in[10] ^ cw_in[11] ^ cw_in[12] ^ cw_in[13] ^ cw_in[14] ^ cw_in[23] ^ cw_in[24] ^ cw_in[25] ^ cw_in[26] ^ cw_in[27] ^ cw_in[28] ^ cw_in[29] ^ cw_in[30];
        syn[4] = cw_in[15] ^ cw_in[16] ^ cw_in[17] ^ cw_in[18] ^ cw_in[19] ^ cw_in[20] ^ cw_in[21] ^ cw_in[22] ^ cw_in[23] ^ cw_in[24] ^ cw_in[25] ^ cw_in[26] ^ cw_in[27] ^ cw_in[28] ^ cw_in[29] ^ cw_in[30];
        syn[5] = cw_in[31] ^ cw_in[32] ^ cw_in[33] ^ cw_in[34] ^ cw_in[35] ^ cw_in[36] ^ cw_in[37];
        overall_p = ^cw_in;
        fixed = cw_in;
        single_err = 1'b0;
        double_err = 1'b0;

        if (syn == 6'd0 && overall_p == 1'b0) begin
            // No error
        end else if (syn != 6'd0 && overall_p == 1'b1) begin
            if (syn <= 6'd38) begin
                single_err = 1'b1;
                fixed[syn - 6'd1] = ~cw_in[syn - 6'd1];
            end else begin
                double_err = 1'b1; // Impossible single-bit syndrome
            end
        end else if (syn == 6'd0 && overall_p == 1'b1) begin
            single_err = 1'b1;
            fixed[38]  = ~cw_in[38]; // Error in overall parity bit
        end else begin
            double_err = 1'b1; // Uncorrectable 2-bit error
        end

        data_out[ 0] = fixed[ 2];
        data_out[ 1] = fixed[ 4];
        data_out[ 2] = fixed[ 5];
        data_out[ 3] = fixed[ 6];
        data_out[ 4] = fixed[ 8];
        data_out[ 5] = fixed[ 9];
        data_out[ 6] = fixed[10];
        data_out[ 7] = fixed[11];
        data_out[ 8] = fixed[12];
        data_out[ 9] = fixed[13];
        data_out[10] = fixed[14];
        data_out[11] = fixed[16];
        data_out[12] = fixed[17];
        data_out[13] = fixed[18];
        data_out[14] = fixed[19];
        data_out[15] = fixed[20];
        data_out[16] = fixed[21];
        data_out[17] = fixed[22];
        data_out[18] = fixed[23];
        data_out[19] = fixed[24];
        data_out[20] = fixed[25];
        data_out[21] = fixed[26];
        data_out[22] = fixed[27];
        data_out[23] = fixed[28];
        data_out[24] = fixed[29];
        data_out[25] = fixed[30];
        data_out[26] = fixed[32];
        data_out[27] = fixed[33];
        data_out[28] = fixed[34];
        data_out[29] = fixed[35];
        data_out[30] = fixed[36];
        data_out[31] = fixed[37];
    end
endmodule
