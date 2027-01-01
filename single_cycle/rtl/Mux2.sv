module multiplexer_2_to_1 (
    input logic [31:0] a,
    input logic [31:0] b,
    input logic sel,
    output logic [31:0] y
);

    always_comb begin
        case (sel)
            1'b0: y = a;
            1'b1: y = b;
            default: y = 32'd0; // Default case to avoid latches
        endcase
    end
endmodule