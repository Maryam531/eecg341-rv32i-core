# EXPECT exceptions=1
# TESTS : precise exception: an OLDER store must complete, the FAULTING (misaligned) store must change nothing.
# RESULT: x4=77 (older store landed, memory[0] untouched by the bad store), x3=0 (squashed), x10=3.
#         One trap: (pc 0x0C, cause 6).
    addi x1, x0, 77          # x1 = 77
    sw   x1, 0(x0)           # OLDER store, memory[0] = 77, must complete
    addi x2, x0, 5           # x2 = 5
    sw   x2, 2(x0)           # misaligned store at 0x0C: trap, must NOT touch memory
    addi x3, x0, 99          # younger instruction, must be squashed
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
    nop
    nop
    nop
    nop
    nop
    nop
handler:
    lw   x4, 0(x0)           # x4 must be exactly 77
    addi x10, x0, 3          # marker that the handler ran
    ebreak                   # end of test
