`timescale 1ns/1ps

module ctrl_fsm (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       req,
    input  logic       we,
    input  logic       scrub_en,
    input  logic       dec_single_err,
    output logic [1:0] state,
    output logic       mem_we,
    output logic       use_scrub_addr,
    output logic       wb_sel,
    output logic       scrub_inc,
    output logic       rd_cap,
    output logic       rvalid_pulse,
    output logic       scrub_fix_pulse
);

    localparam [1:0] S_IDLE     = 2'd0;
    localparam [1:0] S_HOST_RD  = 2'd1;
    localparam [1:0] S_SCRUB_RD = 2'd2;
    localparam [1:0] S_SCRUB_WB = 2'd3;

    logic [1:0] next_state;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= S_IDLE;
        else
            state <= next_state;
    end

    always @(*) begin
        next_state      = state;
        mem_we          = 1'b0;
        use_scrub_addr  = 1'b0;
        wb_sel          = 1'b0;
        scrub_inc       = 1'b0;
        rd_cap          = 1'b0;
        rvalid_pulse    = 1'b0;
        scrub_fix_pulse = 1'b0;

        case (state)
            S_IDLE: begin
                if (req && we) begin
                    mem_we = 1'b1;
                end
                else if (req && !we) begin
                    rd_cap     = 1'b1;
                    next_state = S_HOST_RD;
                end
                else if (scrub_en) begin
                    use_scrub_addr = 1'b1;
                    rd_cap         = 1'b1;
                    next_state     = S_SCRUB_RD;
                end
            end

            S_HOST_RD: begin
                rvalid_pulse = 1'b1;
                next_state   = S_IDLE;
            end

            S_SCRUB_RD: begin
                use_scrub_addr = 1'b1;

                if (dec_single_err) begin
                    next_state = S_SCRUB_WB;
                end
                else begin
                    scrub_inc  = 1'b1;
                    next_state = S_IDLE;
                end
            end

            S_SCRUB_WB: begin
                mem_we          = 1'b1;
                use_scrub_addr  = 1'b1;
                wb_sel          = 1'b1;
                scrub_inc       = 1'b1;
                scrub_fix_pulse = 1'b1;
                next_state      = S_IDLE;
            end

            default: begin
                next_state = S_IDLE;
            end
        endcase
    end

endmodule


module tmr_voter #(
    parameter WIDTH = 9
) (
    input  logic [WIDTH-1:0] a,
    input  logic [WIDTH-1:0] b,
    input  logic [WIDTH-1:0] c,
    output logic [WIDTH-1:0] voted,
    output logic             disagree
);

    assign voted    = (a & b) | (b & c) | (a & c);
    assign disagree = (a != b) | (b != c) | (a != c);

endmodule


module ecc_mem_tmr #(
    parameter ADDR_W = 4
) (
    input  logic              clk,
    input  logic              rst_n,
    input  logic              req,
    input  logic              we,
    input  logic [ADDR_W-1:0] addr,
    input  logic [31:0]       wdata,
    input  logic              scrub_en,
    output logic [31:0]       rdata,
    output logic              rvalid,
    output logic              single_err,
    output logic              double_err,
    output logic              scrub_fix,
    output logic              tmr_err
);

    localparam DEPTH = (1 << ADDR_W);

    logic [38:0] mem [0:DEPTH-1];
    logic [38:0] rd_cw_reg;
    logic [ADDR_W-1:0] scrub_addr;
    logic [ADDR_W-1:0] mux_addr;

    logic [38:0] host_enc_cw;
    logic [38:0] scrub_enc_cw;
    logic [38:0] wr_cw;
    logic [31:0] dec_data;
    logic        dec_single_err;
    logic        dec_double_err;

    logic [1:0] state_a, state_b, state_c;
    logic       mem_we_a, mem_we_b, mem_we_c;
    logic       use_scrub_a, use_scrub_b, use_scrub_c;
    logic       wb_sel_a, wb_sel_b, wb_sel_c;
    logic       scrub_inc_a, scrub_inc_b, scrub_inc_c;
    logic       rd_cap_a, rd_cap_b, rd_cap_c;
    logic       rvalid_p_a, rvalid_p_b, rvalid_p_c;
    logic       sfix_p_a, sfix_p_b, sfix_p_c;

    logic [8:0] bus_a, bus_b, bus_c, bus_voted;
    logic       v_mem_we, v_use_scrub, v_wb_sel;
    logic       v_scrub_inc, v_rd_cap, v_rvalid_p, v_sfix_p;

    secded_encoder u_enc_host (
        .data_in (wdata),
        .cw_out  (host_enc_cw)
    );

    secded_decoder u_dec (
        .cw_in      (rd_cw_reg),
        .data_out   (dec_data),
        .single_err (dec_single_err),
        .double_err (dec_double_err)
    );

    secded_encoder u_enc_scrub (
        .data_in (dec_data),
        .cw_out  (scrub_enc_cw)
    );

    ctrl_fsm u_fsm_a (
        .clk             (clk),
        .rst_n           (rst_n),
        .req             (req),
        .we              (we),
        .scrub_en        (scrub_en),
        .dec_single_err  (dec_single_err),
        .state           (state_a),
        .mem_we          (mem_we_a),
        .use_scrub_addr  (use_scrub_a),
        .wb_sel          (wb_sel_a),
        .scrub_inc       (scrub_inc_a),
        .rd_cap          (rd_cap_a),
        .rvalid_pulse    (rvalid_p_a),
        .scrub_fix_pulse (sfix_p_a)
    );

    ctrl_fsm u_fsm_b (
        .clk             (clk),
        .rst_n           (rst_n),
        .req             (req),
        .we              (we),
        .scrub_en        (scrub_en),
        .dec_single_err  (dec_single_err),
        .state           (state_b),
        .mem_we          (mem_we_b),
        .use_scrub_addr  (use_scrub_b),
        .wb_sel          (wb_sel_b),
        .scrub_inc       (scrub_inc_b),
        .rd_cap          (rd_cap_b),
        .rvalid_pulse    (rvalid_p_b),
        .scrub_fix_pulse (sfix_p_b)
    );

    ctrl_fsm u_fsm_c (
        .clk             (clk),
        .rst_n           (rst_n),
        .req             (req),
        .we              (we),
        .scrub_en        (scrub_en),
        .dec_single_err  (dec_single_err),
        .state           (state_c),
        .mem_we          (mem_we_c),
        .use_scrub_addr  (use_scrub_c),
        .wb_sel          (wb_sel_c),
        .scrub_inc       (scrub_inc_c),
        .rd_cap          (rd_cap_c),
        .rvalid_pulse    (rvalid_p_c),
        .scrub_fix_pulse (sfix_p_c)
    );

    assign bus_a = {
        state_a,
        mem_we_a,
        use_scrub_a,
        wb_sel_a,
        scrub_inc_a,
        rd_cap_a,
        rvalid_p_a,
        sfix_p_a
    };

    assign bus_b = {
        state_b,
        mem_we_b,
        use_scrub_b,
        wb_sel_b,
        scrub_inc_b,
        rd_cap_b,
        rvalid_p_b,
        sfix_p_b
    };

    assign bus_c = {
        state_c,
        mem_we_c,
        use_scrub_c,
        wb_sel_c,
        scrub_inc_c,
        rd_cap_c,
        rvalid_p_c,
        sfix_p_c
    };

    tmr_voter #(.WIDTH(9)) u_voter (
        .a        (bus_a),
        .b        (bus_b),
        .c        (bus_c),
        .voted    (bus_voted),
        .disagree (tmr_err)
    );

    assign {
        v_mem_we,
        v_use_scrub,
        v_wb_sel,
        v_scrub_inc,
        v_rd_cap,
        v_rvalid_p,
        v_sfix_p
    } = bus_voted[6:0];

    assign mux_addr = v_use_scrub ? scrub_addr : addr;
    assign wr_cw    = v_wb_sel    ? scrub_enc_cw : host_enc_cw;

    integer idx;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (idx = 0; idx < DEPTH; idx = idx + 1) begin
                mem[idx] <= 39'd0;
            end

            rd_cw_reg  <= 39'd0;
            scrub_addr <= {ADDR_W{1'b0}};
            rdata      <= 32'd0;
            rvalid     <= 1'b0;
            single_err <= 1'b0;
            double_err <= 1'b0;
            scrub_fix  <= 1'b0;
        end
        else begin
            rvalid    <= v_rvalid_p;
            scrub_fix <= v_sfix_p;

            if (v_mem_we)
                mem[mux_addr] <= wr_cw;

            if (v_rd_cap)
                rd_cw_reg <= mem[mux_addr];

            if (v_rvalid_p) begin
                rdata      <= dec_data;
                single_err <= dec_single_err;
                double_err <= dec_double_err;
            end
            else if (v_sfix_p) begin
                single_err <= 1'b1;
                double_err <= 1'b0;
            end

            // Do not clear single_err and double_err here.
            // They remain stable until the next host read or scrub repair.

            if (v_scrub_inc)
                scrub_addr <= scrub_addr + 1'b1;
        end
    end

endmodule


module secded_encoder (
    input  logic [31:0] data_in,
    output logic [38:0] cw_out
);

    logic [37:0] h;

    always_comb begin
        h = 38'b0;

        h[ 2] = data_in[ 0]; // position 3
        h[ 4] = data_in[ 1]; // position 5
        h[ 5] = data_in[ 2]; // position 6
        h[ 6] = data_in[ 3]; // position 7
        h[ 8] = data_in[ 4]; // position 9
        h[ 9] = data_in[ 5]; // position 10
        h[10] = data_in[ 6]; // position 11
        h[11] = data_in[ 7]; // position 12
        h[12] = data_in[ 8]; // position 13
        h[13] = data_in[ 9]; // position 14
        h[14] = data_in[10]; // position 15
        h[16] = data_in[11]; // position 17
        h[17] = data_in[12]; // position 18
        h[18] = data_in[13]; // position 19
        h[19] = data_in[14]; // position 20
        h[20] = data_in[15]; // position 21
        h[21] = data_in[16]; // position 22
        h[22] = data_in[17]; // position 23
        h[23] = data_in[18]; // position 24
        h[24] = data_in[19]; // position 25
        h[25] = data_in[20]; // position 26
        h[26] = data_in[21]; // position 27
        h[27] = data_in[22]; // position 28
        h[28] = data_in[23]; // position 29
        h[29] = data_in[24]; // position 30
        h[30] = data_in[25]; // position 31
        h[32] = data_in[26]; // position 33
        h[33] = data_in[27]; // position 34
        h[34] = data_in[28]; // position 35
        h[35] = data_in[29]; // position 36
        h[36] = data_in[30]; // position 37
        h[37] = data_in[31]; // position 38

        h[ 0] = h[ 2] ^ h[ 4] ^ h[ 6] ^ h[ 8] ^ h[10] ^ h[12] ^ h[14] ^
                h[16] ^ h[18] ^ h[20] ^ h[22] ^ h[24] ^ h[26] ^ h[28] ^
                h[30] ^ h[32] ^ h[34] ^ h[36];

        h[ 1] = h[ 2] ^ h[ 5] ^ h[ 6] ^ h[ 9] ^ h[10] ^ h[13] ^ h[14] ^
                h[17] ^ h[18] ^ h[21] ^ h[22] ^ h[25] ^ h[26] ^ h[29] ^
                h[30] ^ h[33] ^ h[34] ^ h[37];

        h[ 3] = h[ 4] ^ h[ 5] ^ h[ 6] ^ h[11] ^ h[12] ^ h[13] ^ h[14] ^
                h[19] ^ h[20] ^ h[21] ^ h[22] ^ h[27] ^ h[28] ^ h[29] ^
                h[30] ^ h[35] ^ h[36] ^ h[37];

        h[ 7] = h[ 8] ^ h[ 9] ^ h[10] ^ h[11] ^ h[12] ^ h[13] ^ h[14] ^
                h[23] ^ h[24] ^ h[25] ^ h[26] ^ h[27] ^ h[28] ^ h[29] ^
                h[30];

        h[15] = h[16] ^ h[17] ^ h[18] ^ h[19] ^ h[20] ^ h[21] ^ h[22] ^
                h[23] ^ h[24] ^ h[25] ^ h[26] ^ h[27] ^ h[28] ^ h[29] ^
                h[30];

        h[31] = h[32] ^ h[33] ^ h[34] ^ h[35] ^ h[36] ^ h[37];

        cw_out[37:0] = h;
        cw_out[38]   = ^h;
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
        syn[0] = cw_in[ 0] ^ cw_in[ 2] ^ cw_in[ 4] ^ cw_in[ 6] ^
                 cw_in[ 8] ^ cw_in[10] ^ cw_in[12] ^ cw_in[14] ^
                 cw_in[16] ^ cw_in[18] ^ cw_in[20] ^ cw_in[22] ^
                 cw_in[24] ^ cw_in[26] ^ cw_in[28] ^ cw_in[30] ^
                 cw_in[32] ^ cw_in[34] ^ cw_in[36];

        syn[1] = cw_in[ 1] ^ cw_in[ 2] ^ cw_in[ 5] ^ cw_in[ 6] ^
                 cw_in[ 9] ^ cw_in[10] ^ cw_in[13] ^ cw_in[14] ^
                 cw_in[17] ^ cw_in[18] ^ cw_in[21] ^ cw_in[22] ^
                 cw_in[25] ^ cw_in[26] ^ cw_in[29] ^ cw_in[30] ^
                 cw_in[33] ^ cw_in[34] ^ cw_in[37];

        syn[2] = cw_in[ 3] ^ cw_in[ 4] ^ cw_in[ 5] ^ cw_in[ 6] ^
                 cw_in[11] ^ cw_in[12] ^ cw_in[13] ^ cw_in[14] ^
                 cw_in[19] ^ cw_in[20] ^ cw_in[21] ^ cw_in[22] ^
                 cw_in[27] ^ cw_in[28] ^ cw_in[29] ^ cw_in[30] ^
                 cw_in[35] ^ cw_in[36] ^ cw_in[37];

        syn[3] = cw_in[ 7] ^ cw_in[ 8] ^ cw_in[ 9] ^ cw_in[10] ^
                 cw_in[11] ^ cw_in[12] ^ cw_in[13] ^ cw_in[14] ^
                 cw_in[23] ^ cw_in[24] ^ cw_in[25] ^ cw_in[26] ^
                 cw_in[27] ^ cw_in[28] ^ cw_in[29] ^ cw_in[30];

        syn[4] = cw_in[15] ^ cw_in[16] ^ cw_in[17] ^ cw_in[18] ^
                 cw_in[19] ^ cw_in[20] ^ cw_in[21] ^ cw_in[22] ^
                 cw_in[23] ^ cw_in[24] ^ cw_in[25] ^ cw_in[26] ^
                 cw_in[27] ^ cw_in[28] ^ cw_in[29] ^ cw_in[30];

        syn[5] = cw_in[31] ^ cw_in[32] ^ cw_in[33] ^ cw_in[34] ^
                 cw_in[35] ^ cw_in[36] ^ cw_in[37];

        overall_p = ^cw_in;

        fixed = cw_in;
        single_err = 1'b0;
        double_err = 1'b0;

        if (syn == 6'd0 && overall_p == 1'b0) begin
            // No error
        end
        else if (syn != 6'd0 && overall_p == 1'b1) begin
            if (syn <= 6'd38) begin
                single_err = 1'b1;
                fixed[syn - 6'd1] = ~cw_in[syn - 6'd1];
            end
            else begin
                double_err = 1'b1;
            end
        end
        else if (syn == 6'd0 && overall_p == 1'b1) begin
            single_err = 1'b1;
            fixed[38]  = ~cw_in[38];
        end
        else begin
            double_err = 1'b1;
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
