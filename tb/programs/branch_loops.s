# TESTS : predictor-training patterns: a 20-iteration countdown loop, an alternating taken/not-taken branch,
#         nested loops (inner branch reused 4 times), and 4 taken branches in a row landing on branches.
# RESULT: x1=0 x2=20 x3=16 x4=8 x5=1 x7=0 x8=20 x9=0 x11=1, x30=0 (poison), memory[0]=20 [4]=8 [8]=20.
#         No traps. Check the PERF line yourself: do NOT add EXPECT mispredicts until you can explain the number.
    addi x1, x0, 20           # x1 = loop counter
    addi x2, x0, 0            # x2 = iterations done
loop1:
    addi x2, x2, 1            # count one iteration
    addi x1, x1, -1           # decrement the counter
    bne  x1, x0, loop1        # backward branch: taken 19 times, not taken once
    addi x3, x0, 0            # x3 = i
    addi x4, x0, 0            # x4 = number of odd i
    addi x6, x0, 16           # x6 = limit
loop2:
    andi x5, x3, 1            # x5 = i & 1
    beq  x5, x0, even         # alternates: taken (even), not taken (odd)
    addi x4, x4, 1            # odd path: count it
even:
    addi x3, x3, 1            # i = i + 1
    bne  x3, x6, loop2        # backward branch, taken 15 times
    addi x7, x0, 4            # x7 = outer counter
    addi x8, x0, 0            # x8 = total inner iterations
outer:
    addi x9, x0, 5            # x9 = inner counter (reset every pass)
inner:
    addi x8, x8, 1            # count one inner iteration
    addi x9, x9, -1           # decrement the inner counter
    bne  x9, x0, inner        # inner loop branch: taken 4 times per pass
    addi x7, x7, -1           # decrement the outer counter
    bne  x7, x0, outer        # outer loop branch: taken 3 times
    beq  x0, x0, b1           # taken branch 1 of 4 in a row
    addi x30, x0, 1           # poison, must never retire
b1: beq  x0, x0, b2           # taken branch 2 of 4, lands right on a branch
    addi x30, x0, 2           # poison
b2: beq  x0, x0, b3           # taken branch 3 of 4
    addi x30, x0, 3           # poison
b3: beq  x0, x0, b4           # taken branch 4 of 4
    addi x30, x0, 4           # poison
b4: addi x11, x0, 1           # marker: reached the end
    sw   x2, 0(x0)            # memory[0] = 20
    sw   x4, 4(x0)            # memory[4] = 8
    sw   x8, 8(x0)            # memory[8] = 20
    ebreak                    # end of test
