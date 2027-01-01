module divide_tb;

    logic clk;
    logic reset;
    logic start;
    logic is_signed;
    logic [31:0] dividend;
    logic [31:0] divisor;
    logic [31:0] quotient;
    logic [31:0] remainder;
    logic done;

    divider uut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .is_signed(is_signed),
        .dividend(dividend),
        .divisor(divisor),
        .quotient(quotient),
        .remainder(remainder),
        .done(done)
    );

    always #5 clk = ~clk;

    task automatic run_test(
        input logic [31:0] a,
        input logic [31:0] b,
        input logic signed_mode,
        input logic [31:0] expected_quotient,
        input logic [31:0] expected_remainder
    );
        integer timeout_count;
        begin
            @(negedge clk);
            dividend = a;
            divisor = b;
            is_signed = signed_mode;
            reset = 1'b1;
            start = 1'b0;

            repeat (2) @(negedge clk);
            reset = 1'b0;
            start = 1'b1;

            @(negedge clk);
            start = 1'b0;
            dividend = 32'd123;
            divisor = 32'd7;
            is_signed = ~signed_mode;

            timeout_count = 0;
            while ((done !== 1'b1) && (timeout_count < 40)) begin
                @(negedge clk);
                timeout_count = timeout_count + 1;
            end

            if (done !== 1'b1) begin
                $fatal(1, "Timeout: a=%h b=%h signed=%b", a, b, signed_mode);
            end

            if ((quotient !== expected_quotient) ||
                (remainder !== expected_remainder)) begin
                $fatal(1,
                       "Mismatch: a=%h b=%h signed=%b got q=%h r=%h expected q=%h r=%h",
                       a, b, signed_mode, quotient, remainder,
                       expected_quotient, expected_remainder);
            end

            $display("PASS: a=%h b=%h signed=%b q=%h r=%h",
                     a, b, signed_mode, quotient, remainder);
        end
    endtask

    initial begin
        $dumpfile("divide_tb.vcd");
        $dumpvars(0, divide_tb);

        clk = 1'b0;
        reset = 1'b0;
        start = 1'b0;
        is_signed = 1'b0;
        dividend = 32'd0;
        divisor = 32'd0;

        run_test(32'd10, 32'd2, 1'b0, 32'd5, 32'd0);
        run_test(32'd10, 32'd3, 1'b0, 32'd3, 32'd1);
        run_test(32'hFFFF_FFF6, 32'd2, 1'b1, 32'hFFFF_FFFB, 32'd0);
        run_test(32'hFFFF_FFF6, 32'hFFFF_FFFE, 1'b1, 32'd5, 32'd0);
        run_test(32'd10, 32'hFFFF_FFFD, 1'b1, 32'hFFFF_FFFD, 32'd1);
        run_test(32'hFFFF_FFF6, 32'd3, 1'b1, 32'hFFFF_FFFD, 32'hFFFF_FFFF);
        run_test(32'h8000_0000, 32'hFFFF_FFFF, 1'b0, 32'd0, 32'h8000_0000);
        run_test(32'hFFFF_FFFF, 32'd2, 1'b0, 32'h7FFF_FFFF, 32'd1);
        run_test(32'd10, 32'd0, 1'b0, 32'hFFFF_FFFF, 32'd10);
        run_test(32'hFFFF_FFF6, 32'd0, 1'b1, 32'hFFFF_FFFF, 32'hFFFF_FFF6);
        run_test(32'h8000_0000, 32'hFFFF_FFFF, 1'b1, 32'h8000_0000, 32'd0);

        $display("All divider tests passed.");
        $finish;
    end
endmodule
