#!/usr/bin/env python3
"""Merge Verilator coverage files and report SystemVerilog `cover` points.

Every simulation run (sw/run_test.py) writes logs/cov/<config>_<program>.dat when the
simulator was built with --coverage (the default Makefile flags). This script

  1. sums all .dat files into logs/cov/merged.dat (same format Verilator writes),
  2. prints every user `cover property` point with its total hit count and flags
     the ones that were never hit,
  3. prints the overall line/toggle summary and writes annotated sources (verilator_coverage).

Usage:
    python3 sw/cov_report.py [--dir logs/cov] [--strict]
--strict   exit with status 1 if any user cover point was never hit.
"""
import argparse
import glob
import os
import re
import shutil
import subprocess
import sys

SEP1, SEP2 = "\x01", "\x02"


def parse_key(key):
    """'\\x01f\\x02file\\x01l\\x02123...' -> {'f': 'file', 'l': '123', ...}"""
    fields = {}
    for part in key.split(SEP1):
        if SEP2 in part:
            k, v = part.split(SEP2, 1)
            fields[k] = v
    return fields


def read_dat(path):
    counts = {}
    with open(path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            m = re.match(r"C '(.*)' (\d+)\s*$", line.rstrip("\n"))
            if m:
                counts[m.group(1)] = counts.get(m.group(1), 0) + int(m.group(2))
    return counts


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", default="logs/cov")
    ap.add_argument("--strict", action="store_true")
    args = ap.parse_args()

    files = sorted(f for f in glob.glob(os.path.join(args.dir, "*.dat"))
                   if os.path.basename(f) != "merged.dat")
    if not files:
        print(f"cov_report: no .dat files in {args.dir} (build with --coverage and run tests first)")
        return 1

    merged = {}
    for f in files:
        for k, v in read_dat(f).items():
            merged[k] = merged.get(k, 0) + v

    merged_path = os.path.join(args.dir, "merged.dat")
    with open(merged_path, "w", encoding="utf-8") as f:
        f.write("# SystemC::Coverage-3\n")
        for k, v in sorted(merged.items()):
            f.write(f"C '{k}' {v}\n")

    # One row per cover point: the same point appears once per build configuration
    # (default / 2way / tlb8), so sum the hits by hierarchy + source location.
    agg = {}
    for k, v in merged.items():
        fld = parse_key(k)
        if fld.get("t") == "user" or fld.get("o") == "cover" or fld.get("page", "").startswith("v_user"):
            key = (fld.get("h", "?"), fld.get("f", "?"), fld.get("l", "?"))
            agg[key] = agg.get(key, 0) + v
    user = sorted((h, f, l, v) for (h, f, l), v in agg.items())

    print(f"== Verilator user cover points ({len(files)} runs merged) ==")
    missed = [u for u in user if u[3] == 0]
    for hier, fn, line, hits in user:
        mark = "HIT " if hits else "MISS"
        print(f"  [{mark}] {hier:48s} {os.path.basename(fn)}:{line:<5s} hits={hits}")
    print(f"\ncover points: {len(user) - len(missed)}/{len(user)} hit"
          + (f"  ({len(missed)} never hit)" if missed else ""))

    vc = shutil.which("verilator_coverage")
    if vc:
        ann = os.path.join(args.dir, "annotated")
        shutil.rmtree(ann, ignore_errors=True)
        out = subprocess.run([vc, "--annotate", ann, merged_path],
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        print("\n== verilator_coverage: line/toggle coverage of the merged runs ==\n" + out.stdout.strip())
        print(f"annotated sources (lines marked %00 were never executed) -> {ann}/")
    else:
        print("\n(verilator_coverage not on PATH; skipped overall summary)")

    return 1 if (args.strict and missed) else 0


if __name__ == "__main__":
    sys.exit(main())
