module register_file (
    input  logic        clk,
    input  logic        rst_n,

    input  logic        reg_write,

    input  logic [4:0]  rs1,
    input  logic [4:0]  rs2,
    input  logic [4:0]  rd,

    input  logic [31:0] write_data,

    output logic [31:0] read_data1,
    output logic [31:0] read_data2
);

    logic [31:0] registers [0:31];
    assign read_data1 = (rs1 == 5'd0) ? 32'd0 : registers[rs1];
    assign read_data2 = (rs2 == 5'd0) ? 32'd0 : registers[rs2];

    initial begin
        for (int i = 0; i < 32; i++) begin
            if(i == 1 || i == 2) registers[i] = 32'd2;
            else registers[i] = 32'd0;
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i = 0; i < 32; i++) begin
                registers[i] <= 32'd0;
            end
        end else if (reg_write && rd != 5'd0) begin
            registers[rd] <= write_data;
        end
    end

endmodule