`timescale 1ns/1ps
module debug_mulh_tb;
    logic clk = 1'b0;
    logic rst_n = 1'b0;
    logic [31:0] instruction;
    rv32i_top dut (.clk(clk), .rst_n(rst_n), .instruction(instruction));
    always #5 clk = ~clk;

    initial begin
        $readmemh("tests/test_m_extension.hex", dut.instr_mem_inst.mem);
        #1; rst_n = 1'b0;
        @(posedge clk); @(posedge clk); rst_n = 1'b1;

        repeat (200) begin
            @(posedge clk);
            #1;
            if (dut.valid_ex && dut.m_ext_ex && dut.rd_ex == 11) begin
                $display("t=%0t | MULH x11: fa=%h fb=%h sa=%b sb=%b m_done=%b upper=%h lower=%h m_state=%0d",
                    $time, dut.fa, dut.fb, dut.is_signed_a, dut.is_signed_b, dut.m_done, dut.product_upper, dut.product_lower, dut.m_state);
            end
        end
        $display("Final x11=%h", dut.reg_file_inst.registers[11]);
        $finish;
    end
endmodule
