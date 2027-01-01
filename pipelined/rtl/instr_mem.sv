module instr_mem (
    input  logic        clk,
    input  logic        rst_n,
    input  logic        enable,
    input  logic [31:0] addr,
    output logic [31:0] instruction,
    output logic        access_fault
);

    // Simple instruction memory with 256 words (1KB)
    logic [31:0] mem [0:255];

    // Read from hex file
    initial begin
        $readmemh("mem/instr_mem.hex", mem);
    end

    // Synchronous read
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            instruction  <= 32'h0000_0013; // NOP (addi x0, x0, 0) on reset
            access_fault <= 1'b0;
        end else if (enable) begin
            access_fault <= (addr[31:10] != 22'd0);
            instruction  <= (addr[31:10] != 22'd0) ? 32'd0 : mem[addr[9:2]];
        end
    end

endmodule