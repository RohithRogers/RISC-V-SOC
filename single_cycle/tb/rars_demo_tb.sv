module rars_demo_tb;
    logic clk = 1'b0;
    logic rst_n = 1'b0;
    logic [31:0] instruction;

    rv32i_top dut (
        .clk(clk),
        .rst_n(rst_n),
        .instruction(instruction)
    );

    always #5 clk = ~clk;

    initial begin
        #1;
        $readmemh("../examples/rars_demo.hex", dut.instr_mem_inst.mem);
        #5 rst_n = 1'b1;
        #200;

        if (dut.reg_file_inst.registers[5] !== 32'd7 ||
            dut.reg_file_inst.registers[6] !== 32'd5 ||
            dut.reg_file_inst.registers[7] !== 32'd12 ||
            dut.reg_file_inst.registers[8] !== 32'd12 ||
            dut.data_mem_inst.mem[0] !== 32'd12)
            $fatal(1, "RARS demo result check failed");
        
        assert(dut.reg_file_inst.registers[9] == 32'd8) else $fatal(1, "RARS demo result check failed: x8 is not 8");

        $display("RARS demo passed: x7 and x8 are 12; data memory[0] is 12.");
        $finish;
    end
endmodule
