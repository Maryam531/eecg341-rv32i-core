# EXPECT exceptions=4
# TESTS : a trap must WIN over a younger taken branch or JAL that tries to redirect fetch in the same cycle.
# RESULT: x20=4 x19=1, x2=0 x3=0, and x11..x18 all 0 (any non-zero means a branch redirect overrode a trap).
#         Traps: (0x08, 4) (0x18, 6) (0x28, 11) (0x38, 4).
    addi x20, x0, 0           # x20 = trap counter
    addi x1, x0, 5            # x1 = 5
    lw   x2, 2(x0)           # trap 1: misaligned load (cause 4), x2 must stay 0
    beq  x0, x0, a1           # younger taken branch, must be squashed
    addi x12, x0, 1           # poison (fall-through)
a1: addi x11, x0, 1           # poison (branch target)
r1:
    sw   x1, 2(x0)            # trap 2: misaligned store (cause 6)
    bne  x1, x0, a2           # younger taken branch, must be squashed
    addi x13, x0, 1           # poison
a2: addi x14, x0, 1           # poison
r2:
    ecall                     # trap 3: environment call (cause 11)
    beq  x0, x0, a3           # younger taken branch, must be squashed
    addi x15, x0, 1           # poison
a3: addi x16, x0, 1           # poison
r3:
    lw   x3, 2(x0)            # trap 4: misaligned load (cause 4), x3 must stay 0
    jal  x0, a4               # younger JAL, must be squashed
    addi x17, x0, 1           # poison
a4: addi x18, x0, 1           # poison
r4:
    addi x19, x0, 1           # marker: all four traps resumed
    ebreak                    # end of test
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
handler:
    addi x20, x20, 1         # count this trap
    addi x21, x0, 1         # x21 = k
    beq  x20, x21, r1       # trap number k resumes at label r1
    addi x21, x0, 2         # x21 = k
    beq  x20, x21, r2       # trap number k resumes at label r2
    addi x21, x0, 3         # x21 = k
    beq  x20, x21, r3       # trap number k resumes at label r3
    addi x21, x0, 4         # x21 = k
    beq  x20, x21, r4       # trap number k resumes at label r4
    ebreak                   # unexpected extra trap: stop here
