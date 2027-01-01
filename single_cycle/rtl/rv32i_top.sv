module rv32i_top(
    input logic clk,
    input logic rst_n,
    output logic [31:0] instruction
);

    logic [31:0] current_pc;
    logic [31:0] next_pc;
    logic [31:0] control_next_pc;
    logic [31:0] trap_vector;
    logic [31:0] mepc;
    logic [31:0] trap_cause;
    logic [31:0] trap_value;
    logic trap_valid;
    logic instruction_access_fault;

    program_counter pc_inst (
        .clk(clk),
        .rst_n(rst_n),
        .next_pc(next_pc),
        .current_pc(current_pc)
    );

    instr_mem instr_mem_inst (
        .clk(clk),
        .rst_n(rst_n),
        .addr(current_pc),
        .instruction(instruction),
        .access_fault(instruction_access_fault)
    );

    logic [3:0] alu_op;
    logic [4:0] rs1, rs2, rd;
    logic [31:0] read_data1, read_data2;
    logic regwrite, decoder_regwrite;
    logic [31:0] memory_data, writeback_data, core_writeback_data;
    logic data_access_fault;
    logic [6:0] opcode;
    logic mem_write, mem_read, branch, jump, mem_to_reg, alu_src, jalr;
    logic instruction_valid, ecall, ebreak, mret, csr_access;
    logic csr_supported, csr_write_enable, csr_write_requested;
    logic [31:0] csr_read_data, csr_write_data, csr_source;
    logic [31:0] imm;
    logic [31:0] alu_operand_b;
    logic [31:0] result;
    logic branch_taken;
    logic data_misaligned;

    decoder decoder_inst (
        .instruction(instruction),
        .opcode(opcode),
        .alu_op(alu_op),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .reg_write(decoder_regwrite),
        .mem_write(mem_write),
        .mem_read(mem_read),
        .branch(branch),
        .jump(jump),
        .jalr(jalr),
        .mem_to_reg(mem_to_reg),
        .alu_src(alu_src),
        .instruction_valid(instruction_valid),
        .ecall(ecall),
        .ebreak(ebreak),
        .mret(mret),
        .csr_access(csr_access)
    );

    imm_gen imm_gen_inst (
        .instruction(instruction),
        .imm(imm)
    );

    register_file reg_file_inst (
        .clk(clk),
        .rst_n(rst_n),
        .reg_write(regwrite),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .write_data(writeback_data),
        .read_data1(read_data1),
        .read_data2(read_data2)
    );

    multiplexer_2_to_1 mux_inst (
        .a(read_data2),
        .b(imm),
        .sel(alu_src),
        .y(alu_operand_b)
    );

    alu alu_inst (
        .alu_op(alu_op),
        .operand_a(read_data1),
        .operand_b(alu_operand_b),
        .result(result)
    );

    data_memory data_mem_inst (
        .clk(clk),
        .rst_n(rst_n),
        .mem_write(mem_write),
        .mem_read(mem_read),
        .funct3(instruction[14:12]),
        .addr(result),
        .write_data(read_data2),
        .read_data(memory_data),
        .access_fault(data_access_fault)
    );

    branch_decoder branch_decoder_inst (
        .branch(branch),
        .jump(jump),
        .jalr(jalr),
        .current_pc(current_pc),
        .immediate(imm),
        .rs1_value(read_data1),
        .rs2_value(read_data2),
        .funct3(instruction[14:12]),
        .next_pc(control_next_pc),
        .branch_taken(branch_taken)
    );

    machine_csrs csr_file_inst (
        .clk(clk),
        .rst_n(rst_n),
        .csr_addr(instruction[31:20]),
        .csr_write_enable(csr_write_enable),
        .csr_write_data(csr_write_data),
        .csr_read_data(csr_read_data),
        .csr_supported(csr_supported),
        .trap_valid(trap_valid),
        .trap_pc(current_pc),
        .trap_cause(trap_cause),
        .trap_value(trap_value),
        .mret(mret && !trap_valid),
        .trap_vector(trap_vector),
        .mepc(mepc)
    );

    write_back write_back_inst (
        .instruction(instruction),
        .alu_result(result),
        .memory_data(memory_data),
        .immediate(imm),
        .current_pc(current_pc),
        .write_data(core_writeback_data)
    );

    always_comb begin
        csr_source = instruction[14] ? {27'd0, instruction[19:15]} : read_data1;
        csr_write_requested = 1'b0;
        csr_write_data = csr_read_data;
        case (instruction[14:12])
            3'b001, 3'b101: begin
                csr_write_requested = 1'b1;
                csr_write_data = csr_source;
            end
            3'b010, 3'b110: begin
                csr_write_requested = (csr_source != 32'd0);
                csr_write_data = csr_read_data | csr_source;
            end
            3'b011, 3'b111: begin
                csr_write_requested = (csr_source != 32'd0);
                csr_write_data = csr_read_data & ~csr_source;
            end
            default: begin
            end
        endcase
    end

    assign csr_write_enable = csr_access && csr_supported &&
                              csr_write_requested && !trap_valid;

    always_comb begin
        data_misaligned = 1'b0;
        if (mem_read || mem_write) begin
            case (instruction[14:12])
                3'b001, 3'b101: data_misaligned = result[0];
                3'b010: data_misaligned = (result[1:0] != 2'b00);
                default: data_misaligned = 1'b0;
            endcase
        end

        trap_valid = 1'b0;
        trap_cause = 32'd0;
        trap_value = 32'd0;
        if (instruction_access_fault) begin
            trap_valid = 1'b1;
            trap_cause = 32'd1;
            trap_value = current_pc;
        end else if (!instruction_valid) begin
            trap_valid = 1'b1;
            trap_cause = 32'd2;
            trap_value = instruction;
        end else if (ecall) begin
            trap_valid = 1'b1;
            trap_cause = 32'd11;
        end else if (ebreak) begin
            trap_valid = 1'b1;
            trap_cause = 32'd3;
        end else if (csr_access && !csr_supported) begin
            trap_valid = 1'b1;
            trap_cause = 32'd2;
            trap_value = instruction;
        end else if (data_access_fault) begin
            trap_valid = 1'b1;
            trap_cause = data_misaligned ?
                (mem_read ? 32'd4 : 32'd6) :
                (mem_read ? 32'd5 : 32'd7);
            trap_value = result;
        end else if ((jump || (branch && branch_taken)) &&
                     (control_next_pc[1:0] != 2'b00)) begin
            trap_valid = 1'b1;
            trap_cause = 32'd0;
            trap_value = control_next_pc;
        end
    end

    always_comb begin
        next_pc = control_next_pc;
        if (mret)
            next_pc = mepc;
        if (trap_valid)
            next_pc = trap_vector;

        regwrite = decoder_regwrite && !trap_valid;
    end

    assign writeback_data = csr_access ? csr_read_data : core_writeback_data;

endmodule
