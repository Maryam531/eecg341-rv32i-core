#!/bin/bash
# usage: bash sw/exc_finish.sh FILE N
#   pads FILE with nops so the next line lands at 0x100 (instruction 64),
#   then, if N > 0, appends a handler that counts traps in x20 and resumes at labels r1..rN
f="$1"; n_traps="$2"
# count real instructions: strip comments, strip leading labels, drop blank lines
n=$(sed -e 's/#.*//' -e 's/^[[:space:]]*[A-Za-z_0-9]*:[[:space:]]*//' -e '/^[[:space:]]*$/d' "$f" | wc -l)
for i in $(seq $((64 - n))); do echo "    nop" >> "$f"; done
if [ "$n_traps" -gt 0 ]; then
  {
    echo "handler:"
    echo "    addi x20, x20, 1         # count this trap"
    for k in $(seq "$n_traps"); do
      echo "    addi x21, x0, $k         # x21 = k"
      echo "    beq  x20, x21, r$k       # trap number k resumes at label r$k"
    done
    echo "    ebreak                   # unexpected extra trap: stop here"
  } >> "$f"
fi
