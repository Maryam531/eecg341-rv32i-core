# EXPECT exceptions=3
# TESTS : SYSTEM-opcode instructions other than ecall/ebreak must be illegal (cause 2) in RV32I without CSR support.
#         csrrw (CSR instruction), mret, wfi. Each traps once and resumes at the next label.
# RESULT: x20=3 x21=3 x22=1, x1=0 (a wrongly executed csrrw would write x1).
#         Traps (cause 2): pc 0x04, 0x08, 0x0C.
    addi x20, x0, 0           # 0x00: x20 = trap counter
    .word 0x300010F3          # 0x04: trap 1: csrrw x1, mstatus, x0
r1:
    .word 0x30200073          # 0x08: trap 2: mret
r2:
    .word 0x10500073          # 0x0C: trap 3: wfi
r3:
    addi x22, x0, 1           # 0x10: marker, all three traps resumed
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
