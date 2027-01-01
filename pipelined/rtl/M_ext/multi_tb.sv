module multi_tb;

    logic clk;
    logic reset;
    logic start;
    logic is_signed_a;
    logic is_signed_b;
    logic [31:0] multiplicand;
    logic [31:0] multiplier;
    logic [31:0] product_lower;
    logic [31:0] product_upper;
    logic done;

    booth uut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .is_signed_a(is_signed_a),
        .is_signed_b(is_signed_b),
        .multiplicand(multiplicand),
        .multiplier(multiplier),
        .product_lower(product_lower),
        .product_upper(product_upper),
        .done(done)
    );

    always #5 clk = ~clk;

    task automatic run_test(
        input logic [31:0] a,
        input logic [31:0] b,
        input logic signed_a,
        input logic signed_b,
        input logic [31:0] exp_upper,
        input logic [31:0] exp_lower
        
    );
        integer timeout_count;
        begin
            multiplicand = a;
            multiplier = b;
            is_signed_a = signed_a;
            is_signed_b = signed_b;

            reset = 1;
            start = 0;
            repeat (2) @(posedge clk);
            reset = 0;

            start = 1'b1;
            @(posedge clk);
            start = 1'b0;

            timeout_count = 0;
            while (!done && timeout_count < 2000) begin
                @(posedge clk);
                timeout_count = timeout_count + 1;
            end

            if (!done) begin
                $fatal(1, "Timeout waiting for done: a=%0d b=%0d sa=%0b sb=%0b", a, b, signed_a, signed_b);
            end

            #1;
            if ((product_lower !== exp_lower) || (product_upper !== exp_upper)) begin
                $fatal(1,
                       "Mismatch: a=%0d b=%0d sa=%0b sb=%0b got_upper=%0d got_lower=%0d expected_upper=%0d expected_lower=%0d",
                       a, b, signed_a, signed_b, product_upper, product_lower, exp_upper, exp_lower);
            end

            $display("PASS: a=%0d b=%0d sa=%0b sb=%0b -> upper=%0d lower=%0d",
                     a, b, signed_a, signed_b, product_upper, product_lower);
        end
    endtask

    initial begin
        $dumpfile("multi_tb.vcd");
        $dumpvars(0, multi_tb);

        clk = 0;
        reset = 0;
        start = 0;
        is_signed_a = 0;
        is_signed_b = 0;
        multiplicand = 0;
        multiplier = 0;

        // Unsigned 15 * 3 = 45
        run_test(32'h00000000, 32'hFFFFFFFF, 1'b1, 1'b1, 32'd0, 32'd0);

        // Unsigned 15 * signed(-3) = -45
        run_test(32'h00000001, 32'hFFFF_FFFF, 1'b1, 1'b1, 32'hFFFF_FFFF, 32'hFFFF_FFFF);

        // Signed(-15) * signed(-3) = 45
        run_test(32'hFFFF_FFFF, 32'hFFFF_FFFF, 1'b1, 1'b1, 32'd0, 32'd1);
        /*
        80000000	00000001	80000000	FFFFFFFF80000000 (SS)
    	80000000	80000000	00000000	4000000000000000 (SS)
    	7FFFFFFF	7FFFFFFF	00000001	3FFFFFFF00000001 (SS)
    	7FFFFFFF	FFFFFFFF	80000001	FFFFFFFF80000001 (SS)
    	80000000	FFFFFFFF	80000000	0000000080000000 (SS)
        */

        run_test(32'h80000000, 32'h00000001, 1'b1, 1'b1, 32'hFFFFFFFF, 32'h80000000); // Signed(-2147483648) * Unsigned(1) = Signed(-2147483648)
        run_test(32'h80000000, 32'h80000000, 1'b1, 1'b1, 32'h40000000, 32'h00000000); // Signed(-2147483648) * Signed(-2147483648) = Unsigned(4611686018427387904)


        $display("All multiplier tests passed.");
        $finish;
    end
endmodule

/* Command to run the testbench:
iverilog -g2012 -o pipelined\build\multi_tb.vvp pipelined\rtl\M_ext\multiplier.sv pipelined\rtl\M_ext\multi_tb.sv; if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }; vvp pipelined\build\multi_tb.vvp
*/