// Combinational SYSTEM/CSR operation and synchronous-exception selection.
// machine_csrs owns the architectural CSR state; this block only decides
// whether to write it and describes a trap to be committed.
module csr_trap_control(
    input  logic [31:0] instruction,
    input  logic [31:0] instruction_pc,
    input  logic        stage_valid,
    input  logic        instruction_access_fault,
    input  logic        instruction_valid,
    input  logic        ecall,
    input  logic        ebreak,
    input  logic        csr_access,
    input  logic        csr_supported,
    input  logic [31:0] csr_read_data,
    input  logic [31:0] rs1_value,
    input  logic        mem_read,
    input  logic        mem_write,
    input  logic        data_access_fault,
    input  logic [31:0] effective_address,
    input  logic        branch,
    input  logic        jump,
    input  logic        branch_taken,
    input  logic [31:0] control_target,
    output logic [31:0] csr_write_data,
    output logic        csr_write_enable,
    output logic        trap_valid,
    output logic [31:0] trap_cause,
    output logic [31:0] trap_value
);

    logic [31:0] csr_source;
    logic csr_write_requested;
    logic data_misaligned;

    always_comb begin
        csr_source = instruction[14] ? {27'd0, instruction[19:15]} : rs1_value;
        csr_write_requested = 1'b0;
        csr_write_data = csr_read_data;
        case (instruction[14:12])
            3'b001, 3'b101: begin
                csr_write_requested = 1'b1;                 // CSRRW[I]
                csr_write_data = csr_source;
            end
            3'b010, 3'b110: begin
                csr_write_requested = (csr_source != 32'd0); // CSRRS[I]
                csr_write_data = csr_read_data | csr_source;
            end
            3'b011, 3'b111: begin
                csr_write_requested = (csr_source != 32'd0); // CSRRC[I]
                csr_write_data = csr_read_data & ~csr_source;
            end
            default: begin
            end
        endcase

        data_misaligned = 1'b0;
        if (mem_read || mem_write) begin
            case (instruction[14:12])
                3'b001, 3'b101: data_misaligned = effective_address[0];
                3'b010: data_misaligned = (effective_address[1:0] != 2'b00);
                default: data_misaligned = 1'b0;
            endcase
        end

        trap_valid = 1'b0;
        trap_cause = 32'd0;
        trap_value = 32'd0;
        if (!stage_valid) begin
        end else if (instruction_access_fault) begin
            trap_valid = 1'b1;
            trap_cause = 32'd1;
            trap_value = instruction_pc;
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
            trap_value = effective_address;
        end else if ((jump || (branch && branch_taken)) &&
                     (control_target[1:0] != 2'b00)) begin
            trap_valid = 1'b1;
            trap_cause = 32'd0;
            trap_value = control_target;
        end

        csr_write_enable = stage_valid && csr_access && csr_supported &&
                           csr_write_requested && !trap_valid;
    end

endmodule
