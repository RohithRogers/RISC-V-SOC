# ============================================================
# TEST 8: RV32M Extension Test
# Tests all 8 instructions:
#   mul, mulh, mulhsu, mulhu
#   div, divu, rem, remu
# Includes:
#   - Signed and unsigned multiplication (lower and upper)
#   - Signed and unsigned division and remainder
#   - Division by zero
#   - Signed overflow (-2^31 / -1)
#   - Data forwarding to and from M instructions
# ============================================================
.text
.globl _start

_start:
    # --------------------------------------------------------
    # 1. Multiplications
    # --------------------------------------------------------
    # mul: 15 * 3 = 45
    addi x1, x0, 15
    addi x2, x0, 3
    mul  x3, x1, x2        # x3 = 45

    # mul with negative: 10 * (-4) = -40
    addi x4, x0, 10
    addi x5, x0, -4
    mul  x6, x4, x5        # x6 = -40 (0xFFFFFFD8)

    # mulh: (-15) * (-3) = +45, upper 32 bits should be 0
    addi x7, x0, -15
    addi x8, x0, -3
    mulh x9, x7, x8        # x9 = 0

    # mulh with large numbers:
    # 0x80000000 * 0x80000000 (signed: -2^31 * -2^31 = +2^62)
    # 64-bit result = 0x40000000_00000000 -> upper = 0x40000000, lower = 0
    lui  x10, 0x80000
    mulh x11, x10, x10     # x11 = 0x40000000

    # mulhu: 0xFFFFFFFF * 0xFFFFFFFF (unsigned)
    # (2^32 - 1)^2 = 2^64 - 2^33 + 1 = 0xFFFFFFFE_00000001
    addi x12, x0, -1       # 0xFFFFFFFF
    mulhu x13, x12, x12    # x13 = 0xFFFFFFFE

    # mulhsu: (-1) * 2 (signed * unsigned)
    # -1 * 2 = -2 = 0xFFFFFFFF_FFFFFFFE -> upper = 0xFFFFFFFF
    addi x14, x0, 2
    mulhsu x15, x12, x14   # x15 = 0xFFFFFFFF

    # --------------------------------------------------------
    # 2. Divisions & Remainders
    # --------------------------------------------------------
    # div: 10 / 2 = 5
    addi x16, x0, 10
    addi x17, x0, 2
    div  x18, x16, x17      # x18 = 5

    # rem: 10 % 3 = 1
    addi x19, x0, 3
    rem  x20, x16, x19      # x20 = 1

    # div (signed negative): (-10) / 3 = -3
    addi x21, x0, -10
    div  x22, x21, x19      # x22 = -3 (0xFFFFFFFD)

    # rem (signed negative dividend): (-10) % 3 = -1
    rem  x23, x21, x19      # x23 = -1 (0xFFFFFFFF)

    # divu & remu (unsigned): 10 / 3
    divu x24, x16, x19      # x24 = 3
    remu x25, x16, x19      # x25 = 1

    # --------------------------------------------------------
    # 3. Corner Cases (Div by zero & Overflow)
    # --------------------------------------------------------
    # Division by zero: 10 / 0 = -1 (0xFFFFFFFF), rem = 10
    addi x26, x0, 0
    div  x27, x16, x26      # x27 = 0xFFFFFFFF
    rem  x28, x16, x26      # x28 = 10

    # Signed overflow: -2^31 / -1 = -2^31, rem = 0
    # x10 is 0x80000000 (-2^31)
    addi x29, x0, -1
    div  x30, x10, x29      # x30 = 0x80000000
    rem  x31, x10, x29      # x31 = 0

done:
    beq x0, x0, done
