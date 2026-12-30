#!/usr/bin/env python3
"""Runs both programs turn about, with 1, 2 and 4 threads, and says how long each part takes. Stops if any result differs."""
import json, os, pathlib, re, statistics, subprocess, sys
here = pathlib.Path(__file__).parent
rounds, reps = int(sys.argv[1]) if len(sys.argv) > 1 else 5, "60"
hands = [1, 2, 4]
times, sums = {}, {}
def take(who, text, only=None):
    case = None
    for line in text.splitlines():
        m = re.match(r"(\S+): \d+ things", line)
        if m: case = m[1]; continue
        n = re.search(r"hands (\d+)", line)
        if n and only and int(n[1]) not in only: continue
        if "one by one" not in line and not n and only and 4 not in only: continue
        if "one by one" in line and only and 4 not in only: continue
        k = line.split()[0]
        meds = [float(x) for x in re.findall(r"median ([\d.]+)", line)]
        h = re.search(r"\b[0-9a-f]{16}\b", line)
        if k == "touch": sums.setdefault((case, "touch"), set()).add(h[0]); times.setdefault((case, f"touch {n[1]}", who), []).append(meds[0])
        elif k == "step": times.setdefault((case, f"touch in a step {n[1]}", who), []).append(meds[0]); times.setdefault((case, f"step {n[1]}", who), []).append(meds[1])
        elif "lots" in line: sums.setdefault((case, "solve"), set()).add(h[0]); times.setdefault((case, "lay", who), []).append(meds[0]); times.setdefault((case, "solve", who), []).append(meds[1])
        else: sums.setdefault((case, "solve"), set()).add(h[0]); times.setdefault((case, "solve one by one", who), []).append(meds[-1])
        if "as the engine: false" in line: sys.exit(f"not as the engine: {case}")
def run(cmd, **env): return subprocess.run(cmd, check=True, capture_output=True, text=True, env={**os.environ, **env}).stdout
for r in range(rounds):
    take("rust", run([here / "out/reference", here / "out/rec", reps]))
    take("blood", run([here / "out/blood", here / "out/rec", reps], BLOOD_THREADS="4"), {1, 4})
    take("blood", run([here / "out/blood", here / "out/rec", reps], BLOOD_THREADS="2"), {2})
    print(f"round {r + 1} of {rounds}", file=sys.stderr)
bad = [k for k, v in sums.items() if len(v) != 1]
if bad: sys.exit(f"NOT THE SAME: {bad}")
print(f"all {len(sums)} results are the same in both, to the last bit\n")
cases = list(dict.fromkeys(k[0] for k in times)); kinds = list(dict.fromkeys(k[1] for k in times))
out = {}
for kind in kinds:
    print(f"{kind:<20} {'reference':>10} {'Blood':>10} {'Blood takes':>12}   spread between rounds")
    ratios = []
    for c in cases:
        a, b = times[c, kind, "rust"], times[c, kind, "blood"]
        x, y = statistics.median(a), statistics.median(b); ratios.append(y / x)
        out[f"{c} {kind}"] = [x, y]
        print(f"  {c:<18} {x:>10.3f} {y:>10.3f} {y / x:>11.2f}x   {min(a):.3f}-{max(a):.3f}, {min(b):.3f}-{max(b):.3f}")
    print(f"  {'geometric mean':<18} {'':>10} {'':>10} {statistics.geometric_mean(ratios):>11.2f}x")
(here / "out/result.json").write_text(json.dumps(out, indent=1))
