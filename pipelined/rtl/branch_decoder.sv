module branch_decoder(
    input  logic        branch,
    input  logic        jump,
    input  logic        jalr,
    input  logic [31:0] current_pc,
    input  logic [31:0] immediate,
    input  logic [31:0] rs1_value,
    input  logic [31:0] rs2_value,
    input  logic [2:0] funct3,
    output logic [31:0] next_pc,
    output logic branch_taken
);

    branch_check branch_check_inst (
        .funct3(funct3),
        .branch(branch),
        .rs1_value(rs1_value),
        .rs2_value(rs2_value),
        .branch_taken(branch_taken)
    );

    always_comb begin
        next_pc = current_pc + 32'd4;

        if (jump) begin
            if (jalr)
                next_pc = (rs1_value + immediate) & 32'hFFFF_FFFE;
            else
                next_pc = current_pc + immediate;
        end else if (branch && branch_taken) begin
            next_pc = current_pc + immediate;
        end
    end

endmodule


module branch_check(
    input logic [2:0] funct3,
    input logic [31:0] rs1_value,
    input logic [31:0] rs2_value,
    input logic branch,
    output logic branch_taken
);
    always_comb begin
        if (!branch) begin
            branch_taken = 1'b0;
        end else begin
            case (funct3)
                3'b000: branch_taken = (rs1_value == rs2_value); // BEQ
                3'b001: branch_taken = (rs1_value != rs2_value); // BNE
                3'b100: branch_taken = ($signed(rs1_value) < $signed(rs2_value)); // BLT
                3'b101: branch_taken = ($signed(rs1_value) >= $signed(rs2_value)); // BGE
                3'b110: branch_taken = (rs1_value < rs2_value); // BLTU
                3'b111: branch_taken = (rs1_value >= rs2_value); // BGEU
                default: branch_taken = 1'b0; // Default case, should not happen
            endcase
        end
    end
endmodule
