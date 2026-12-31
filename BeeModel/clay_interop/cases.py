"""`make N OUT` writes what to do for both versions; `compare CASES RATTLE BLOOD` compares what came of it."""
import random, struct, sys
ACTS = ("Draw", "Clay", "Crease", "Inflate", "Grab", "Hook", "Smooth", "Flatten", "Pinch")
FALLS = ("Smooth", "Ball", "Root", "Sharp", "Linear", "Even")
MIRRORS = ("None", "X", "Y", "XY", "Z", "XZ", "YZ", "XYZ")

def make(n, path):
    rnd = random.Random(11)
    num = lambda v: "%.5f" % v
    def way():
        while True:
            v = [rnd.gauss(0, 1) for _ in range(3)]
            l = sum(c * c for c in v) ** 0.5
            if l > 0.1: return [c / l for c in v]
    def place(thing):
        d = way()
        if thing == "Ball": return d
        if thing == "Sheet": return [rnd.uniform(-1.4, 1.4), rnd.uniform(-1.4, 1.4), 0]
        if thing == "Block": return [d[0] * 0.9, d[1] * 0.6, d[2] * 0.5]
        return [rnd.uniform(-3, 3), rnd.choice((-0.3, 0.3)), rnd.uniform(-0.3, 0.3)]
    vec = lambda v: ",".join(num(c) for c in v)
    def camera(thing): return "@camera %s %s %s 0 0 0 %d" % (num(rnd.uniform(-180, 180)), num(rnd.uniform(-70, 70)), num(rnd.uniform(3, 7) * (1.6 if thing == "Bar" else 1)), rnd.random() < 0.25)
    def line(first, to):
        x, y = 400 + rnd.gauss(0, 50), 300 + rnd.gauss(0, 40)
        out = ["%s %s %s %d %d" % (first, num(x), num(y), rnd.random() < 0.2, rnd.random() < 0.15)]
        for _ in range(rnd.randrange(1, 7)):
            x += rnd.gauss(0, 30); y += rnd.gauss(0, 30)
            out.append("%s %s %s" % (to, num(x), num(y)))
        return out + ["@end"]
    with open(path, "w") as out:
        for i in range(n):
            thing = ("Ball", "Block", "Sheet", "Ball", "Bar")[i % 5]
            steps = [thing, "object.set name=%s visible=true" % thing, "select.object name=%s" % thing]
            if thing == "Bar":
                for _ in range(rnd.randrange(1, 4)):
                    bone, w, s = rnd.choice(("Mid", "Arm.L", "Arm.R")), num(rnd.choice((1, 1, 0.5, 0))), num(rnd.choice((1, 0.5)))
                    kind, fall, mirror = rnd.choice(("Paint", "Paint", "Soften")), rnd.choice(FALLS), rnd.choice(("true", "false"))
                    if rnd.random() < 0.5:
                        p = place(thing); q = [c + rnd.gauss(0, 0.5) for c in p]
                        steps.append(f"weight.stroke name=Bar bone={bone} kind={kind} at={vec(p)} to={vec(q)} radius={num(rnd.uniform(0.2, 1))} weight={w} strength={s} falloff={fall} mirror={mirror}")
                    elif rnd.random() < 0.15: steps.append(f"weight.put name=Bar bone={bone} weight={w}")
                    else: steps += [f"weight.brush kind={kind} radius={num(rnd.uniform(15, 120))} weight={w} strength={s} falloff={fall} mirror={mirror}", camera(thing), "select.object name=Bar", f"weight.bone name={bone}"] + line("@weigh", "@weigh_to")
            else:
                for _ in range(rnd.randrange(1, 4)):
                    act, fall, mirror = rnd.choice(ACTS), rnd.choice(FALLS), rnd.choice(MIRRORS)
                    if rnd.random() < 0.45:
                        p, r = place(thing), rnd.uniform(0.1, 0.8)
                        if thing == "Block" and rnd.random() < 0.5: p = [0.3, 0.1, 0.5]
                        q = [c + rnd.gauss(0, 0.4) for c in p]
                        detail = "" if rnd.random() < 0.5 else " detail=" + num(r * rnd.uniform(0.08, 0.5))
                        steps.append(f"sculpt.stroke name={thing} kind={act} at={vec(p)} to={vec(q)} radius={num(r)} strength={num(rnd.uniform(-1, 1))} falloff={fall} mirror={mirror}{detail}")
                    else:
                        steps.append(camera(thing))
                        if rnd.random() < 0.3:
                            steps += [f"sculpt.brush kind=Mask radius={num(rnd.uniform(20, 120))} strength=1 falloff={fall} mirror={mirror} adds=false"] + line("@press", "@to")
                            if rnd.random() < 0.5: steps.append("sculpt.mask how=" + rnd.choice(("Invert", "Soften")))
                        steps += [f"sculpt.brush kind={act} radius={num(rnd.uniform(15, 120))} strength={num(rnd.uniform(0.1, 1))} falloff={fall} mirror={mirror} adds={rnd.choice(('true', 'false'))} detail={num(rnd.uniform(6, 30))}"] + line("@press", "@to")
            out.write("|".join(steps) + "\n")

def floats(words): return [struct.unpack("<f", struct.pack("<I", int(w)))[0] for w in words]
def compare(cases, one, two):
    lines, a, b = (open(p).read().splitlines() for p in (cases, one, two))
    assert len(lines) == len(a) == len(b), (len(lines), len(a), len(b))
    same, near, other, missed, moved = 0, [], [], 0, 0
    for i, (x, y) in enumerate(zip(a, b)):
        missed += "missed" in x or "no " in x.split("@")[0]
        if x == y: same += 1; continue
        p, q = ([w.split() for w in t.split("@")] for t in (x, y))
        if p[0] != q[0]: other.append((9, i, "one says no: %s, %s" % (p[0], q[0]))); continue
        if p[2] != q[2]: other.append((8, i, "%d and %d numbers for the faces" % (len(p[2]), len(q[2])))); continue
        off = max((abs(u - v) for u, v in zip(floats(p[1]), floats(q[1]))), default=0)
        def pulls(l):
            out = []
            for t in " ".join(l).split(";"):
                w = t.split(); out.append(dict(zip(w[::2], floats(w[1::2]))))
            return out
        u, v = pulls(p[3]), pulls(q[3])
        if len(u) != len(v): other.append((7, i, "weights for %d and %d points" % (len(u), len(v)))); continue
        for s, t in zip(u, v):
            for k in set(s) | set(t): off = max(off, abs(s.get(k, 0) - t.get(k, 0)))
        (near if off < 0.001 else other).append((off, i, "%.6f off" % off))
    print(f"{len(lines)} cases: {same} the same to the last bit, {len(near)} within 0.001, {len(other)} others; in {missed} something was refused")
    near.sort(reverse=True); other.sort(reverse=True)
    for w in near[:2] + other[:12]: print("  case %d: %s" % (w[1], w[2]))
    if len(other) * 100 > len(lines): sys.exit(1)
if sys.argv[1] == "make": make(int(sys.argv[2]), sys.argv[3])
else: compare(*sys.argv[2:5])
