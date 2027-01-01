# ============================================================
# TEST 3: Store & Load (SW/LW, SH/LH/LHU, SB/LB/LBU)
# Stores values then loads them back to verify data memory
# ============================================================
.text
.globl _start

_start:
    # --- Word store/load ---
    addi x1, x0, 42         # x1 = 42
    sw   x1, 0(x0)          # mem[0] = 42
    lw   x2, 0(x0)          # x2 = 42

    addi x3, x0, -1         # x3 = 0xFFFFFFFF
    sw   x3, 4(x0)          # mem[4] = 0xFFFFFFFF
    lw   x4, 4(x0)          # x4 = 0xFFFFFFFF

    # --- Halfword store/load ---
    addi x5, x0, 0x123      # x5 = 0x123
    sh   x5, 8(x0)          # mem[8] lower half = 0x0123
    lh   x6, 8(x0)          # x6 = 0x00000123 (sign-extended, positive)
    lhu  x7, 8(x0)          # x7 = 0x00000123 (zero-extended)

    # Store negative halfword
    addi x8, x0, -2         # x8 = 0xFFFFFFFE
    sh   x8, 12(x0)         # mem[12] lower half = 0xFFFE
    lh   x9, 12(x0)         # x9 = 0xFFFFFFFE (sign-extended)
    lhu  x10, 12(x0)        # x10 = 0x0000FFFE (zero-extended)

    # --- Byte store/load ---
    addi x11, x0, 0x55      # x11 = 0x55
    sb   x11, 16(x0)        # mem[16] byte 0 = 0x55
    lb   x12, 16(x0)        # x12 = 0x00000055 (sign-extended, positive)
    lbu  x13, 16(x0)        # x13 = 0x00000055 (zero-extended)

    # Store negative byte
    addi x14, x0, -128      # x14 = 0xFFFFFF80
    sb   x14, 20(x0)        # mem[20] byte 0 = 0x80
    lb   x15, 20(x0)        # x15 = 0xFFFFFF80 (sign-extended)
    lbu  x16, 20(x0)        # x16 = 0x00000080 (zero-extended)

    # --- Word at offset via base register ---
    addi x17, x0, 100       # x17 = base address 100
    addi x18, x0, 0x7FF     # x18 = 2047
    sw   x18, 0(x17)        # mem[100] = 2047
    lw   x19, 0(x17)        # x19 = 2047

done:
    beq x0, x0, done

# Expected:
#  x2=42, x4=0xFFFFFFFF, x6=0x123, x7=0x123
#  x9=0xFFFFFFFE, x10=0xFFFE
#  x12=0x55, x13=0x55
#  x15=0xFFFFFF80, x16=0x80
#  x19=2047
