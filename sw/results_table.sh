#!/bin/bash
# Runs every directed test on each configuration and writes a PASS/FAIL table.
out=docs/test_results.md
echo "| Test | default | 2way | tlb8 |" > $out
echo "|---|---|---|---|" >> $out
for f in tb/programs/*.s; do
  t=$(basename $f .s)
  row="| $t |"
  for cfg in default 2way tlb8; do
    case $cfg in default) d=obj_dir;; 2way) d=obj_2way;; tlb8) d=obj_tlb8;; esac
    if python3 sw/run_test.py $f --sim $d/Vtb_core --max-cycles 3000 --config $cfg >/dev/null 2>&1
    then r=PASS; else r=FAIL; fi
    row="$row $r |"
  done
  echo "$row" >> $out
done
echo "PASS: $(grep -o PASS $out | wc -l)   FAIL: $(grep -o FAIL $out | wc -l)"
