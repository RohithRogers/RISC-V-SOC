# ============================================================
# TEST 5: Data forwarding (EX→EX and MEM→EX)
# Back-to-back dependent instructions — no NOPs inserted.
# The pipeline must forward results to avoid stale reads.
# ============================================================
.text
.globl _start

_start:
    # --- EX→EX forwarding (1-cycle dependency) ---
    addi x1, x0, 10         # x1 = 10
    addi x2, x1, 5          # x2 = x1 + 5 = 15   (forward x1 from MEM→EX)
    addi x3, x2, 3          # x3 = x2 + 3 = 18   (forward x2 from MEM→EX)
    add  x4, x1, x2         # x4 = 10 + 15 = 25  (forward x2 from MEM→EX, x1 from WB→EX)

    # --- Long forwarding chain ---
    addi x5, x0, 1          # x5 = 1
    add  x5, x5, x5         # x5 = 2  (forward from MEM)
    add  x5, x5, x5         # x5 = 4  (forward from MEM)
    add  x5, x5, x5         # x5 = 8  (forward from MEM)
    add  x5, x5, x5         # x5 = 16 (forward from MEM)

    # --- WB→EX forwarding (2-cycle dependency) ---
    addi x6, x0, 20         # x6 = 20
    nop                      # 1 bubble
    addi x7, x6, 7          # x7 = 27  (forward x6 from WB→EX)

    # --- Both operands forwarded from different stages ---
    addi x8, x0, 100        # x8 = 100
    addi x9, x0, 200        # x9 = 200    (x8 produced 1 cycle ago → MEM fwd)
    add  x10, x8, x9        # x10 = 300   (x8 from WB, x9 from MEM)

    # --- Store with forwarded data ---
    addi x11, x0, 42        # x11 = 42
    sw   x11, 0(x0)         # store x11 (forwarded) to mem[0]
    lw   x12, 0(x0)         # x12 = 42

    # --- Forwarding into branch operands ---
    addi x13, x0, 5         # x13 = 5
    addi x14, x0, 5         # x14 = 5  (x13 fwd from WB, x14 from MEM for the beq below)
    beq  x13, x14, fwd_branch_pass
    addi x15, x0, 99        # should be skipped
    jal  x0, done
fwd_branch_pass:
    addi x15, x0, 1         # x15 = 1 (branch with forwarded operands worked)

done:
    beq x0, x0, done

# Expected:
#  x1=10, x2=15, x3=18, x4=25, x5=16
#  x6=20, x7=27, x8=100, x9=200, x10=300
#  x11=42, x12=42, x13=5, x14=5, x15=1
