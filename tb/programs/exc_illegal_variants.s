# EXPECT exceptions=6
# TESTS : six different illegal encodings, each must trap with cause 2 and then resume at the next label.
#         Includes M-extension mul, RV64-only ld/sd, a bad funct7, and a reserved opcode.
# RESULT: x20=6 x21=6 x22=1 x23=123, x1=0 (no illegal instruction may write a register).
#         Traps (cause 2): pc 0x14, 0x18, 0x1C, 0x20, 0x24, 0x28.
#         If RTL and golden both accept an encoding (EXPECT exceptions=6 fails), tell Members 2 and 3.
    addi x20, x0, 0           # x20 = trap counter (handler increments it)
    addi x2, x0, 5            # x2 = 5 (would make a wrongly executed mul visible)
    addi x3, x0, 7            # x3 = 7
    addi x4, x0, 123          # x4 = 123
    sw   x4, 0(x0)            # memory[0] = 123 (a wrongly executed sd would clobber it)
    .word 0x00000000          # trap 1: all-zero word, opcode 0 is not valid
r1:
    .word 0x023100B3          # trap 2: mul x1,x2,x3 (M extension, not RV32I)
r2:
    .word 0x00003083          # trap 3: ld x1,0(x0) (funct3=3, RV64 only)
r3:
    .word 0x00003023          # trap 4: sd x0,0(x0) (funct3=3, RV64 only)
r4:
    .word 0x403110B3          # trap 5: R-type funct3=001 with funct7=0x20 (only sub/sra may use 0x20)
r5:
    .word 0x0000007F          # trap 6: reserved opcode 1111111
r6:
    addi x22, x0, 1           # marker: all six traps were resumed
    lw   x23, 0(x0)           # x23 = 123 if no sd wrote memory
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
    addi x21, x0, 5         # x21 = k
    beq  x20, x21, r5       # trap number k resumes at label r5
    addi x21, x0, 6         # x21 = k
    beq  x20, x21, r6       # trap number k resumes at label r6
    ebreak                   # unexpected extra trap: stop here
