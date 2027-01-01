// MEM/WB pipeline register.  WB selects one of the carried values and writes
// it to rd when valid_out and reg_write_out are asserted.
module mem_wb(
    input  logic        clk,
    input  logic        rst_n,
    input  logic        flush,

    input  logic        valid_in,
    input  logic [31:0] pc_plus_4_in,
    input  logic [31:0] alu_result_in,
    input  logic [31:0] load_data_in,
    input  logic [31:0] immediate_in,
    input  logic [31:0] csr_read_data_in,
    input  logic [4:0]  rd_in,
    input  logic [2:0]  wb_sel_in,
    input  logic        reg_write_in,

    output logic        valid_out,
    output logic [31:0] pc_plus_4_out,
    output logic [31:0] alu_result_out,
    output logic [31:0] load_data_out,
    output logic [31:0] immediate_out,
    output logic [31:0] csr_read_data_out,
    output logic [4:0]  rd_out,
    output logic [2:0]  wb_sel_out,
    output logic        reg_write_out
);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n || flush) begin
            valid_out     <= 1'b0;
            reg_write_out <= 1'b0;
        end else begin
            valid_out         <= valid_in;
            pc_plus_4_out     <= pc_plus_4_in;
            alu_result_out    <= alu_result_in;
            load_data_out     <= load_data_in;
            immediate_out     <= immediate_in;
            csr_read_data_out <= csr_read_data_in;
            rd_out            <= rd_in;
            wb_sel_out        <= wb_sel_in;
            reg_write_out     <= reg_write_in;
        end
    end
endmodule
