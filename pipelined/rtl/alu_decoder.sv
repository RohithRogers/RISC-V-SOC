typedef enum logic [3:0] {
    ALU_ADD  = 4'b0000,
    ALU_SUB  = 4'b0001,
    ALU_AND  = 4'b0010,
    ALU_OR   = 4'b0011,
    ALU_XOR  = 4'b0100,
    ALU_SLL  = 4'b0101,
    ALU_SRL  = 4'b0110,
    ALU_SRA  = 4'b0111,
    ALU_SLT  = 4'b1000,
    ALU_SLTU = 4'b1001,
    ALU_INVALID = 4'b1111
} alu_op_t;

module alu_decoder(
    input logic [2:0] funct3,
    input logic [6:0]  funct7,
    output alu_op_t alu_op
);

    always_comb begin
        alu_op = ALU_INVALID;
        case (funct3)
            3'b000: begin
                if (funct7 == 7'b0000000)
                    alu_op = ALU_ADD;
                else if (funct7 == 7'b0100000)
                    alu_op = ALU_SUB;
            end
            3'b001: if (funct7 == 7'b0000000) alu_op = ALU_SLL;
            3'b010: if (funct7 == 7'b0000000) alu_op = ALU_SLT;
            3'b011: if (funct7 == 7'b0000000) alu_op = ALU_SLTU;
            3'b100: if (funct7 == 7'b0000000) alu_op = ALU_XOR;
            3'b101: begin
                if (funct7 == 7'b0000000)
                    alu_op = ALU_SRL;
                else if (funct7 == 7'b0100000)
                    alu_op = ALU_SRA;
            end
            3'b110: if (funct7 == 7'b0000000) alu_op = ALU_OR;
            3'b111: if (funct7 == 7'b0000000) alu_op = ALU_AND;
            default: begin
            end
        endcase
    end
endmodule