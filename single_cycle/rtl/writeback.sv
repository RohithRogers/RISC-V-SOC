module write_back(
    input  logic [31:0] instruction,
    input  logic [31:0] alu_result,
    input  logic [31:0] memory_data,
    input  logic [31:0] immediate,
    input  logic [31:0] current_pc,
    output logic [31:0] write_data
);

    always_comb begin
        case (instruction[6:0])
            7'b0000011: write_data = memory_data; // Loads
            7'b1101111, 7'b1100111: write_data = current_pc + 32'd4; // JAL/JALR
            7'b0110111: write_data = immediate; // LUI
            7'b0010111: write_data = current_pc + immediate; // AUIPC
            default: write_data = alu_result;
        endcase
    end

endmodule
