module instr_mem (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [31:0] addr,
    output logic [31:0] instruction,
    output logic        access_fault
);

    // Simple instruction memory with 256 words (1KB)
    logic [31:0] mem [0:255];

    //read from hex file
    initial begin
        $readmemh("mem/instr_mem.hex", mem);
    end

    always_comb begin
        access_fault = (addr[31:10] != 22'd0);
        instruction = access_fault ? 32'd0 : mem[addr[9:2]];
    end

endmodule