# ============================================================
# TEST 4: JAL and JALR
# Tests jump-and-link (JAL), jump-and-link-register (JALR),
# and verifies return address (PC+4) is stored correctly
# ============================================================
.text
.globl _start

_start:
    addi x1, x0, 0          # x1 = 0 (will be set by subroutine)

    # --- JAL test ---
    jal  x10, subroutine1    # x10 = PC+4 = 8; jump to subroutine1
    # return here at PC=8
    addi x2, x0, 1           # x2 = 1 (proves we returned)

    # --- JALR test ---
    addi x20, x0, 0          # x20 = 0
    jal  x11, subroutine2    # x11 = PC+4 = 20; jump to subroutine2
    # return here at PC=20
    addi x3, x0, 1           # x3 = 1 (proves we returned from jalr chain)

    # --- Forward JAL (skip over data) ---
    jal  x0, skip_region     # jump forward, x0 discards return addr
    addi x4, x0, 99          # SHOULD BE SKIPPED
    addi x4, x0, 99          # SHOULD BE SKIPPED
skip_region:
    addi x4, x0, 42          # x4 = 42 (reached correctly)

    jal  x0, done

subroutine1:
    addi x1, x0, 77          # x1 = 77
    jalr x0, x10, 0          # return to caller (PC = x10)

subroutine2:
    addi x20, x0, 55         # x20 = 55
    jalr x0, x11, 0          # return to caller (PC = x11)

done:
    beq x0, x0, done

# Expected:
#  x1=77, x2=1, x3=1, x4=42
#  x10=8 (return addr from first JAL)
#  x11=20 (return addr from second JAL)
#  x20=55
