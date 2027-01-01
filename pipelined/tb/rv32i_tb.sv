module testbench;

    // Clock and reset signals
    logic clk;
    logic rst_n;

    // Instantiate the program counter
    logic [31:0] current_pc;
    logic [31:0] instruction;

    rv32i_top rv32i_top_inst (
        .clk(clk),
        .rst_n(rst_n),
        .instruction(instruction)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Test sequence
    initial begin
        $dumpfile("build/dump.vcd");
        $dumpvars(0, testbench);
        rst_n = 0;

        #10;
        // Release reset
        rst_n = 1;
        #1;
        rv32i_top_inst.reg_file_inst.registers[1] = 32'd10;
        rv32i_top_inst.reg_file_inst.registers[2] = 32'd3;
        #200;
        if (rv32i_top_inst.reg_file_inst.registers[3] !== 32'd13 ||
            rv32i_top_inst.reg_file_inst.registers[4] !== 32'd7 ||
            rv32i_top_inst.reg_file_inst.registers[5] !== 32'd2 ||
            rv32i_top_inst.reg_file_inst.registers[6] !== 32'd11 ||
            rv32i_top_inst.reg_file_inst.registers[7] !== 32'd9 ||
            rv32i_top_inst.reg_file_inst.registers[8] !== 32'd80 ||
            rv32i_top_inst.reg_file_inst.registers[9] !== 32'd1 ||
            rv32i_top_inst.reg_file_inst.registers[10] !== 32'd1 ||
            rv32i_top_inst.reg_file_inst.registers[11] !== 32'd0 ||
            rv32i_top_inst.reg_file_inst.registers[12] !== 32'd0 ||
            rv32i_top_inst.reg_file_inst.registers[0] !== 32'd0)
            $fatal(1, "RV32I register-result check failed");

        $finish;
    end
endmodule