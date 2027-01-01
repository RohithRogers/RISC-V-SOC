# ============================================================
# TEST 6: Load-use hazard (stall test)
# A load followed immediately by an instruction that uses
# the loaded value must stall 1 cycle (pipeline inserts bubble)
# ============================================================
.text
.globl _start

_start:
    # --- Basic load-use ---
    addi x1, x0, 99
    sw   x1, 0(x0)          # mem[0] = 99
    lw   x2, 0(x0)          # x2 = 99  (load)
    addi x3, x2, 1          # x3 = 100 (uses x2 immediately → stall 1 cycle)

    # --- Load then R-type using both operands ---
    addi x4, x0, 50
    sw   x4, 4(x0)          # mem[4] = 50
    lw   x5, 4(x0)          # x5 = 50  (load)
    add  x6, x5, x4         # x6 = 50 + 50 = 100  (x5 load-use stall, x4 from WB or reg)

    # --- Load-use in rs2 only ---
    addi x7, x0, 30
    sw   x7, 8(x0)          # mem[8] = 30
    lw   x8, 8(x0)          # x8 = 30
    add  x9, x7, x8         # x9 = 30 + 30 = 60  (x8 load-use stall)

    # --- Load-use in store data ---
    addi x10, x0, 77
    sw   x10, 12(x0)        # mem[12] = 77
    lw   x11, 12(x0)        # x11 = 77
    sw   x11, 16(x0)        # store x11 to mem[16] (load-use stall on store data)
    lw   x12, 16(x0)        # x12 = 77

    # --- Load-use in branch condition ---
    addi x13, x0, 5
    sw   x13, 20(x0)        # mem[20] = 5
    lw   x14, 20(x0)        # x14 = 5
    beq  x14, x13, load_br_pass  # load-use stall, then branch
    addi x15, x0, 99        # should be skipped
    jal  x0, done
load_br_pass:
    addi x15, x0, 1         # x15 = 1

    # --- Chained load-use ---
    addi x16, x0, 10
    sw   x16, 24(x0)        # mem[24] = 10
    lw   x17, 24(x0)        # x17 = 10
    addi x18, x17, 5        # x18 = 15 (load-use stall)
    addi x19, x18, 5        # x19 = 20 (forwarded, no stall)

done:
    beq x0, x0, done

# Expected:
#  x2=99, x3=100, x5=50, x6=100, x8=30, x9=60
#  x11=77, x12=77, x14=5, x15=1
#  x17=10, x18=15, x19=20
