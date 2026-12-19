# TESTS : load-use in every position (address register, rs1, rs2, both operands), pointer chasing,
#         gap of 0 (stall), 1 (forward) and 2 (regfile), and priority: newer ALU write beats older load.
# RESULT: x4=8 x5=12 x6=99 x7=198 x8=99 x9=107 x10=99 x11=107 x12=99 x13=198 x14=99 x15=198
#         x16=55 x17=55 (NOT 8). memory[0]=8 [4]=99 [8]=12 [12]=99. No traps.
    addi x1, x0, 8           # x1 = 8, an address
    sw   x1, 0(x0)           # memory[0] = 8 (pointer to address 8)
    addi x2, x0, 12          # x2 = 12, an address
    sw   x2, 8(x0)           # memory[8] = 12 (pointer to address 12)
    addi x3, x0, 99          # x3 = 99, the final value
    sw   x3, 12(x0)          # memory[12] = 99
    sw   x3, 4(x0)           # memory[4] = 99
    lw   x4, 0(x0)          # x4 = 8
    lw   x5, 0(x4)           # address from the previous load: stall, x5 = memory[8] = 12
    lw   x6, 0(x5)           # again: stall, x6 = memory[12] = 99
    add  x7, x6, x6          # load-use on BOTH operands, x7 = 198
    lw   x8, 4(x0)           # x8 = 99
    add  x9, x1, x8          # loaded value as rs2, stall, x9 = 107
    lw   x10, 4(x0)          # x10 = 99
    add  x11, x10, x1        # loaded value as rs1, stall, x11 = 107
    lw   x12, 4(x0)          # x12 = 99
    nop                      # gap of 1: no stall, forwarded
    add  x13, x12, x12       # x13 = 198
    lw   x14, 4(x0)          # x14 = 99
    nop                      # gap 1
    nop                      # gap 2: value now from the register file
    add  x15, x14, x14       # x15 = 198
    lw   x16, 0(x0)          # x16 = 8, OLDER writer of x16
    addi x16, x0, 55         # NEWER writer of x16 = 55
    add  x17, x16, x0        # must use the NEWER value, x17 = 55
    ebreak                   # end of test
