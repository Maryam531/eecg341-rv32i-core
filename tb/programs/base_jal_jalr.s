# TESTS : JAL and JALR targets, link values, a call and return, forwarding into JALR's base register,
#         JALR clearing bit 0 of its target, JALR with an offset, and JALR where rd == rs1.
# RESULT: x10=83 (any wrong-path poison would add 100), x1=0x08 x3=0x20 x4=0x34 x6=0x48
#         x7=0x5C (the link, not the target) x12=0x24 x13=0x3D x16=0x40. No traps.
    addi  x10, x0, 0          # 0x00: x10 = 0, running total
    jal   x1, func1           # 0x04: call func1, x1 = 0x08 (return address)
    addi  x10, x10, 1         # 0x08: runs AFTER func1 returns, x10 = 11
    jal   x0, skip            # 0x0C: plain jump, link goes to x0 and is discarded
    addi  x10, x10, 100       # 0x10: poison, must be skipped
skip:
    auipc x12, 0              # 0x14: x12 = 0x14 (this PC)
    addi  x12, x12, 16        # 0x18: x12 = 0x24 (address of target2)
    jalr  x3, 0(x12)          # 0x1C: x12 forwarded from the addi above; x3 = 0x20, jump to 0x24
    addi  x10, x10, 100       # 0x20: poison, must be skipped
target2:
    addi  x10, x10, 20        # 0x24: x10 = 31
    auipc x13, 0              # 0x28: x13 = 0x28
    addi  x13, x13, 21        # 0x2C: x13 = 0x3D (odd address, bit 0 set)
    jalr  x4, 0(x13)          # 0x30: bit 0 must be cleared, target 0x3C; x4 = 0x34
    addi  x10, x10, 100       # 0x34: poison, must be skipped
    addi  x10, x10, 100       # 0x38: poison, must be skipped
target3:
    addi  x10, x10, 40        # 0x3C: x10 = 71
    auipc x16, 0              # 0x40: x16 = 0x40
    jalr  x6, 12(x16)         # 0x44: JALR with an offset, target 0x4C; x6 = 0x48
    addi  x10, x10, 100       # 0x48: poison, must be skipped
target4:
    addi  x10, x10, 5         # 0x4C: x10 = 76
    auipc x7, 0               # 0x50: x7 = 0x50
    addi  x7, x7, 16          # 0x54: x7 = 0x60
    jalr  x7, 0(x7)           # 0x58: rd == rs1: reads 0x60 first, then writes link 0x5C into x7
    addi  x10, x10, 100       # 0x5C: poison, must be skipped
target5:
    addi  x10, x10, 7         # 0x60: x10 = 83
    ebreak                    # 0x64: end of test
func1:
    addi  x10, x10, 10        # 0x68: the called function adds 10
    jalr  x0, 0(x1)           # 0x6C: return to x1 = 0x08, link discarded
