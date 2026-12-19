# TESTS : hazards feeding STORE DATA and BRANCH operands; load-use stall straight into a branch and a store;
#         back-to-back loads; a not-taken branch whose operand was just produced.
# RESULT: x2=7 x3=7 x7=12 x8=12 x10=7 x11=7 x12=14 x13=1, x9=0 ,
#         memory[0]=7 [4]=7 [8]=12. No traps.
    addi x1, x0, 7           # x1 = 7
    sw   x1, 0(x0)           # memory[0] = 7
    lw   x2, 0(x0)           # x2 = 7, arrives late from memory
    sw   x2, 4(x0)           # load-use into STORE DATA: needs a stall, memory[4] = 7
    addi x4, x0, 7           # x4 = 7, value to compare against
    lw   x3, 4(x0)          # x3 = 7 from memory
    beq  x3, x4, ok1         # load-use straight into a BRANCH: stall, then taken (7 == 7)
    addi x9, x0, 99          # wrong-path poison, must never retire
ok1:
    addi x5, x0, 5           # x5 = 5
    addi x6, x5, 1           # x6 = 6
    bne  x6, x5, ok2         # x6 forwarded into the compare, taken (6 != 5)
    addi x9, x0, 98          # wrong-path poison, must never retire
ok2:
    add  x7, x6, x6          # x7 = 12, both operands forwarded
    sw   x7, 8(x0)           # store data forwarded from the add above, memory[8] = 12
    lw   x8, 8(x0)           # x8 = 12
    lw   x10, 0(x0)          # x10 = 7, first of two back-to-back loads
    lw   x11, 4(x0)          # x11 = 7, second load
    add  x12, x10, x11       # x12 = 14, uses x11 immediately: load-use stall
    addi x13, x0, 1          # x13 = 1
    beq  x13, x0, bad        # 1 != 0, so NOT taken
    ebreak                   # normal end of test
bad:
    addi x9, x0, -1          # only reached if the not-taken branch was wrongly taken
    ebreak                   # end of test
