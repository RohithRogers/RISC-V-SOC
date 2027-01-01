module machine_trap_tb;
    logic clk = 1'b0;
    logic rst_n = 1'b0;
    logic [31:0] instruction;
    integer i;

    rv32i_top dut (
        .clk(clk),
        .rst_n(rst_n),
        .instruction(instruction)
    );

    always #5 clk = ~clk;

    function automatic [31:0] encode_i(
        input logic [11:0] immediate,
        input logic [4:0] source,
        input logic [2:0] funct3,
        input logic [4:0] destination,
        input logic [6:0] opcode
    );
        encode_i = {immediate, source, funct3, destination, opcode};
    endfunction

    function automatic [31:0] encode_s(
        input logic [11:0] immediate,
        input logic [4:0] source2,
        input logic [4:0] source1,
        input logic [2:0] funct3
    );
        encode_s = {immediate[11:5], source2, source1, funct3,
                    immediate[4:0], 7'b0100011};
    endfunction

    function automatic [31:0] encode_b(
        input logic [12:0] immediate,
        input logic [4:0] source2,
        input logic [4:0] source1,
        input logic [2:0] funct3
    );
        encode_b = {immediate[12], immediate[10:5], source2, source1,
                    funct3, immediate[4:1], immediate[11], 7'b1100011};
    endfunction

    function automatic [31:0] encode_j(
        input logic [20:0] immediate,
        input logic [4:0] destination
    );
        encode_j = {immediate[20], immediate[10:1], immediate[11],
                    immediate[19:12], destination, 7'b1101111};
    endfunction

    function automatic [31:0] encode_csr(
        input logic [11:0] address,
        input logic [4:0] source,
        input logic [2:0] funct3,
        input logic [4:0] destination
    );
        encode_csr = {address, source, funct3, destination, 7'b1110011};
    endfunction

    initial begin
        $dumpfile("build/machine_trap.vcd");
        $dumpvars(0, machine_trap_tb);

        #1;
        for (i = 0; i < 256; i = i + 1)
            dut.instr_mem_inst.mem[i] = 32'h0000_0013;

        dut.instr_mem_inst.mem[0] = encode_csr(12'h305, 5'd4, 3'b001, 5'd0);
        dut.instr_mem_inst.mem[1] = encode_csr(12'h305, 5'd0, 3'b010, 5'd21);
        dut.instr_mem_inst.mem[2] = encode_csr(12'h300, 5'd3, 3'b001, 5'd0);
        dut.instr_mem_inst.mem[3] = 32'h0000_0073;
        dut.instr_mem_inst.mem[4] = 32'h0010_0073;
        dut.instr_mem_inst.mem[5] = 32'hffff_ffff;
        dut.instr_mem_inst.mem[6] = encode_csr(12'hfff, 5'd1, 3'b001, 5'd5);
        dut.instr_mem_inst.mem[7] = encode_i(12'd2, 5'd0, 3'b010, 5'd5, 7'b0000011);
        dut.instr_mem_inst.mem[8] = encode_s(12'd1, 5'd2, 5'd0, 3'b010);
        dut.instr_mem_inst.mem[9] = encode_i(12'h400, 5'd0, 3'b010, 5'd6, 7'b0000011);
        dut.instr_mem_inst.mem[10] = encode_s(12'h400, 5'd2, 5'd0, 3'b010);
        dut.instr_mem_inst.mem[11] = encode_j(21'd2, 5'd0);
        dut.instr_mem_inst.mem[12] = encode_j(21'h00400, 5'd0);
        dut.instr_mem_inst.mem[13] = encode_i(12'd42, 5'd0, 3'b000, 5'd30, 7'b0010011);
        dut.instr_mem_inst.mem[14] = encode_csr(12'h300, 5'd0, 3'b010, 5'd14);
        dut.instr_mem_inst.mem[15] = encode_j(21'd0, 5'd0);

        dut.instr_mem_inst.mem[16] = encode_csr(12'h342, 5'd0, 3'b010, 5'd11);
        dut.instr_mem_inst.mem[17] = encode_s(12'd0, 5'd11, 5'd20, 3'b010);
        dut.instr_mem_inst.mem[18] = encode_csr(12'h343, 5'd0, 3'b010, 5'd12);
        dut.instr_mem_inst.mem[19] = encode_s(12'd4, 5'd12, 5'd20, 3'b010);
        dut.instr_mem_inst.mem[20] = encode_i(12'd8, 5'd20, 3'b000, 5'd20, 7'b0010011);
        dut.instr_mem_inst.mem[21] = encode_csr(12'h341, 5'd0, 3'b010, 5'd10);
        dut.instr_mem_inst.mem[22] = encode_b(13'd16, 5'd1, 5'd11, 3'b000);
        dut.instr_mem_inst.mem[23] = encode_i(12'd4, 5'd10, 3'b000, 5'd10, 7'b0010011);
        dut.instr_mem_inst.mem[24] = encode_csr(12'h341, 5'd10, 3'b001, 5'd0);
        dut.instr_mem_inst.mem[25] = 32'h3020_0073;
        dut.instr_mem_inst.mem[26] = encode_i(12'd52, 5'd0, 3'b000, 5'd10, 7'b0010011);
        dut.instr_mem_inst.mem[27] = encode_csr(12'h341, 5'd10, 3'b001, 5'd0);
        dut.instr_mem_inst.mem[28] = 32'h3020_0073;

        #9;
        rst_n = 1'b1;
        #1;
        dut.reg_file_inst.registers[1] = 32'd1;
        dut.reg_file_inst.registers[2] = 32'haabb_ccdd;
        dut.reg_file_inst.registers[3] = 32'd8;
        dut.reg_file_inst.registers[4] = 32'h0000_0040;
        dut.reg_file_inst.registers[20] = 32'h0000_0100;

        #2000;
        if (dut.reg_file_inst.registers[21] !== 32'h0000_0040)
            $fatal(1, "mtvec CSR read/write failed");
        if (dut.reg_file_inst.registers[30] !== 32'd42)
            $fatal(1, "trap return did not resume at the recovery instruction");
        if (dut.reg_file_inst.registers[5] !== 32'd0 ||
            dut.reg_file_inst.registers[6] !== 32'd0)
            $fatal(1, "faulting load or illegal CSR instruction wrote a destination");
        if (dut.reg_file_inst.registers[20] !== 32'h0000_0150)
            $fatal(1, "expected ten synchronous traps");
        if ((dut.reg_file_inst.registers[14] & 32'h0000_1888) !== 32'h0000_1888)
            $fatal(1, "mstatus MPP/MPIE state after MRET is incorrect");

        if (dut.data_mem_inst.mem[64] !== 32'd11 || dut.data_mem_inst.mem[65] !== 32'd0 ||
            dut.data_mem_inst.mem[66] !== 32'd3 || dut.data_mem_inst.mem[67] !== 32'd0 ||
            dut.data_mem_inst.mem[68] !== 32'd2 || dut.data_mem_inst.mem[69] !== 32'hffff_ffff ||
            dut.data_mem_inst.mem[70] !== 32'd2 ||
            dut.data_mem_inst.mem[71] !== encode_csr(12'hfff, 5'd1, 3'b001, 5'd5) ||
            dut.data_mem_inst.mem[72] !== 32'd4 || dut.data_mem_inst.mem[73] !== 32'd2 ||
            dut.data_mem_inst.mem[74] !== 32'd6 || dut.data_mem_inst.mem[75] !== 32'd1 ||
            dut.data_mem_inst.mem[76] !== 32'd5 || dut.data_mem_inst.mem[77] !== 32'h0000_0400 ||
            dut.data_mem_inst.mem[78] !== 32'd7 || dut.data_mem_inst.mem[79] !== 32'h0000_0400 ||
            dut.data_mem_inst.mem[80] !== 32'd0 || dut.data_mem_inst.mem[81] !== 32'd46 ||
            dut.data_mem_inst.mem[82] !== 32'd1 || dut.data_mem_inst.mem[83] !== 32'h0000_0430)
            $fatal(1, "trap cause or mtval did not match the faulting operation");
        if (dut.data_mem_inst.mem[0] !== 32'd0)
            $fatal(1, "faulting store changed memory");

        $display("Machine trap tests passed.");
        $finish;
    end
endmodule
