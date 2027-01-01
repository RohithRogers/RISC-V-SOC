module if_id(
    input logic clk,
    input logic rst_n,
    input logic [31:0] pc_in,
    input logic [31:0] instruction_in,
    input logic instruction_access_fault_in,
    input logic valid_in,
    input logic enable,
    input logic flush,
    output logic [31:0] pc_out,
    output logic [31:0] instruction_out,
    output logic instruction_access_fault_out,
    output logic valid_out
);
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc_out <= 32'd0;
            instruction_out <= 32'd0;
            instruction_access_fault_out <= 1'b0;
            valid_out <= 1'b0;
        end else if (flush) begin
            pc_out <= 32'd0;
            instruction_out <= 32'd0;
            instruction_access_fault_out <= 1'b0;
            valid_out <= 1'b0;
        end else if (enable) begin
            pc_out <= pc_in;
            instruction_out <= instruction_in;
            instruction_access_fault_out <= instruction_access_fault_in;
            valid_out <= valid_in;
        end
    end
endmodule
