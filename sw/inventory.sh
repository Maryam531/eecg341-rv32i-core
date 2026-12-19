#!/bin/bash
# Reports how many test programs use each RV32I instruction.
# A count of 0 means that instruction is never tested.
all="lui auipc jal jalr beq bne blt bge bltu bgeu lb lh lw lbu lhu sb sh sw addi slti sltiu xori ori andi slli srli srai add sub sll slt sltu xor srl sra or and ecall ebreak"
for m in $all; do
  # match the mnemonic at the start of a line, optionally after a label, followed by space or end of line
  c=$(grep -lE "^[[:space:]]*([A-Za-z_0-9]+:)?[[:space:]]*$m([[:space:]]|$)" tb/programs/*.s 2>/dev/null | wc -l)
  printf "%-6s used in %s test file(s)\n" "$m" "$c"
done
