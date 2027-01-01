// EX/MEM pipeline register.  Results and side-effect controls are held until
// the memory stage can consume them.
module ex_mem(
    input  logic        clk,
    input  logic        rst_n,
    input  logic        flush,

    input  logic        valid_in,
    input  logic [31:0] pc_in,
    input  logic [31:0] pc_plus_4_in,
    input  logic [31:0] alu_result_in,
    input  logic [31:0] store_data_in,
    input  logic [31:0] immediate_in,
    input  logic [4:0]  rd_in,
    input  logic [2:0]  funct3_in,
    input  logic [11:0] csr_addr_in,
    input  logic [31:0] csr_write_data_in,
    input  logic [31:0] csr_read_data_in,
    input  logic        reg_write_in,
    input  logic        mem_read_in,
    input  logic        mem_write_in,
    input  logic [2:0]  wb_sel_in,
    input  logic        csr_access_in,
    input  logic        csr_write_in,
    input  logic        mret_in,

    output logic        valid_out,
    output logic [31:0] pc_out,
    output logic [31:0] pc_plus_4_out,
    output logic [31:0] alu_result_out,
    output logic [31:0] store_data_out,
    output logic [31:0] immediate_out,
    output logic [4:0]  rd_out,
    output logic [2:0]  funct3_out,
    output logic [11:0] csr_addr_out,
    output logic [31:0] csr_write_data_out,
    output logic [31:0] csr_read_data_out,
    output logic        reg_write_out,
    output logic        mem_read_out,
    output logic        mem_write_out,
    output logic [2:0]  wb_sel_out,
    output logic        csr_access_out,
    output logic        csr_write_out,
    output logic        mret_out
);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n || flush) begin
            valid_out      <= 1'b0;
            reg_write_out  <= 1'b0;
            mem_read_out   <= 1'b0;
            mem_write_out  <= 1'b0;
            csr_access_out <= 1'b0;
            csr_write_out  <= 1'b0;
            mret_out       <= 1'b0;
        end else begin
            valid_out          <= valid_in;
            pc_out             <= pc_in;
            pc_plus_4_out      <= pc_plus_4_in;
            alu_result_out     <= alu_result_in;
            store_data_out     <= store_data_in;
            immediate_out      <= immediate_in;
            rd_out             <= rd_in;
            funct3_out         <= funct3_in;
            csr_addr_out       <= csr_addr_in;
            csr_write_data_out <= csr_write_data_in;
            csr_read_data_out  <= csr_read_data_in;
            reg_write_out      <= reg_write_in;
            mem_read_out       <= mem_read_in;
            mem_write_out      <= mem_write_in;
            wb_sel_out         <= wb_sel_in;
            csr_access_out     <= csr_access_in;
            csr_write_out      <= csr_write_in;
            mret_out           <= mret_in;
        end
    end
endmodule
