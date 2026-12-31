"""`make N OUT` writes what to do for both versions, `rounds N OUT` does so with round edges where parts are cut; `compare CASES RATTLE BLOOD` compares what came of it."""
import random, re, sys

def make(n, path, rounds=False):
    rnd = random.Random(7)
    num = lambda v: "%.4f" % v
    at = lambda x, y: "%s,%s" % (num(x), num(y))
    some = lambda a, b: num(rnd.uniform(a, b))
    def outline(turn):
        """A closed outline around 0,0, or beside the axis if it `turn`s; how many lines it has, and where its middle is."""
        x = rnd.choice((0, 1, 1.8)) if turn else 0
        kind = rnd.randrange(6)
        if kind == 0: return ["sketch.rectangle from=%s to=%s" % (at(x if turn else -1, -rnd.uniform(0.4, 1)), at(x + rnd.uniform(0.5, 1.2), rnd.uniform(0.4, 1)))], 4
        if kind == 1 and x > 0: return ["sketch.circle at=%s radius=%s" % (at(x, 0), some(0.3, 0.95))], 1
        if kind == 1: return (["sketch.arc from=0,-0.8 to=0,0.8 by=0.8,0", "sketch.line from=0,0.8 to=0,-0.8"], 2) if turn else (["sketch.circle at=0,0 radius=" + some(0.5, 1.3)], 1)
        if kind == 2:
            # Half round at both ends.
            r, l = rnd.uniform(0.3, 0.6), rnd.uniform(0.4, 1)
            a = [(-l, -r), (l, -r), (l, r), (-l, r)]
            a = [(p + (l + x if turn else 0), q) for p, q in a]
            mid = a[1][0] + r
            return ["sketch.line from=%s to=%s" % (at(*a[0]), at(*a[1])), "sketch.arc from=%s to=%s by=%s" % (at(*a[1]), at(*a[2]), at(mid, 0)), "sketch.line from=%s to=%s" % (at(*a[2]), at(*a[3])), "sketch.line from=%s to=%s" % (at(*a[3]), at(*a[0]))], 4
        # Corners at uneven angles, all seen from the middle.
        import math
        k = rnd.randrange(3, 8)
        turns = sorted(rnd.uniform(0, 1) for _ in range(k)); turns = [(i + 0.6 * t) / k for i, t in enumerate(turns)]
        p = [(math.cos(t * math.tau) * rnd.uniform(0.6, 1.3) + (x + 1.35 if turn else 0), math.sin(t * math.tau) * rnd.uniform(0.6, 1.3)) for t in turns]
        return ["sketch.line from=%s to=%s" % (at(*p[i]), at(*p[(i + 1) % k])) for i in range(k)], k
    def rules(lines):
        out = []
        for _ in range(rnd.randrange(0, 4)):
            a, b = rnd.randrange(lines), rnd.randrange(lines + 1)
            kind = rnd.choice(("Level", "Upright", "Parallel", "Square", "Equal", "Touch", "Fixed", "Long", "Radius", "Angle", "Far", "Across", "Up", "Off", "Round", "Round", "Round", "Chamfer", "On", "Middle"))
            v = {"Angle": (20, 160), "Round": (0.05, 0.3), "Chamfer": (0.05, 0.3)}.get(kind, (0.4, 1.6))
            sized = kind in ("Long", "Radius", "Angle", "Far", "Across", "Up", "Off", "Round", "Chamfer")
            two = kind in ("Parallel", "Square", "Equal", "Touch", "Angle", "Far", "Across", "Up", "Off", "On", "Middle")
            out.append("sketch.rule kind=%s a=%d%s%s" % (kind, a, " b=%d" % b if two else "", " value=" + some(*v) if sized and rnd.random() < 0.9 else ""))
        return out
    def body(turn):
        if turn: return "sketch.body kind=Turn angle=%s axis=Y steps=%d" % (rnd.choice(("360", "360", "360", "90", "250")), rnd.choice((32, 64, 64)))
        rim = rnd.random()
        s = "sketch.body depth=" + some(0.5, 2)
        if rim < 0.4: s += " %s=%s" % (rnd.choice(("top", "bottom")), some(0.02, 0.2))
        if rim < 0.15: s += " top=" + some(0.02, 0.2)
        s = s if s.count("top") < 2 else s[:s.rindex(" top")]
        return s + rnd.choice(("", "", " chamfer=true")) + rnd.choice(("", "", " both=true")) + rnd.choice(("", "", " holes=false")) + rnd.choice(("", " steps=32"))
    def sketch(name, first):
        turn = rnd.random() < 0.3
        plane = rnd.choice(("XY", "XZ", "YZ"))
        where = "0,0,0" if first else ",".join(num(rnd.gauss(0, 0.6)) for _ in range(3))
        lines, count = outline(turn)
        out = ["sketch.new name=%s plane=%s at=%s" % (name, plane, where)] + lines
        if not turn and rnd.random() < 0.4:
            out.append("sketch.circle at=%s radius=%s" % (at(rnd.uniform(-0.1, 0.1), rnd.uniform(-0.1, 0.1)), some(0.1, 0.25)))
            count += 1
        out += [body(turn)] + (rules(count) if first or rnd.random() < 0.3 else [])
        if rnd.random() < 0.2: out.append("sketch.size index=%d value=%s" % (rnd.randrange(8), some(0.1, 1.5)))
        if not first and rnd.random() < 0.4: out.append("object.rotate axis=%s degrees=%s" % (rnd.choice(("1,0,0", "0,1,0", "0,0,1", "1,1,0")), rnd.choice(("90", "45", "20", some(0, 180)))))
        if rnd.random() < 0.15: out.append("object.set name=%s scale=%s" % (name, rnd.choice(("2,2,2", "-1,1,1", "0.5,0.5,0.5", "1.3,1,1"))))
        return out + ["sketch.list name=" + name]
    def tidy(name, at, over):
        """As parts are: straight and simple."""
        r = rnd.random()
        plane, tall = ("XY", at[2]) if r < 0.75 else (rnd.choice(("XZ", "YZ")), 0)
        size = (0.9, 1.5) if over is None else (0.2, 0.7)
        out = ["sketch.new name=%s plane=%s at=%s,%s,%s" % (name, plane, num(at[0]), num(at[1]), num(tall))]
        kind, x, y = rnd.randrange(4), rnd.uniform(*size), rnd.uniform(*size)
        if kind < 2: out.append("sketch.circle at=0,0 radius=" + num(x))
        else:
            out.append("sketch.rectangle from=%s to=%s" % (at_(-x, -y), at_(x, y)))
            if kind == 3: out += ["sketch.rule kind=Round a=%d value=%s" % (k, num(min(x, y) * 0.4)) for k in range(1, 5)]
        out.append("sketch.body depth=%s%s" % (some(0.4, 1.2) if over is None else some(0.5, 3), rnd.choice(("", " both=true")) if over is None else " both=true"))
        if over is not None and rnd.random() < 0.2: out.append("object.rotate axis=%s degrees=%s" % (rnd.choice(("1,0,0", "0,1,0", "1,1,0")), some(0, 40)))
        return out
    at_ = at
    def rim(): return " %s%s" % (num(rnd.choice((0.02, 0.04, 0.08, 0.15))), rnd.choice((" 0", " 0", " 1")))
    with open(path, "w") as out:
        for i in range(n):
            if rounds:
                steps = []
                neat = i % 4 != 3
                for k, name in enumerate("ABCD"[:rnd.randrange(2, 5) if neat else rnd.randrange(2, 4)]):
                    where = [0, 0, 0] if k == 0 else [rnd.choice((0, 0, rnd.uniform(-1.2, 1.2))), rnd.choice((0, 0, rnd.uniform(-1.2, 1.2))), rnd.choice((0, rnd.uniform(-1, 1)))]
                    if rnd.random() < 0.08: steps.append("object.add kind=%s name=%s" % (rnd.choice(("Cube", "Cylinder", "Sphere")), name)); steps.append("object.set name=%s scale=%s" % (name, rnd.choice(("0.4,0.4,0.4", "0.6,0.6,0.6"))))
                    else: steps += tidy(name, where, None if k == 0 else 1) if neat else sketch(name, k == 0)
                    # Now and then what cuts is cut itself.
                    if k: steps.append("@cut %s %s %d%s" % ("A" if k < 3 or rnd.random() < 0.7 else "C", name, rnd.choice((0, 0, 1, 1, 2)), rim() if rnd.random() < 0.85 else ""))
                out.write("|".join(steps) + "\n")
                continue
            steps = sketch("A", True)
            if i % 3: steps += sketch("B", False) + ["@cut A B %d" % rnd.randrange(3)]
            if i % 6 == 5: steps += sketch("C", False) + ["@cut A C %d" % rnd.randrange(3)]
            out.write("|".join(steps) + "\n")

