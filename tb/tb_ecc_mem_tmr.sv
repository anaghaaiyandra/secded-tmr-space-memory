`timescale 1ns/1ps

module tb_ecc_mem_tmr;

    localparam ADDR_W = 4;

    logic              clk;
    logic              rst_n;
    logic              req;
    logic              we;
    logic [ADDR_W-1:0] addr;
    logic [31:0]       wdata;
    logic              scrub_en;

    logic [31:0]       rdata;
    logic              rvalid;
    logic              single_err;
    logic              double_err;
    logic              scrub_fix;
    logic              tmr_err;

    int failures = 0;
    int fix_seen = 0;

    logic [31:0] rd_val;
    logic        se_val, de_val;

    ecc_mem_tmr #(.ADDR_W(ADDR_W)) dut (
        .clk        (clk),
        .rst_n      (rst_n),
        .req        (req),
        .we         (we),
        .addr       (addr),
        .wdata      (wdata),
        .scrub_en   (scrub_en),
        .rdata      (rdata),
        .rvalid     (rvalid),
        .single_err (single_err),
        .double_err (double_err),
        .scrub_fix  (scrub_fix),
        .tmr_err    (tmr_err)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task automatic host_write(
        input logic [ADDR_W-1:0] a,
        input logic [31:0]       d
    );
        begin
            @(negedge clk);
            req   = 1'b1;
            we    = 1'b1;
            addr  = a;
            wdata = d;

            @(posedge clk);
            @(negedge clk);

            req  = 1'b0;
            we   = 1'b0;
        end
    endtask

    task automatic host_read(
        input  logic [ADDR_W-1:0] a,
        output logic [31:0]       d_out,
        output logic              se_out,
        output logic              de_out
    );
        int timeout;

        begin
            @(negedge clk);
            req  = 1'b1;
            we   = 1'b0;
            addr = a;

            @(posedge clk);
            @(negedge clk);
            req = 1'b0;

            timeout = 0;

            while (rvalid !== 1'b1 && timeout < 100) begin
                @(posedge clk);
                timeout++;
            end

            if (rvalid !== 1'b1) begin
                $display("FAIL: host_read timeout at address %0d", a);
                failures++;
                d_out  = 32'hXXXX_XXXX;
                se_out = 1'bx;
                de_out = 1'bx;
            end
            else begin
                @(negedge clk);

                d_out  = rdata;
                se_out = single_err;
                de_out = double_err;
            end
        end
    endtask

    initial begin
        $dumpfile("ecc_mem_tmr.vcd");
        $dumpvars(0, tb_ecc_mem_tmr);

        rst_n    = 1'b0;
        req      = 1'b0;
        we       = 1'b0;
        addr     = '0;
        wdata    = 32'd0;
        scrub_en = 1'b0;

        repeat (3) @(posedge clk);
        rst_n = 1'b1;
        @(posedge clk);

        // ------------------------------------------------------------
        // Test 1: Normal write and read
        // ------------------------------------------------------------
        host_write(4'd2, 32'hDEAD_BEEF);
        host_write(4'd4, 32'hCAFE_1234);
        host_write(4'd9, 32'hA5A5_5A3C);

        host_read(4'd2, rd_val, se_val, de_val);

        if (rd_val !== 32'hDEAD_BEEF || se_val || de_val) begin
            $display("FAIL Test 1: addr 2 got %h se=%b de=%b",
                     rd_val, se_val, de_val);
            failures++;
        end

        // ------------------------------------------------------------
        // Test 2: Inject one-bit error at address 4 and scrub it
        // ------------------------------------------------------------
        dut.mem[4] = dut.mem[4] ^ (39'd1 << 17);

        scrub_en = 1'b1;
        fix_seen = 0;

        for (int cyc = 0; cyc < 50; cyc++) begin
            @(posedge clk);

            if (scrub_fix)
                fix_seen = 1;
        end

        scrub_en = 1'b0;
        repeat (3) @(posedge clk);

        if (!fix_seen) begin
            $display("FAIL Test 2a: scrubber did not pulse scrub_fix");
            failures++;
        end

        host_read(4'd4, rd_val, se_val, de_val);

        if (rd_val !== 32'hCAFE_1234 || se_val || de_val) begin
            $display("FAIL Test 2b: addr 4 after scrub got %h se=%b de=%b",
                     rd_val, se_val, de_val);
            failures++;
        end

        // ------------------------------------------------------------
        // Test 3: Inject two-bit error at address 9
        // ------------------------------------------------------------
        dut.mem[9] = dut.mem[9]
                   ^ (39'd1 << 3)
                   ^ (39'd1 << 22);

        host_read(4'd9, rd_val, se_val, de_val);

        if (se_val || !de_val) begin
            $display("FAIL Test 3: addr 9 2-bit error se=%b de=%b",
                     se_val, de_val);
            failures++;
        end

        // ------------------------------------------------------------
        // Test 4: Inject a fault into one TMR FSM copy
        // ------------------------------------------------------------
        @(negedge clk);

        // Force copy A into S_HOST_RD.
        // This state does not write memory.
        force dut.u_fsm_a.state = 2'd1;

        #1;

        if (!tmr_err) begin
            $display("FAIL Test 4a: tmr_err did not assert when u_fsm_a was forced");
            failures++;
        end

        @(posedge clk);
        @(negedge clk);

        release dut.u_fsm_a.state;

        // Allow the three FSM copies to resynchronise
        repeat (2) @(posedge clk);

        if (tmr_err) begin
            $display("FAIL Test 4c: tmr_err did not clear after fault release");
            failures++;
        end

        host_write(4'd7, 32'h1357_2468);
        host_read(4'd7, rd_val, se_val, de_val);

        if (rd_val !== 32'h1357_2468 || se_val || de_val) begin
            $display("FAIL Test 4b: TMR write/read failed, got %h se=%b de=%b",
                     rd_val, se_val, de_val);
            failures++;
        end

        // ------------------------------------------------------------
        // Final result
        // ------------------------------------------------------------
        $display("ECC_MEM_TMR Self-Check Complete | Total failures: %0d",
                 failures);

        if (failures == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TESTS FAILED");

        $finish;
    end

endmodule
