module data_memory(
    input  logic        clk,
    input  logic        rst_n,

    // Write port (MEM stage)
    input  logic        mem_write,
    input  logic [2:0]  write_funct3,
    input  logic [31:0] write_addr,
    input  logic [31:0] write_data,

    // Synchronous Read port (EX stage addr -> MEM stage read_data)
    input  logic        mem_read,
    input  logic [2:0]  read_funct3,
    input  logic [31:0] read_addr,

    output logic [31:0] read_data,
    output logic        access_fault
);

    // Simple data memory with 256 words (1KB)
    logic [31:0] mem [0:255];

    initial begin
        $readmemh("mem/data_mem.hex", mem);
    end

    // Latched read address and control signals from EX stage
    logic [31:0] addr_reg;
    logic [2:0]  funct3_reg;
    logic        mem_read_reg;
    logic        read_access_fault_reg;

    // Synchronous read: latch address and control on posedge clk (Scheme A)
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            addr_reg              <= 32'd0;
            funct3_reg            <= 3'd0;
            mem_read_reg          <= 1'b0;
            read_access_fault_reg <= 1'b0;
        end else begin
            addr_reg     <= read_addr;
            funct3_reg   <= read_funct3;
            mem_read_reg <= mem_read;
            if (mem_read) begin
                read_access_fault_reg <= (read_addr[31:10] != 22'd0);
            end else begin
                read_access_fault_reg <= 1'b0;
            end
        end
    end

    // Synchronous memory write (performed on posedge clk for write operations in MEM stage)
    logic write_access_fault;
    always_comb begin
        write_access_fault = 1'b0;
        if (mem_write) begin
            if (write_addr[31:10] != 22'd0)
                write_access_fault = 1'b1;
            else begin
                case (write_funct3)
                    3'b001: if (write_addr[0]) write_access_fault = 1'b1;
                    3'b010: if (write_addr[1:0] != 2'b00) write_access_fault = 1'b1;
                    default: write_access_fault = 1'b0;
                endcase
            end
        end
    end

    always_ff @(posedge clk) begin
        if (mem_write && !write_access_fault) begin
            case (write_funct3)
                3'b000: mem[write_addr[9:2]][write_addr[1:0] * 8 +: 8]   <= write_data[7:0];  // SB
                3'b001: mem[write_addr[9:2]][write_addr[1] * 16 +: 16]   <= write_data[15:0]; // SH
                3'b010: mem[write_addr[9:2]]                             <= write_data;       // SW
                default: ;
            endcase
        end
    end

    // Combinational format/slice of read data in MEM stage using registered address/control.
    // Forward newly written store data if a write to the same word occurred in MEM.
    logic [31:0] raw_word;
    logic [31:0] selected_word;
    logic [7:0]  selected_byte;
    logic [15:0] selected_halfword;

    always_comb begin
        read_data    = 32'd0;
        access_fault = 1'b0;

        if (mem_read_reg) begin
            access_fault = read_access_fault_reg;
            if (!read_access_fault_reg) begin
                raw_word = mem[addr_reg[9:2]];
                // Write-to-read forwarding for same cycle write in MEM
                if (mem_write && !write_access_fault && (write_addr[9:2] == addr_reg[9:2])) begin
                    case (write_funct3)
                        3'b000: raw_word[write_addr[1:0] * 8 +: 8]   = write_data[7:0];
                        3'b001: raw_word[write_addr[1] * 16 +: 16]   = write_data[15:0];
                        3'b010: raw_word                             = write_data;
                        default: ;
                    endcase
                end

                selected_word     = raw_word;
                selected_byte     = selected_word[addr_reg[1:0] * 8 +: 8];
                selected_halfword = selected_word[addr_reg[1] * 16 +: 16];

                case (funct3_reg)
                    3'b000: read_data = {{24{selected_byte[7]}}, selected_byte}; // LB
                    3'b001: begin // LH
                        if (addr_reg[0])
                            access_fault = 1'b1;
                        else
                            read_data = {{16{selected_halfword[15]}}, selected_halfword};
                    end
                    3'b010: begin // LW
                        if (addr_reg[1:0] != 2'b00)
                            access_fault = 1'b1;
                        else
                            read_data = selected_word;
                    end
                    3'b100: read_data = {24'd0, selected_byte}; // LBU
                    3'b101: begin // LHU
                        if (addr_reg[0])
                            access_fault = 1'b1;
                        else
                            read_data = {16'd0, selected_halfword};
                    end
                    default: access_fault = 1'b1;
                endcase
            end
        end else if (mem_write) begin
            access_fault = write_access_fault;
        end
    end

endmodule