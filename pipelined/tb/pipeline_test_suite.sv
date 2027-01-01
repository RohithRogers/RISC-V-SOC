// ============================================================================
// Pipelined RV32I — Comprehensive Test Suite
// Runs 7 tests sequentially, each loading its own hex program, resetting the
// core, running for sufficient cycles, then checking register & memory state.
// ============================================================================
`timescale 1ns/1ps

module pipeline_test_suite;

    logic clk = 1'b0;
    logic rst_n = 1'b0;
    logic [31:0] instruction;

    rv32i_top dut (
        .clk         (clk),
        .rst_n       (rst_n),
        .instruction (instruction)
    );

    always #5 clk = ~clk;   // 100 MHz

    // Helpers
    integer pass_count = 0;
    integer fail_count = 0;
    integer test_num   = 0;
    string  test_name;

    task automatic reset_core;
        integer i;
        rst_n = 1'b0;
        @(posedge clk);
        @(posedge clk);
        rst_n = 1'b1;
        // Clear data memory
        for (i = 0; i < 256; i++)
            dut.data_mem_inst.mem[i] = 32'd0;
    endtask

    task automatic load_program(string hex_path);
        $readmemh(hex_path, dut.instr_mem_inst.mem);
    endtask

    task automatic run_cycles(int n);
        repeat (n) @(posedge clk);
    endtask

    function automatic logic [31:0] reg_val(int idx);
        return dut.reg_file_inst.registers[idx];
    endfunction

    function automatic logic [31:0] dmem_val(int word_addr);
        return dut.data_mem_inst.mem[word_addr];
    endfunction

    task automatic check_reg(int idx, logic [31:0] expected, string label);
        if (reg_val(idx) !== expected) begin
            $display("    FAIL: %s — x%0d = 0x%08h, expected 0x%08h", label, idx, reg_val(idx), expected);
            fail_count++;
        end else begin
            pass_count++;
        end
    endtask

    task automatic check_mem(int word_addr, logic [31:0] expected, string label);
        if (dmem_val(word_addr) !== expected) begin
            $display("    FAIL: %s — mem[%0d] = 0x%08h, expected 0x%08h", label, word_addr, dmem_val(word_addr), expected);
            fail_count++;
        end else begin
            pass_count++;
        end
    endtask

    // ========================================================================
    //  MAIN TEST SEQUENCE
    // ========================================================================
    initial begin
        $display("");
        $display("================================================================");
        $display("  RV32I PIPELINED CORE — TEST SUITE");
        $display("================================================================");

        // ====================================================================
        //  TEST 1: Arithmetic & Logic
        // ====================================================================
        test_num = 1;
        test_name = "Arithmetic & Logic (R/I-type, LUI, AUIPC)";
        $display("");
        $display("--- Test %0d: %s ---", test_num, test_name);
        load_program("tests/test_arithmetic.hex");
        reset_core();
        run_cycles(60);

        check_reg( 1, 32'd10,         "addi x1,x0,10");
        check_reg( 2, 32'd3,          "addi x2,x0,3");
        check_reg( 3, -32'd5,         "addi x3,x0,-5");
        check_reg( 4, 32'd7,          "addi x4,x1,-3");
        check_reg( 5, 32'd13,         "add  x5,x1,x2");
        check_reg( 6, 32'd7,          "sub  x6,x1,x2");
        check_reg( 7, 32'd2,          "and  x7,x1,x2");
        check_reg( 8, 32'd11,         "or   x8,x1,x2");
        check_reg( 9, 32'd9,          "xor  x9,x1,x2");
        check_reg(10, 32'd80,         "sll  x10,x1,x2");
        check_reg(11, 32'd1,          "srl  x11,x1,x2");
        check_reg(12, 32'hFFFFFFFF,   "sra  x12,x3,x2");
        check_reg(13, 32'd1,          "slt  x13,x3,x1");
        check_reg(14, 32'd1,          "sltu x14,x1,x3");
        check_reg(15, 32'd160,        "slli x15,x1,4");
        check_reg(16, 32'd5,          "srli x16,x1,1");
        check_reg(17, 32'hFFFFFFFE,   "srai x17,x3,2");
        check_reg(18, 32'd1,          "slti x18,x3,0");
        check_reg(19, 32'd1,          "sltiu x19,x0,1");
        check_reg(20, 32'd2,          "andi x20,x1,6");
        check_reg(21, 32'd15,         "ori  x21,x1,5");
        check_reg(22, 32'd5,          "xori x22,x1,15");
        check_reg(23, 32'hDEADB000,   "lui  x23,0xDEADB");
        check_reg(24, 32'h0000005C,   "auipc x24,0");

        $display("  Test %0d complete.", test_num);

        // ====================================================================
        //  TEST 2: Branches
        // ====================================================================
        test_num = 2;
        test_name = "Branches (BEQ/BNE/BLT/BGE/BLTU/BGEU)";
        $display("");
        $display("--- Test %0d: %s ---", test_num, test_name);
        load_program("tests/test_branch.hex");
        reset_core();
        run_cycles(80);

        check_reg(31, 32'd6,          "all 6 branches passed");
        check_reg( 5, 32'd1,          "BEQ not-taken fall-through");

        $display("  Test %0d complete.", test_num);

        // ====================================================================
        //  TEST 3: Store & Load
        // ====================================================================
        test_num = 3;
        test_name = "Store & Load (SW/LW, SH/LH/LHU, SB/LB/LBU)";
        $display("");
        $display("--- Test %0d: %s ---", test_num, test_name);
        load_program("tests/test_store_load.hex");
        reset_core();
        run_cycles(80);

        check_reg( 2, 32'd42,         "LW after SW (word)");
        check_reg( 4, 32'hFFFFFFFF,   "LW after SW (0xFFFFFFFF)");
        check_reg( 6, 32'h00000123,   "LH positive");
        check_reg( 7, 32'h00000123,   "LHU positive");
        check_reg( 9, 32'hFFFFFFFE,   "LH negative (sign-ext)");
        check_reg(10, 32'h0000FFFE,   "LHU negative (zero-ext)");
        check_reg(12, 32'h00000055,   "LB positive");
        check_reg(13, 32'h00000055,   "LBU positive");
        check_reg(15, 32'hFFFFFF80,   "LB negative (sign-ext)");
        check_reg(16, 32'h00000080,   "LBU negative (zero-ext)");
        check_reg(19, 32'd2047,       "LW via base+offset");

        $display("  Test %0d complete.", test_num);

        // ====================================================================
        //  TEST 4: Jump (JAL & JALR)
        // ====================================================================
        test_num = 4;
        test_name = "Jump (JAL & JALR, subroutine call/return)";
        $display("");
        $display("--- Test %0d: %s ---", test_num, test_name);
        load_program("tests/test_jump.hex");
        reset_core();
        run_cycles(60);

        check_reg( 1, 32'd77,         "subroutine1 set x1=77");
        check_reg( 2, 32'd1,          "returned from JAL+JALR sub1");
        check_reg( 3, 32'd1,          "returned from JAL+JALR sub2");
        check_reg( 4, 32'd42,         "forward JAL skip");
        check_reg(10, 32'd8,          "JAL return addr (sub1)");
        check_reg(20, 32'd55,         "subroutine2 set x20=55");

        $display("  Test %0d complete.", test_num);

        // ====================================================================
        //  TEST 5: Data Forwarding
        // ====================================================================
        test_num = 5;
        test_name = "Data Forwarding (EX→EX, MEM→EX, both operands)";
        $display("");
        $display("--- Test %0d: %s ---", test_num, test_name);
        load_program("tests/test_forwarding.hex");
        reset_core();
        run_cycles(60);

        check_reg( 1, 32'd10,         "addi x1");
        check_reg( 2, 32'd15,         "fwd chain x2=x1+5");
        check_reg( 3, 32'd18,         "fwd chain x3=x2+3");
        check_reg( 4, 32'd25,         "fwd x4=x1+x2");
        check_reg( 5, 32'd16,         "long fwd chain 1→2→4→8→16");
        check_reg( 6, 32'd20,         "x6=20");
        check_reg( 7, 32'd27,         "WB fwd x7=x6+7");
        check_reg( 8, 32'd100,        "x8=100");
        check_reg( 9, 32'd200,        "x9=200");
        check_reg(10, 32'd300,        "cross-stage fwd x10=x8+x9");
        check_reg(11, 32'd42,         "store forwarded x11");
        check_reg(12, 32'd42,         "load back x12");
        check_reg(15, 32'd1,          "branch with forwarded ops");

        $display("  Test %0d complete.", test_num);

        // ====================================================================
        //  TEST 6: Load-Use Hazard (Stall)
        // ====================================================================
        test_num = 6;
        test_name = "Load-Use Hazard (pipeline stall)";
        $display("");
        $display("--- Test %0d: %s ---", test_num, test_name);
        load_program("tests/test_hazard_stall.hex");
        reset_core();
        run_cycles(80);

        check_reg( 2, 32'd99,         "load x2=99");
        check_reg( 3, 32'd100,        "load-use x3=x2+1");
        check_reg( 5, 32'd50,         "load x5=50");
        check_reg( 6, 32'd100,        "load-use x6=x5+x4");
        check_reg( 8, 32'd30,         "load x8=30");
        check_reg( 9, 32'd60,         "load-use rs2 x9=x7+x8");
        check_reg(11, 32'd77,         "load x11=77");
        check_reg(12, 32'd77,         "load-use store+load x12=77");
        check_reg(14, 32'd5,          "load x14=5");
        check_reg(15, 32'd1,          "load-use branch passed");
        check_reg(17, 32'd10,         "load x17=10");
        check_reg(18, 32'd15,         "chained load-use x18=x17+5");
        check_reg(19, 32'd20,         "fwd after stall x19=x18+5");

        $display("  Test %0d complete.", test_num);

        // ====================================================================
        //  TEST 7: Integration (sum, factorial, memcpy)
        // ====================================================================
        test_num = 7;
        test_name = "Integration (sum 1..10, factorial 5, memcpy)";
        $display("");
        $display("--- Test %0d: %s ---", test_num, test_name);
        load_program("tests/test_integration.hex");
        reset_core();
        run_cycles(800);

        check_reg( 1, 32'd55,         "sum(1..10)=55");
        check_reg( 4, 32'd55,         "load-back sum");
        check_reg( 5, 32'd55,         "load-use sum");
        check_reg(11, 32'd120,        "factorial(5)=120");
        check_reg( 6, 32'd120,        "load-back factorial");
        check_reg(21, 32'h0000000A,   "memcpy word 0");
        check_reg(22, 32'h0000000B,   "memcpy word 1");
        check_reg(23, 32'h0000000C,   "memcpy word 2");
        check_reg(24, 32'h0000000D,   "memcpy word 3");
        check_mem( 0, 32'd55,         "mem[0]=sum");
        check_mem( 1, 32'd120,        "mem[4]=factorial");

        $display("  Test %0d complete.", test_num);

        // ====================================================================
        //  TEST 8: RV32M Extension (MUL, MULH, MULHSU, MULHU, DIV, DIVU, REM, REMU)
        // ====================================================================
        test_num = 8;
        test_name = "RV32M Extension (multiply, divide, remainder, corner cases)";
        $display("");
        $display("--- Test %0d: %s ---", test_num, test_name);
        load_program("tests/test_m_extension.hex");
        reset_core();
        run_cycles(600);

        check_reg( 3, 32'd45,         "mul 15 * 3 = 45");
        check_reg( 6, -32'd40,        "mul 10 * (-4) = -40");
        check_reg( 9, 32'd0,          "mulh (-15) * (-3) upper = 0");
        check_reg(11, 32'h40000000,   "mulh -2^31 * -2^31 upper = 0x40000000");
        check_reg(13, 32'hFFFFFFFE,   "mulhu 0xFFFFFFFF * 0xFFFFFFFF upper");
        check_reg(15, 32'hFFFFFFFF,   "mulhsu (-1) * 2 upper = 0xFFFFFFFF");
        check_reg(18, 32'd5,          "div 10 / 2 = 5");
        check_reg(20, 32'd1,          "rem 10 % 3 = 1");
        check_reg(22, -32'd3,         "div (-10) / 3 = -3");
        check_reg(23, -32'd1,         "rem (-10) % 3 = -1");
        check_reg(24, 32'd3,          "divu 10 / 3 = 3");
        check_reg(25, 32'd1,          "remu 10 % 3 = 1");
        check_reg(27, 32'hFFFFFFFF,   "div by zero 10 / 0 = 0xFFFFFFFF");
        check_reg(28, 32'd10,         "rem by zero 10 % 0 = 10");
        check_reg(30, 32'h80000000,   "div overflow -2^31 / -1 = -2^31");
        check_reg(31, 32'd0,          "rem overflow -2^31 % -1 = 0");

        $display("  Test %0d complete.", test_num);

        // ====================================================================
        //  SUMMARY
        // ====================================================================
        $display("");
        $display("================================================================");
        if (fail_count == 0)
            $display("  ALL %0d CHECKS PASSED across %0d tests!", pass_count, test_num);
        else
            $display("  %0d PASSED, %0d FAILED across %0d tests.", pass_count, fail_count, test_num);
        $display("================================================================");
        $display("");

        $finish;
    end

endmodule
