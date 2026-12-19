# EXPECT exceptions=3
# TESTS : faults right behind cache misses; older loads and stores must still complete, faulting ones must not.
# RESULT: x20=3 x19=1 x9=5 (older store landed), x8=0 (faulting load did not write).
#         x6 and x7 are whatever the golden model says (the older loads must retire).
#         Traps: (0x0C, 6) (0x14, 4) (0x1C, 2).
    addi x20, x0, 0           # x20 = trap counter
    addi x1, x0, 5            # x1 = 5
    lw   x6, 768(x0)          # cold cache miss (0x300), older than the fault, must complete
    sw   x1, 2(x0)            # trap 1: misaligned store (cause 6) while the miss is in flight
r1:
    lw   x7, 784(x0)          # cold miss on another line (0x310), must complete
    lw   x8, 2(x0)            # trap 2: misaligned load (cause 4), x8 must stay 0
r2:
    sw   x1, 800(x0)          # store miss (0x320), memory[0x320] = 5, must complete
    .word 0xffffffff          # trap 3: illegal instruction (cause 2) behind a store miss
r3:
    lw   x9, 800(x0)          # x9 = 5 proves the older store landed before the trap
    addi x19, x0, 1           # marker: all traps resumed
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
    ebreak                   # unexpected extra trap: stop here
