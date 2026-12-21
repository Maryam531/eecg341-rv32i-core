#!/usr/bin/env python3
"""coverage_matrix.py - run every directed test on every config, sum all
COVERAGE_* counters, and list the points that no test ever hit."""
import glob, os, subprocess, sys

CONFIGS = [("default", "obj_dir"), ("2way", "obj_2way"), ("tlb8", "obj_tlb8")]

def parse(out):
    pts = {}
    for line in out.splitlines():
        tok = line.split()
        if not tok or not tok[0].startswith("COVERAGE"):
            continue
        tag, prefix = tok[0], ""
        for t in tok[1:]:
            if "=" in t:
                k, v = t.split("=", 1)
                try:
                    val = int(v)
                except ValueError:
                    continue
                name = tag + ("." + prefix if prefix else "") + "." + k
                pts[name] = val
            else:
                prefix = t.rstrip(":")
    return pts

def main():
    tests = sorted(glob.glob("tb/programs/*.s"))
    total, hit_by, failed = {}, {}, []
    for cfg, bdir in CONFIGS:
        sim = f"{bdir}/Vtb_core"
        if not os.path.exists(sim):
            print(f"WARNING: {sim} missing, skipping {cfg} (run make regress first)")
            continue
        for t in tests:
            r = subprocess.run([sys.executable, "sw/run_test.py", t, "--sim", sim,
                                "--config", cfg], stdout=subprocess.PIPE,
                               stderr=subprocess.STDOUT, text=True)
            if r.returncode != 0 or "PASS" not in r.stdout:
                failed.append(f"{t}@{cfg}")
            name = os.path.basename(t)
            for p, v in parse(r.stdout).items():
                total[p] = total.get(p, 0) + v
                if v > 0:
                    hit_by.setdefault(p, []).append(f"{name}@{cfg}")
                else:
                    hit_by.setdefault(p, [])
    zeros = sorted(p for p in total if total[p] == 0)
    with open("docs/coverage_matrix.md", "w") as f:
        f.write("# Functional coverage matrix (all directed tests x all configs)\n\n")
        f.write("| Coverage point | Total hits | Tests hitting it | Example |\n|---|---:|---:|---|\n")
        for p in sorted(total):
            ex = ", ".join(hit_by[p][:2])
            f.write(f"| {p} | {total[p]} | {len(hit_by[p])} | {ex} |\n")
        f.write(f"\n**Points: {len(total)}, hit: {len(total)-len(zeros)}, never hit: {len(zeros)}**\n")
    print(f"Tests run: {len(tests)} x {len(CONFIGS)} configs, failed: {len(failed)}")
    for x in failed:
        print("  FAILED:", x)
    print(f"Coverage points: {len(total)}, hit: {len(total)-len(zeros)}, NEVER hit: {len(zeros)}")
    for p in zeros:
        print("  ZERO:", p)
    print("Full table written to docs/coverage_matrix.md")

main()
