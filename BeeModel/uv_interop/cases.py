"""`make OUT` writes meshes with seams and ways to lay them flat, for both versions; `compare IN RATTLE BLOOD` compares what they
made; `large OUT` writes a few with many faces, and `times RATTLE BLOOD` tells how long those took."""
import importlib.util, math, os, random, sys
spec = importlib.util.spec_from_file_location("shapes", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../modify_interop/cases.py"))
of = importlib.util.module_from_spec(spec)
sys.dont_write_bytecode = True
spec.loader.exec_module(of)
bits, value = of.bits, of.value

def words(shape, seams, on, long, how, axis, most, wide, gap, even, turn):
    points, faces = shape
    w = [len(points)] + [bits(c) for p in points for c in p] + [len(faces)]
    for f in faces: w += [len(f)] + f
    w += [len(seams)] + [p for s in seams for p in s] + [int(f) for f in on] + [bits(v) for v in long]
    return w + [how, axis, bits(most), bits(wide), bits(gap), int(even), int(turn)]
def cases(rnd):
    for _ in range(3):
        for _, shape in of.shapes(rnd):
            edges, n = of.edges_of(shape[1]), len(shape[1])
            for share in (0.0, 0.05, 0.2, 0.5, 0.8):
                seams = [e for e in edges if rnd.random() < share]
                on = [True] * n if rnd.random() < 0.7 else [rnd.random() < 0.8 for _ in range(n)]
                long = (1, 1, 1) if rnd.random() < 0.5 else [rnd.uniform(0.3, 3) for _ in range(3)]
                for how in range(6):
                    yield words(shape, seams, on, long, how, rnd.randrange(3), rnd.uniform(20, 89), rnd.choice((1.0, 1.0, 2.0, 0.7)), rnd.choice((0.0, 0.005, 0.03)), rnd.random() < 0.8, rnd.random() < 0.8)
def large():
    n, k = 240, 120
    ring = of.torus(n, k)
    seams = [(j, (j + 1) % k) for j in range(k)] + [(i * k, (i + 1) % n * k) for i in range(n)]
    ball = of.ball(200, 100)
    middle = [(1 + 49 * 200 + j, 1 + 49 * 200 + (j + 1) % 200) for j in range(200)]
    hills = of.grid(150, 150, 0.01, random.Random(1))
    for shape, cut in ((ring, seams), (ball, middle), (hills, [])):
        for how in (0, 1, 2): yield words(shape, cut, [True] * len(shape[1]), (1, 1, 1), how, 2, 66.0, 1.0, 0.005, True, True)

def read(line):
    numbers, _, times = line.partition("#")
    return [int(w) for w in numbers.split()], [int(w) for w in times.split()]
def compare(cases, one, two):
    same = close = other = 0
    worst = 0.0
    bad = []
    for nth, (case, a, b) in enumerate(zip(open(cases), open(one), open(two), strict=True)):
        if a.split("#")[0].split() == b.split("#")[0].split():
            same += 1
            continue
        w = [int(v) for v in case.split()]
        at = 1 + 3 * w[0]
        faces, at = w[at], at + 1
        corners = 0
        for _ in range(faces): corners, at = corners + w[at], at + 1 + w[at]
        (p, _), (q, _) = read(a), read(b)
        head, end = 3 + faces, 3 + faces + 4 * corners
        why = ""
        if len(p) != len(q) or p[:head] != q[:head]: why = "other islands"
        else:
            # What is laid out is as large as the mesh is; what is packed is at most 1.
            x, y = ([value(v) for v in l[head:head + 2 * corners]] for l in (p, q))
            size = max(1.0, max(map(abs, x)))
            off = max(abs(i - j) for i, j in zip(x, y)) / size
            m, k = ([value(v) for v in l[end + 2:end + 6]] for l in (p, q))
            packed = max(abs(value(i) - value(j)) for i, j in zip(p[head + 2 * corners:end], q[head + 2 * corners:end]))
            better = k[0] < m[0] + 0.1 and k[1] < m[1] + 0.01 and k[2] > m[2] - 0.03 and k[3] < m[3] + 0.02
            # Another turn of an island, or another order of two of one size, is as good.
            if off < 1e-3 and packed < 1e-3: worst = max(worst, off, packed)
            elif better: other += 1
            else: why = f"places off by {off:.3g}, {packed:.3g}; {m} and {k}"
        if why: bad.append(f"  case {nth} (way {w[-7]}): {why}")
        else: close += 1
    print(f"{same} the same to the last bit, {close - other} off by {worst:.2g} at most, {other} laid otherwise but as good, {len(bad)} not")
    if bad: sys.exit("\n".join(bad[:30]))
def times(one, two):
    names = [f"{s} {h}" for s in ("ring of 28,800", "ball of 20,000", "hills of 22,500") for h in ("even", "angles", "patches")]
    for name, a, b in zip(names, open(one), open(two), strict=True):
        (p, s), (q, t) = read(a), read(b)
        print(f"{name:24} {s[0] / 1000:8.0f} ms and {s[1] / 1000:.0f} to pack by rustc, {t[0] / 1000:8.0f} ms and {t[1] / 1000:.0f} by Blood; {p[0]} and {q[0]} islands, angles off by {value(p[-4]):.2f} and {value(q[-4]):.2f} degrees")
def write(path, l): open(path, "w").write("".join(" ".join(map(str, w)) + "\n" for w in l))
if sys.argv[1] == "make": write(sys.argv[2], cases(random.Random(5)))
elif sys.argv[1] == "large": write(sys.argv[2], large())
elif sys.argv[1] == "times": times(*sys.argv[2:])
else: compare(*sys.argv[2:])
