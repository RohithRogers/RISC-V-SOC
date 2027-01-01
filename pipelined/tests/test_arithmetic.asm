# ============================================================
# TEST 1: Arithmetic & Logic (R-type and I-type)
# Tests: add, sub, and, or, xor, sll, srl, sra, slt, sltu
#        addi, andi, ori, xori, slli, srli, srai, slti, sltiu
#        lui, auipc
# Expected final register state documented at end
# ============================================================
.text
.globl _start

_start:
    # --- I-type immediate ALU ---
    addi x1, x0, 10        # x1 = 10
    addi x2, x0, 3         # x2 = 3
    addi x3, x0, -5        # x3 = -5   (0xFFFFFFFB)
    addi x4, x1, -3        # x4 = 7

    # --- R-type register ALU ---
    add  x5, x1, x2        # x5 = 13
    sub  x6, x1, x2        # x6 = 7
    and  x7, x1, x2        # x7 = 10 & 3 = 2
    or   x8, x1, x2        # x8 = 10 | 3 = 11
    xor  x9, x1, x2        # x9 = 10 ^ 3 = 9
    sll  x10, x1, x2       # x10 = 10 << 3 = 80
    srl  x11, x1, x2       # x11 = 10 >> 3 = 1
    sra  x12, x3, x2       # x12 = -5 >>> 3 = -1 (0xFFFFFFFF)
    slt  x13, x3, x1       # x13 = (-5 < 10) = 1
    sltu x14, x1, x3       # x14 = (10 <u 0xFFFFFFFB) = 1

    # --- I-type shifts and compares ---
    slli x15, x1, 4        # x15 = 10 << 4 = 160
    srli x16, x1, 1        # x16 = 10 >> 1 = 5
    srai x17, x3, 2        # x17 = -5 >>> 2 = -2 (0xFFFFFFFE)
    slti x18, x3, 0        # x18 = (-5 < 0) = 1
    sltiu x19, x0, 1       # x19 = (0 <u 1) = 1
    andi x20, x1, 6        # x20 = 10 & 6 = 2
    ori  x21, x1, 5        # x21 = 10 | 5 = 15
    xori x22, x1, 15       # x22 = 10 ^ 15 = 5

    # --- LUI / AUIPC ---
    lui  x23, 0xDEADB       # x23 = 0xDEADB000
    auipc x24, 0            # x24 = PC of this instruction = 23 * 4 = 92 (0x5C)

done:
    beq x0, x0, done

# Expected:
#  x1=10, x2=3, x3=-5, x4=7, x5=13, x6=7, x7=2, x8=11, x9=9
#  x10=80, x11=1, x12=-1, x13=1, x14=1, x15=160, x16=5, x17=-2
#  x18=1, x19=1, x20=2, x21=15, x22=5, x23=0xDEADB000, x24=92 (0x5C)
