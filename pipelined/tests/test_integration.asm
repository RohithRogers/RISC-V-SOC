# ============================================================
# TEST 7: Comprehensive integration
# A small program that combines arithmetic, branches, loads,
# stores, jumps, forwarding, and stalls.
# Computes sum(1..10) = 55 iteratively, stores it, and
# performs a factorial(5) = 120 via a subroutine call.
# ============================================================
.text
.globl _start

_start:
    # ---- Part A: sum(1..10) = 55 ----
    addi x1, x0, 0          # x1 = sum = 0
    addi x2, x0, 1          # x2 = i = 1
    addi x3, x0, 10         # x3 = limit = 10

sum_loop:
    add  x1, x1, x2         # sum += i            (forwarding test)
    addi x2, x2, 1          # i++                  (forwarding test)
    bge  x2, x3, sum_last   # if i >= 10 do last  (branch + forwarding)
    jal  x0, sum_loop       # loop back            (jump test)

sum_last:
    add  x1, x1, x2         # add final i=10
    # x1 should be 55

    sw   x1, 0(x0)          # mem[0] = 55         (store test)
    lw   x4, 0(x0)          # x4 = 55             (load + load-use below)
    addi x5, x4, 0          # x5 = 55             (load-use stall test)

    # ---- Part B: factorial(5) = 120 via subroutine ----
    addi x10, x0, 5         # x10 = n = 5  (argument)
    addi x11, x0, 1         # x11 = result = 1
    jal  x20, factorial      # call factorial; x20 = return addr
    # x11 = 120 on return

    sw   x11, 4(x0)         # mem[4] = 120
    lw   x6, 4(x0)          # x6 = 120

    # ---- Part C: memcpy-like test (4 words) ----
    addi x7, x0, 0xA
    sw   x7, 32(x0)
    addi x7, x0, 0xB
    sw   x7, 36(x0)
    addi x7, x0, 0xC
    sw   x7, 40(x0)
    addi x7, x0, 0xD
    sw   x7, 44(x0)

    # Copy mem[32..44] to mem[48..60]
    lw   x8, 32(x0)
    sw   x8, 48(x0)
    lw   x8, 36(x0)
    sw   x8, 52(x0)
    lw   x8, 40(x0)
    sw   x8, 56(x0)
    lw   x8, 44(x0)
    sw   x8, 60(x0)

    # Read back
    lw   x21, 48(x0)        # x21 = 0xA
    lw   x22, 52(x0)        # x22 = 0xB
    lw   x23, 56(x0)        # x23 = 0xC
    lw   x24, 60(x0)        # x24 = 0xD

    jal  x0, done

factorial:
    # Iterative: x10 = n, x11 = accumulator (starts at 1)
fact_loop:
    beq  x10, x0, fact_done
    # mul not in RV32I, so shift-add multiply: x11 = x11 * x10
    # Use simple repeated addition instead
    addi x12, x0, 0         # x12 = product = 0
    addi x13, x11, 0        # x13 = multiplicand = x11
    addi x14, x10, 0        # x14 = multiplier = x10
mul_loop:
    beq  x14, x0, mul_done
    add  x12, x12, x13      # product += multiplicand (forwarding)
    addi x14, x14, -1       # multiplier--            (forwarding)
    jal  x0, mul_loop
mul_done:
    addi x11, x12, 0        # x11 = product
    addi x10, x10, -1       # n--
    jal  x0, fact_loop
fact_done:
    jalr x0, x20, 0          # return

done:
    beq x0, x0, done

# Expected:
#  x1=55, x4=55, x5=55
#  x11=120, x6=120
#  x21=0xA, x22=0xB, x23=0xC, x24=0xD
#  mem[0]=55, mem[4]=120
