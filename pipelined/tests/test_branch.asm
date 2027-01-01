# ============================================================
# TEST 2: Branches (all 6 branch conditions)
# Uses a "pass counter" in x31 — each passed branch adds 1
# Expected: x31 = 6 if all branches resolve correctly
# ============================================================
.text
.globl _start

_start:
    addi x31, x0, 0        # pass counter
    addi x1, x0, 10
    addi x2, x0, 10
    addi x3, x0, 5
    addi x4, x0, -1        # 0xFFFFFFFF (unsigned large)

    # --- BEQ (equal) ---
    beq  x1, x2, beq_pass
    jal  x0, done           # should not reach here
beq_pass:
    addi x31, x31, 1        # pass +1

    # --- BNE (not equal) ---
    bne  x1, x3, bne_pass
    jal  x0, done
bne_pass:
    addi x31, x31, 1        # pass +1

    # --- BLT (signed less than) ---
    blt  x4, x1, blt_pass   # -1 < 10 signed
    jal  x0, done
blt_pass:
    addi x31, x31, 1        # pass +1

    # --- BGE (signed greater or equal) ---
    bge  x1, x3, bge_pass   # 10 >= 5
    jal  x0, done
bge_pass:
    addi x31, x31, 1        # pass +1

    # --- BLTU (unsigned less than) ---
    bltu x3, x4, bltu_pass  # 5 <u 0xFFFFFFFF
    jal  x0, done
bltu_pass:
    addi x31, x31, 1        # pass +1

    # --- BGEU (unsigned greater or equal) ---
    bgeu x4, x1, bgeu_pass  # 0xFFFFFFFF >=u 10
    jal  x0, done
bgeu_pass:
    addi x31, x31, 1        # pass +1

    # --- Verify branch NOT taken works ---
    # BEQ with unequal should fall through
    addi x5, x0, 0          # x5 = 0 (fall-through marker)
    beq  x1, x3, bad_beq    # 10 != 5, should NOT branch
    addi x5, x0, 1          # x5 = 1 (reached correctly)
    jal  x0, done
bad_beq:
    addi x5, x0, 99         # should not reach

done:
    beq x0, x0, done

# Expected: x31=6, x5=1
