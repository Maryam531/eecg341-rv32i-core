# EXPECT exceptions=1
# TESTS : ecall arriving while an OLDER load is still in the pipeline; the load must still complete.
# RESULT: x2=9 (older load completed), x3=0 (squashed), x10=5. One trap: (pc 0x0C, cause 11).
    addi x1, x0, 9           # x1 = 9
    sw   x1, 0(x0)           # memory[0] = 9
    lw   x2, 0(x0)           # older load, must still write x2 = 9
    ecall                    # environment call at 0x0C: trap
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
    addi x10, x0, 5          # marker that the handler ran
    ebreak                   # end of test
