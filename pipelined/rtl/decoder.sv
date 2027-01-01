/*
case (instr[6:0])

        7'b0110011: instr_type = TYPE_R;
        7'b0010011: instr_type = TYPE_I;
        7'b0000011: instr_type = TYPE_LOAD;
        7'b1100111: instr_type = TYPE_JALR;
        7'b0100011: instr_type = TYPE_S;
        7'b1100011: instr_type = TYPE_B;
        7'b0110111: instr_type = TYPE_U;
        7'b0010111: instr_type = TYPE_AUIPC;
        7'b1101111: instr_type = TYPE_JAL;
        7'b0001111: instr_type = TYPE_MISC_MEM;
        7'b1110011: instr_type = TYPE_SYSTEM;

        default: instr_type = TYPE_ILLEGAL;

    endcase
*/


module decoder(
    input logic [31:0] instruction,
    output logic [3:0] alu_op,
    output logic [4:0] rs1,
    output logic [4:0] rs2,
    output logic [4:0] rd,
    output logic [6:0] opcode,
    output logic reg_write,
    output logic mem_write,
    output logic mem_read,
    output logic branch,
    output logic jump,
    output logic mem_to_reg,
    output logic alu_src,
    output logic jalr,
    output logic instruction_valid,
    output logic ecall,
    output logic ebreak,
    output logic mret,
    output logic csr_access,
    output logic is_m_ext
);

    logic [2:0] funct3;
    logic [6:0] funct7;

    always_comb begin
        alu_op = 4'b1111;
        funct3 = 3'b000;
        funct7 = 7'b0000000;
        rs1 = 5'b00000;
        rs2 = 5'b00000;
        rd = 5'b00000;
        reg_write = 1'b0;
        mem_write = 1'b0;
        mem_read = 1'b0;
        branch = 1'b0;
        jump = 1'b0;
        jalr = 1'b0;
        mem_to_reg = 1'b0;
        alu_src = 1'b0;
        opcode = instruction[6:0];
        instruction_valid = 1'b0;
        ecall = 1'b0;
        ebreak = 1'b0;
        mret = 1'b0;
        csr_access = 1'b0;
        is_m_ext = 1'b0;

        case (opcode)
            7'b0110011: begin // R-type
                funct3 = instruction[14:12];
                funct7 = instruction[31:25];
                rs1 = instruction[19:15];
                rs2 = instruction[24:20];
                rd = instruction[11:7];

                if (funct7 == 7'b0000001) begin
                    // RV32M Extension: MUL, MULH, MULHSU, MULHU, DIV, DIVU, REM, REMU
                    is_m_ext = 1'b1;
                    reg_write = 1'b1;
                    instruction_valid = 1'b1;
                    alu_op = 4'b0000;
                end else begin
                    case (funct3)
                        3'b000: begin
                            if (funct7 == 7'b0000000) alu_op = 4'b0000;
                            else if (funct7 == 7'b0100000) alu_op = 4'b0001;
                        end
                        3'b001: if (funct7 == 7'b0000000) alu_op = 4'b0101;
                        3'b010: if (funct7 == 7'b0000000) alu_op = 4'b1000;
                        3'b011: if (funct7 == 7'b0000000) alu_op = 4'b1001;
                        3'b100: if (funct7 == 7'b0000000) alu_op = 4'b0100;
                        3'b101: begin
                            if (funct7 == 7'b0000000) alu_op = 4'b0110;
                            else if (funct7 == 7'b0100000) alu_op = 4'b0111;
                        end
                        3'b110: if (funct7 == 7'b0000000) alu_op = 4'b0011;
                        3'b111: if (funct7 == 7'b0000000) alu_op = 4'b0010;
                        default: alu_op = 4'b1111;
                    endcase
                    reg_write = (alu_op != 4'b1111);
                    instruction_valid = reg_write;
                end
            end

            7'b0010011: begin // I-type ALU
                funct3 = instruction[14:12];
                funct7 = instruction[31:25];
                rs1 = instruction[19:15];
                rd = instruction[11:7];
                reg_write = 1'b1;
                alu_src = 1'b1;

                case (funct3)
                    3'b000: alu_op = 4'b0000;
                    3'b001: alu_op = (funct7 == 7'b0000000) ? 4'b0101 : 4'b1111;
                    3'b010: alu_op = 4'b1000;
                    3'b011: alu_op = 4'b1001;
                    3'b100: alu_op = 4'b0100;
                    3'b101: begin
                        if (funct7 == 7'b0000000) alu_op = 4'b0110;
                        else if (funct7 == 7'b0100000) alu_op = 4'b0111;
                        else alu_op = 4'b1111;
                    end
                    3'b110: alu_op = 4'b0011;
                    3'b111: alu_op = 4'b0010;
                    default: alu_op = 4'b1111;
                endcase
                reg_write = (alu_op != 4'b1111);
                instruction_valid = reg_write;
            end

            7'b0000011: begin // Load
                funct3 = instruction[14:12];
                if (funct3 == 3'b000 || funct3 == 3'b001 || funct3 == 3'b010 ||
                    funct3 == 3'b100 || funct3 == 3'b101) begin
                    rs1 = instruction[19:15];
                    rd = instruction[11:7];
                    reg_write = 1'b1;
                    mem_read = 1'b1;
                    mem_to_reg = 1'b1;
                    alu_src = 1'b1;
                    alu_op = 4'b0000;
                    instruction_valid = 1'b1;
                end
            end

            7'b1100111: begin // JALR
                funct3 = instruction[14:12];
                if (funct3 == 3'b000) begin
                    rs1 = instruction[19:15];
                    rd = instruction[11:7];
                    reg_write = 1'b1;
                    jump = 1'b1;
                    jalr = 1'b1;
                    alu_src = 1'b1;
                    alu_op = 4'b0000;
                    instruction_valid = 1'b1;
                end
            end

            7'b0100011: begin // Store
                funct3 = instruction[14:12];
                if (funct3 == 3'b000 || funct3 == 3'b001 || funct3 == 3'b010) begin
                    rs1 = instruction[19:15];
                    rs2 = instruction[24:20];
                    mem_write = 1'b1;
                    alu_src = 1'b1;
                    alu_op = 4'b0000;
                    instruction_valid = 1'b1;
                end
            end

            7'b1100011: begin // Branch
                funct3 = instruction[14:12];
                rs1 = instruction[19:15];
                rs2 = instruction[24:20];
                case (funct3)
                    3'b000, 3'b001, 3'b100, 3'b101, 3'b110, 3'b111: begin
                        rs1 = instruction[19:15];
                        rs2 = instruction[24:20];
                        branch = 1'b1;
                        instruction_valid = 1'b1;
                    end
                    default: begin
                    end
                endcase
            end

            7'b0110111: begin // LUI
                rd = instruction[11:7];
                reg_write = 1'b1;
                alu_op = 4'b0000;
                instruction_valid = 1'b1;
            end

            7'b0010111: begin // AUIPC
                rd = instruction[11:7];
                reg_write = 1'b1;
                alu_op = 4'b0000;
                instruction_valid = 1'b1;
            end

            7'b1101111: begin // JAL
                rd = instruction[11:7];
                reg_write = 1'b1;
                jump = 1'b1;
                alu_op = 4'b0000;
                instruction_valid = 1'b1;
            end

            7'b0001111: begin // FENCE
                instruction_valid = (instruction[14:12] == 3'b000);
            end

            7'b1110011: begin // SYSTEM
                if (instruction[14:12] == 3'b000) begin
                    case (instruction)
                        32'h0000_0073: begin
                            ecall = 1'b1;
                            instruction_valid = 1'b1;
                        end
                        32'h0010_0073: begin
                            ebreak = 1'b1;
                            instruction_valid = 1'b1;
                        end
                        32'h3020_0073: begin
                            mret = 1'b1;
                            instruction_valid = 1'b1;
                        end
                        default: begin
                        end
                    endcase
                end else begin
                    case (instruction[14:12])
                        3'b001, 3'b010, 3'b011,
                        3'b101, 3'b110, 3'b111: begin
                            rs1 = instruction[19:15];
                            rd = instruction[11:7];
                            reg_write = 1'b1;
                            csr_access = 1'b1;
                            instruction_valid = 1'b1;
                        end
                        default: begin
                        end
                    endcase
                end
            end

            default: begin
                alu_op = 4'b1111;
            end
        endcase
    end

endmodule
