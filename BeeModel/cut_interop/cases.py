"""`make OUT` writes meshes, how to set their normals and lines of the knife over them, for both versions; `compare IN RATTLE BLOOD`
compares what they made."""
import importlib.util, math, os, random, sys
spec = importlib.util.spec_from_file_location("shapes", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../modify_interop/cases.py"))
of = importlib.util.module_from_spec(spec)
sys.dont_write_bytecode = True
spec.loader.exec_module(of)
bits, value = of.bits, of.value

def one(rnd, points, faces):
    u = rnd.uniform
    told = rnd.random() < 0.5
    flat = [i for i in range(len(faces)) if rnd.random() < 0.2] if told else []
    marks = [(a, b, rnd.choice([0, 1, 1]), rnd.choice([0.0, 1.0, rnd.random()])) for a, b in of.edges_of(faces) if told and rnd.random() < 0.2]
    w = of.words(points, faces, flat, marks)
    n = sum(map(len, faces))
    share = rnd.choice((0.0, 0.3, 1.0))
    w += [n] + [bits(v) for _ in range(n) for v in ([u(-1, 1), u(-1, 1), u(-1, 1)] if rnd.random() < share else [0.0] * 3)]
    w += [int(rnd.random() < 0.4) for _ in faces]
    # Mirror, Array, Solidify, Subdivision, Bevel, Smooth by angle.
    kind, v = rnd.choice([(0, [1, 0, 0, 0.001]), (0, [1, 1, 1, 0.0]), (1, [3, 1, 0, 0, 0, 0, 0, 0.01]), (2, [0.1, -1, 1]), (3, [1, 0, 1]), (4, [0.1, 2, 30]), (9, [40])])
    w += [kind, len(v)] + [bits(x) for x in v]
    from_ = rnd.sample(range(len(points)), min(len(points), rnd.choice((1, 2, 5, 12))))
    w += [len(from_)] + from_ + [bits(u(0.1, 2.0))]
    w += [bits(u(-180, 180)), bits(u(-85, 85)), bits(u(3, 12)), int(rnd.random() < 0.4)]
    place = of.placed((u(0, 6), u(0, 6), u(0, 6)), [u(0.5, 1.5) * rnd.choice((1, 1, -1)) for _ in range(3)], (u(-0.4, 0.4),) * 3) if rnd.random() < 0.6 else of.placed((0, 0, 0), (1, 1, 1), (0, 0, 0))
    w += [bits(x) for x in place]
    # Lines across it all, or many small ones; a round one at times. 1: the middle of an edge, 2: another line.
    clicks, wide = [], rnd.choice((60, 150, 350))
    x, y = 400 + u(-40, 40), 300 + u(-40, 40)
    if rnd.random() < 0.3:
        r, k = u(12, 80), rnd.randrange(3, 9)
        clicks = [(0, x + r * math.cos(math.tau * i / k), y + r * math.sin(math.tau * i / k)) for i in range(k)]
        clicks.append(clicks[0])
    for _ in range(rnd.randrange(1 if clicks else 2, 9)):
        clicks.append((rnd.choice((0, 0, 0, 0, 0, 1, 2)), 400 + u(-wide, wide), 300 + u(-wide, wide)))
    w += [len(clicks)]
    for how, x, y in clicks: w += [how, bits(x), bits(y)]
    return w
def make(to):
    rnd = random.Random(11)
    with open(to, "w") as out:
        for _ in range(60):
            for _, (points, faces) in of.shapes(rnd): out.write(" ".join(map(str, one(rnd, points, faces))) + "\n")

NAMES = ["looks as set", "looks from faces", "plain looks", "looks after a modifier", "what is near", "what the knife made", "its points", "its picture", "its looks"]
def made(line):
    """The parts of a line; of what the knife made without points that no face has: beemodelrt drops those, ours stay."""
    p = [x.split() for x in line.split("@")]
    w = p[5]
    clicks = next(i for i, x in enumerate(w) if x in ("cut", "whole")) + 2
    at = [clicks, w.index("flat"), w.index("marks"), w.index("chosen")]
    n = [int(x) for x in w[clicks:at[1]]]
    corners = n[-1] if len(n) < 2 else next(n[k] for k in range(len(n)) if n[k] == len(n) - k - 1 and (k == 0 or n[k] > n[k - 1]))
    faces, n = n[:len(n) - corners], n[len(n) - corners:]
    used = {c: i for i, c in enumerate(sorted(set(n)))}
    flat = [int(x) for x in w[at[1] + 1:at[2]]]
    marks = [[used.get(int(w[k])), used.get(int(w[k + 1])), w[k + 2], w[k + 3]] for k in range(at[2] + 1, at[3], 4)]
    chosen = [w[at[3] + 1]] + [used.get(int(x)) for x in w[at[3] + 2:]]
    p[5] = [w[:clicks], faces, [used[c] for c in n], marks, chosen]
    p[6] = [x for i, x in enumerate(p[6]) if i // 3 in used]
    return p, flat
def told_flat(line):
    w = list(map(int, line.split())); at = 1 + w[0] * 3; faces = w[at]; at += 1
    for _ in range(faces): at += w[at] + 1
    return faces, set(w[at + 1:at + 1 + w[at]])
def off_by(a, b, near):
    """How far off the numbers are at most, or None if there are more of the one."""
    if len(a) != len(b): return None
    if near:
        if a[0::3] != b[0::3]: return None
        a, b = [v for i, v in enumerate(a) if i % 3], [v for i, v in enumerate(b) if i % 3]
    return max((abs(value(int(x)) - value(int(y))) for x, y in zip(a, b)), default=0.0)
def compare(given, one, two):
    given, one, two = (open(p).read().splitlines() for p in (given, one, two))
    if not len(given) == len(one) == len(two): sys.exit("not the same number of lines: %d %d %d" % (len(given), len(one), len(two)))
    cuts = sum(" cut " in l for l in one)
    print("%d meshes, %d of them cut" % (len(one), cuts))
    one, two = [made(l) for l in one], [made(l) for l in two]
    # A piece of a face is flat in a smooth object if the whole was. Ours knows whose it is; beemodelrt goes by where it lies, and
    # can be wrong where faces are bent. The first piece has the number of the whole.
    other, lost = set(), 0
    for i, (g, (_, a), (_, b)) in enumerate(zip(given, one, two)):
        faces, flat = told_flat(g)
        lost += {f for f in b if f < faces} != flat
        if a != b: other.add(i)
    print("flat faces: %d meshes as told, %d not; in beemodelrt %d have others" % (len(given) - lost, lost, len(other)))
    # Where points lie behind each other in the view beemodelrt can take the one that the line doesn't go on from, and cuts nothing there.
    further = {i for i, ((a, _), (b, _)) in enumerate(zip(one, two)) if len(b[5][1]) > len(a[5][1]) and int(b[5][4][0]) > int(a[5][4][0])}
    print("%d cut further than in beemodelrt" % len(further))
    wrong = 0
    for k, name in enumerate(NAMES):
        same = close = 0; bad = []; far = 0.0
        for i, ((a, _), (b, _)) in enumerate(zip(one, two)):
            a, b = a[k], b[k]
            if a == b: same += 1; continue
            off = None if k == 5 else off_by(a, b, k == 4)
            if off is not None and off <= 1.0e-3: close += 1; far = max(far, off)
            elif k == 8 and i in other or k > 4 and i in further: continue
            else: bad.append((i, off))
        print("%s: %d the same to the last bit, %d off by %.1e at most, %d not%s" % (name, same, close, far, len(bad), " " + str(bad[:8]) if bad else ""))
        wrong = max(wrong, len(bad))
    if lost or len(further) > len(one) // 50 or wrong > len(one) // 200 or cuts < len(one) // 3: sys.exit(1)
if __name__ == "__main__": make(sys.argv[2]) if sys.argv[1] == "make" else compare(*sys.argv[2:5])
