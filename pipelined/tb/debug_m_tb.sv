`timescale 1ns/1ps
module debug_m_tb;
    logic clk = 1'b0;
    logic rst_n = 1'b0;
    logic [31:0] instruction;
    rv32i_top dut (.clk(clk), .rst_n(rst_n), .instruction(instruction));
    always #5 clk = ~clk;

    initial begin
        $readmemh("tests/test_m_extension.hex", dut.instr_mem_inst.mem);
        #1; rst_n = 1'b0;
        @(posedge clk); @(posedge clk); rst_n = 1'b1;

        repeat (60) begin
            @(posedge clk);
            #1;
            $display("t=%0t | PC1=%0d PC2=%0d PC_ID=%0d | EX: pc=%0d v=%b m=%b rd=%0d f3=%b fa=%0d fb=%0d m_done=%b m_res=%0d alu=%0d | MEM: v=%b rd=%0d alu=%0d | WB: v=%b rd=%0d data=%0d | m_state=%0d m_stall=%b stall=%b",
                $time, dut.pc_if1, dut.pc_if2, dut.pc_id,
                dut.pc_ex, dut.valid_ex, dut.m_ext_ex, dut.rd_ex, dut.f3_ex, dut.fa, dut.fb, dut.m_done, dut.m_result, dut.alu_ex,
                dut.valid_mem, dut.rd_mem, dut.alu_mem,
                dut.valid_wb, dut.rd_wb, dut.wb_data,
                dut.m_state, dut.m_stall, dut.stall);
        end
        $finish;
    end
endmodule
