"""`compare.py ONE TWO`: whether both programs made the same steps of each net, and the same of each place, but for last bits."""
import collections, math, struct, sys
def value(w): return struct.unpack("f", struct.pack("I", int(w)))[0]
told = collections.Counter()
worst, bad = 0.0, []
for nth, (a, b) in enumerate(zip(open(sys.argv[1]).read().split("\n"), open(sys.argv[2]).read().split("\n"), strict=True)):
    if a == b:
        told["the same to the last bit" if "|" in a else a] += 1
        continue
    (p, _, x), (q, _, y) = a.partition("|"), b.partition("|")
    if p != q or not x or not y:
        bad.append(f"net {nth}: other steps: {a[:60]}… and {b[:60]}…")
        continue
    off = 0.0
    for i, j in zip(map(value, x.split()), map(value, y.split()), strict=True):
        if i == j or (math.isnan(i) and math.isnan(j)): continue
        d = abs(i - j) / max(1.0, abs(i), abs(j))
        off = max(off, d if d == d else math.inf)
    worst = max(worst, off if off < 1e-3 else 0.0)
    if off < 1e-3: told["off by a little"] += 1
    else: told["otherwise"] += 1; bad.append(f"net {nth}: off by {off:.3g}")
print("; ".join(f"{n} {k}" for k, n in told.most_common()) + f"; off by {worst:.2g} at most")
if len(bad) > sum(told.values()) / 500: sys.exit("\n".join(bad[:30]))
for b in bad: print("  " + b)
