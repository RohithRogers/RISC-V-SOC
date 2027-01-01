module machine_csrs(
    input  logic        clk,
    input  logic        rst_n,
    input  logic [11:0] csr_read_addr,
    input  logic [11:0] csr_write_addr,
    input  logic        csr_write_enable,
    input  logic [31:0] csr_write_data,
    output logic [31:0] csr_read_data,
    output logic        csr_supported,
    input  logic        trap_valid,
    input  logic [31:0] trap_pc,
    input  logic [31:0] trap_cause,
    input  logic [31:0] trap_value,
    input  logic        mret,
    output logic [31:0] trap_vector,
    output logic [31:0] mepc
);

    logic mstatus_mie;
    logic mstatus_mpie;
    logic [31:0] mtvec;
    logic [31:0] mscratch;
    logic [31:0] mcause;
    logic [31:0] mtval;

    always_comb begin
        csr_supported = 1'b1;
        csr_read_data = 32'd0;
        case (csr_read_addr)
            12'h300: csr_read_data = {19'd0, 2'b11, 3'd0, mstatus_mpie, 3'd0, mstatus_mie, 3'd0};
            12'h305: csr_read_data = mtvec;
            12'h340: csr_read_data = mscratch;
            12'h341: csr_read_data = mepc;
            12'h342: csr_read_data = mcause;
            12'h343: csr_read_data = mtval;
            default: begin
                csr_supported = 1'b0;
                csr_read_data = 32'd0;
            end
        endcase
    end

    assign trap_vector = {mtvec[31:2], 2'b00};

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            mstatus_mie <= 1'b0;
            mstatus_mpie <= 1'b0;
            mtvec <= 32'd0;
            mscratch <= 32'd0;
            mepc <= 32'd0;
            mcause <= 32'd0;
            mtval <= 32'd0;
        end else if (trap_valid) begin
            mepc <= {trap_pc[31:2], 2'b00};
            mcause <= trap_cause;
            mtval <= trap_value;
            mstatus_mpie <= mstatus_mie;
            mstatus_mie <= 1'b0;
        end else if (mret) begin
            mstatus_mie <= mstatus_mpie;
            mstatus_mpie <= 1'b1;
        end else if (csr_write_enable && csr_supported) begin
            case (csr_write_addr)
                12'h300: begin
                    mstatus_mie <= csr_write_data[3];
                    mstatus_mpie <= csr_write_data[7];
                end
                12'h305: mtvec <= {csr_write_data[31:2], 2'b00};
                12'h340: mscratch <= csr_write_data;
                12'h341: mepc <= {csr_write_data[31:2], 2'b00};
                12'h342: mcause <= csr_write_data;
                12'h343: mtval <= csr_write_data;
                default: begin
                end
            endcase
        end
    end

endmodule
