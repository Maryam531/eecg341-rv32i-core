#!/bin/bash
# usage: bash sw/collect_evidence.sh   (runs tests sequentially, saves evidence per test)
mkdir -p docs/evidence waves
: > docs/evidence/verdicts.txt
for t in phase0_basic sample_hazards hz_fwd_operands hz_load_chain hz_loaduse_jalr hz_x0_dest \
         branch_edges branch_loops exc_vs_branch exc_older_store exc_wrongpath \
         cache_subword_lanes mem_conflict mem_tlb_replace; do
  rm -f retire_log.txt trap_log.txt golden_log.txt golden_traps.txt dump.vcd
  make test PROGRAM=tb/programs/$t.s MAX_CYCLES=3000 > docs/evidence/$t.txt 2>&1
  v=$(grep -E '^(PASS|FAIL)' docs/evidence/$t.txt | head -1 | cut -c1-90)
  echo "$t: $v" | tee -a docs/evidence/verdicts.txt
  cp dump.vcd waves/$t.vcd 2>/dev/null
  cp retire_log.txt docs/evidence/${t}_retire.txt 2>/dev/null
  cp trap_log.txt docs/evidence/${t}_trap.txt 2>/dev/null
done
