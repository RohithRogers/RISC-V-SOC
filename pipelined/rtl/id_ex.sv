// ID/EX pipeline register.  Decode supplies one complete instruction bundle;
// EX receives a stable bundle for the following cycle.
module id_ex(
    input  logic        clk,
    input  logic        rst_n,
    input  logic        enable,
    input  logic        flush,

    input  logic        valid_in,
    input  logic [31:0] pc_in,
    input  logic [31:0] pc_plus_4_in,
    input  logic [31:0] rs1_value_in,
    input  logic [31:0] rs2_value_in,
    input  logic [31:0] immediate_in,
    input  logic [4:0]  rs1_in,
    input  logic [4:0]  rs2_in,
    input  logic [4:0]  rd_in,
    input  logic [3:0]  alu_op_in,
    input  logic [2:0]  funct3_in,
    input  logic [11:0] csr_addr_in,
    input  logic        reg_write_in,
    input  logic        mem_read_in,
    input  logic        mem_write_in,
    input  logic        alu_src_in,
    input  logic        branch_in,
    input  logic        jump_in,
    input  logic        jalr_in,
    input  logic [2:0]  wb_sel_in,
    input  logic        csr_access_in,
    input  logic        csr_write_in,
    input  logic        mret_in,
    input  logic        is_m_ext_in,

    output logic        valid_out,
    output logic [31:0] pc_out,
    output logic [31:0] pc_plus_4_out,
    output logic [31:0] rs1_value_out,
    output logic [31:0] rs2_value_out,
    output logic [31:0] immediate_out,
    output logic [4:0]  rs1_out,
    output logic [4:0]  rs2_out,
    output logic [4:0]  rd_out,
    output logic [3:0]  alu_op_out,
    output logic [2:0]  funct3_out,
    output logic [11:0] csr_addr_out,
    output logic        reg_write_out,
    output logic        mem_read_out,
    output logic        mem_write_out,
    output logic        alu_src_out,
    output logic        branch_out,
    output logic        jump_out,
    output logic        jalr_out,
    output logic [2:0]  wb_sel_out,
    output logic        csr_access_out,
    output logic        csr_write_out,
    output logic        mret_out,
    output logic        is_m_ext_out
);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n || flush) begin
            valid_out      <= 1'b0;
            reg_write_out  <= 1'b0;
            mem_read_out   <= 1'b0;
            mem_write_out  <= 1'b0;
            branch_out     <= 1'b0;
            jump_out       <= 1'b0;
            csr_access_out <= 1'b0;
            csr_write_out  <= 1'b0;
            mret_out       <= 1'b0;
            is_m_ext_out   <= 1'b0;
        end else if (enable) begin
            valid_out      <= valid_in;
            pc_out         <= pc_in;
            pc_plus_4_out  <= pc_plus_4_in;
            rs1_value_out  <= rs1_value_in;
            rs2_value_out  <= rs2_value_in;
            immediate_out  <= immediate_in;
            rs1_out        <= rs1_in;
            rs2_out        <= rs2_in;
            rd_out         <= rd_in;
            alu_op_out     <= alu_op_in;
            funct3_out     <= funct3_in;
            csr_addr_out   <= csr_addr_in;
            reg_write_out  <= reg_write_in;
            mem_read_out   <= mem_read_in;
            mem_write_out  <= mem_write_in;
            alu_src_out    <= alu_src_in;
            branch_out     <= branch_in;
            jump_out       <= jump_in;
            jalr_out       <= jalr_in;
            wb_sel_out     <= wb_sel_in;
            csr_access_out <= csr_access_in;
            csr_write_out  <= csr_write_in;
            mret_out       <= mret_in;
            is_m_ext_out   <= is_m_ext_in;
        end
    end
endmodule
