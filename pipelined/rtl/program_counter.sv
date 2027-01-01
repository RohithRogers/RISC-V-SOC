module program_counter (
    input  logic        clk,
    input  logic        rst_n,
    input logic [31:0] next_pc,
    output logic [31:0] current_pc
);

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) current_pc <= 32'd0;
        else current_pc <= next_pc;
    end

endmodule