NUMBER = re.compile(r"-?\d+\.?\d*(?:[eE][-+]?\d+)?")
def cases(path):
    return [c.split("\n") for c in ("\n" + open(path).read()).split("\ncase\n")[1:]]
def differ(a, b, near):
    """How far two texts are from each other in their numbers, for how large those are if that is more than 1; `None`: in more than those."""
    if a == b: return 0
    if NUMBER.sub("~", a) != NUMBER.sub("~", b): return None
    p, q = NUMBER.findall(a), NUMBER.findall(b)
    if len(p) != len(q): return None
    return max(abs(float(x) - float(y)) for x, y in zip(p, q)) / max(1, max(abs(float(x)) for x in p) / near)

def compare(names, rattle, blood):
    names, rattle, blood = open(names).read().split("\n"), cases(rattle), cases(blood)
    assert len(rattle) == len(blood), "%d and %d" % (len(rattle), len(blood))
    kept = sum(l.count("stay sharp") for c in rattle for l in c if l.startswith("cut "))
    same = close = exact = flat = cut = slivers = 0
    other = []
    for i, (a, b) in enumerate(zip(rattle, blood)):
        steps = [l for l in a if l.startswith("step ")]
        if steps and re.match(r"step 0 \d", steps[0]): exact += 1; cut += "@cut" in names[i]
        else: flat += 1
        if a == b: same += 1; continue
        # The meshes have to be alike. Flat faces in a STEP file aren't always: which ones are one with their neighbours, and which way slivers
        # look, are near things.
        n = min(next((i for i, l in enumerate(c) if l.startswith("step ")), len(c) - 1) for c in (a, b)) + 1
        loose = steps and not steps[0].startswith("step 0 ") and a[n:] != b[n:]
        if loose: a, b = a[:n], b[:n]
        why = None
        if len(a) != len(b): why = "%d and %d lines" % (len(a), len(b))
        for x, y in zip(a, b):
            # What went wrong is told in other words, and so are lists.
            if x[:3] == y[:3] == "no ": continue
            if x[:5] == y[:5] == "said ": x, y = " ".join(NUMBER.findall(x)), " ".join(NUMBER.findall(y))
            d = differ(x, y, 10000 if x.startswith("#") else 10)
            # Of a STEP file in millimetres, and else in metres.
            if d is None or d > (2e-4 if x.startswith("#") else 2e-6): why = (why or "") + " by %s: %s || %s" % (d, x[:150], y[:150]); break
        if why: other.append((i, why))
        else:
            close += 1
            slivers += bool(loose)
    print("ok: %d of %d as beemodelrt has them, %d more but for last bits; %d with true sides in STEP, %d of those cut; %d cuts stay sharp; %d of those with flat faces have others in STEP, if only by a last bit" % (same, len(rattle), close, exact, cut, kept, slivers))
    for i, why in other: print("  %d differs%s\n    %s" % (i, why, names[i][:700]))
    return len(other) * 50 > len(rattle)

if sys.argv[1] in ("make", "rounds"): make(int(sys.argv[2]), sys.argv[3], sys.argv[1] == "rounds")
else: sys.exit(compare(*sys.argv[2:]))
