# EXPECT exceptions=0
# TESTS : faulting instructions (illegal, misaligned load, misaligned store, ecall) sitting in the shadow of a
#         TAKEN branch must NOT raise an exception, because they are on the wrong path.
# RESULT: x10=7, zero traps (trap_log.txt empty, summary shows no traps checked), x2=0.
    addi x1, x0, 1           # x1 = 1
    beq  x1, x1, s1          # always taken, skips the illegal word
    .word 0xffffffff         # illegal instruction on the wrong path: must NOT trap
s1:
    beq  x1, x1, s2          # always taken, skips the misaligned load
    lw   x2, 2(x0)           # misaligned load on the wrong path: must NOT trap
s2:
    beq  x1, x1, s3          # always taken, skips the misaligned store
    sw   x1, 2(x0)           # misaligned store on the wrong path: must NOT trap
s3:
    beq  x1, x1, s4          # always taken, skips the ecall
    ecall                    # ecall on the wrong path: must NOT trap
s4:
    addi x10, x0, 7          # marker, proves we got here with zero traps
    ebreak                   # end of test
