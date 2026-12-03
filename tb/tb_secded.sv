module tb_secded;

    logic [31:0] data_in, data_out;
    logic [38:0] cw_clean, cw_err;
    logic        single_err, double_err;

    int errors = 0;
    int single_tests = 0;
    int double_tests = 0;

    secded_encoder enc (
        .data_in(data_in),
        .cw_out(cw_clean)
    );

    secded_decoder dec (
        .cw_in(cw_err),
        .data_out(data_out),
        .single_err(single_err),
        .double_err(double_err)
    );

    initial begin
        $dumpfile("secded.vcd");
        $dumpvars(0, tb_secded);

        data_in = 32'hA5A5_5A3C;
        #1;

        // 1. No-error test
        cw_err = cw_clean;
        #1;

        if (data_out !== data_in || single_err || double_err) begin
            $display("FAIL: no-error test");
            errors++;
        end

        // 2. Exhaustive single-bit errors: all 39 positions
        for (int b = 0; b < 39; b++) begin
            cw_err = cw_clean ^ (39'd1 << b);
            #1;

            single_tests++;

            if (data_out !== data_in || !single_err || double_err) begin
                $display("FAIL: 1-bit error at bit %0d", b);
                errors++;
            end
        end

        // 3. Exhaustive two-bit errors: all 741 pairs
        for (int a = 0; a < 38; a++) begin
            for (int b = a + 1; b < 39; b++) begin
                cw_err = cw_clean ^ (39'd1 << a) ^ (39'd1 << b);
                #1;

                double_tests++;

                if (single_err || !double_err) begin
                    $display("FAIL: 2-bit error at bits (%0d, %0d)", a, b);
                    errors++;
                end
            end
        end

        $display("SECDED (39,32) self-check complete");
        $display("Single-bit tests: %0d", single_tests);
        $display("Double-bit tests: %0d", double_tests);
        $display("Total failures: %0d", errors);

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TESTS FAILED");

        $finish;
    end

endmodule
