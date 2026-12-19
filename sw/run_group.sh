#!/bin/bash
# usage: bash sw/run_group.sh test1 test2 ...   (names without .s)
for t in "$@"; do
  echo "--- $t"
  make test PROGRAM=tb/programs/$t.s MAX_CYCLES=3000 2>&1 | grep -E "PASS|FAIL|rror"
done
