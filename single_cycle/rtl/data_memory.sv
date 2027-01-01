module data_memory(
    input  logic        clk,
    input  logic        rst_n,

    input  logic        mem_write,
    input  logic        mem_read,
    input  logic [2:0]  funct3,

    input  logic [31:0] addr,
    input  logic [31:0] write_data,

    output logic [31:0] read_data,
    output logic        access_fault
);

    // Simple data memory with 256 words (1KB)
    logic [31:0] mem [0:255];
    logic [31:0] selected_word;
    logic [7:0] selected_byte;
    logic [15:0] selected_halfword;

    initial begin
        $readmemh("mem/data_mem.hex", mem);
    end

    always_comb begin
        read_data = 32'd0;
        access_fault = 1'b0;
        selected_word = 32'd0;
        selected_byte = 8'd0;
        selected_halfword = 16'd0;

        if (mem_read || mem_write) begin
            if ((mem_read && mem_write) || (addr[31:10] != 22'd0)) begin
                access_fault = 1'b1;
            end else if (mem_read) begin
                selected_word = mem[addr[9:2]];
                selected_byte = selected_word[addr[1:0] * 8 +: 8];
                selected_halfword = selected_word[addr[1] * 16 +: 16];

                case (funct3)
                    3'b000: read_data = {{24{selected_byte[7]}}, selected_byte}; // LB
                    3'b001: begin // LH
                        if (addr[0])
                            access_fault = 1'b1;
                        else
                            read_data = {{16{selected_halfword[15]}}, selected_halfword};
                    end
                    3'b010: begin // LW
                        if (addr[1:0] != 2'b00)
                            access_fault = 1'b1;
                        else
                            read_data = selected_word;
                    end
                    3'b100: read_data = {24'd0, selected_byte}; // LBU
                    3'b101: begin // LHU
                        if (addr[0])
                            access_fault = 1'b1;
                        else
                            read_data = {16'd0, selected_halfword};
                    end
                    default: access_fault = 1'b1;
                endcase
            end else begin
                case (funct3)
                    3'b000: begin // SB
                        // Byte writes are performed in the clocked block.
                    end
                    3'b001: begin // SH
                        if (addr[0])
                            access_fault = 1'b1;
                    end
                    3'b010: begin // SW
                        if (addr[1:0] != 2'b00)
                            access_fault = 1'b1;
                    end
                    default: access_fault = 1'b1;
                endcase
            end
        end
    end

    always_ff @(posedge clk) begin
        if (mem_write && !access_fault) begin
            case (funct3)
                3'b000: mem[addr[9:2]][addr[1:0] * 8 +: 8] <= write_data[7:0]; // SB
                3'b001: mem[addr[9:2]][addr[1] * 16 +: 16] <= write_data[15:0]; // SH
                3'b010: mem[addr[9:2]] <= write_data; // SW
                default: begin
                end
            endcase
        end
    end

endmodule