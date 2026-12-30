"""`make OUT` writes meshes with stacks of modifiers for both versions; `compare IN RATTLE BLOOD` compares what they made."""
import math, random, struct, sys

def bits(v): return struct.unpack("<I", struct.pack("<f", v))[0]
def value(b): return struct.unpack("<f", struct.pack("<I", b))[0]

def box(sx=1.0, sy=1.0, sz=1.0):
    p = [(x * sx, y * sy, z * sz) for z in (-1, 1) for y in (-1, 1) for x in (-1, 1)]
    return p, [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
def grid(n, m, high=0.0, rnd=None):
    p = [(x / n * 2 - 1, y / m * 2 - 1, rnd.uniform(-high, high) if rnd else 0.0) for y in range(m + 1) for x in range(n + 1)]
    return p, [[y * (n + 1) + x, y * (n + 1) + x + 1, (y + 1) * (n + 1) + x + 1, (y + 1) * (n + 1) + x] for y in range(m) for x in range(n)]
def torus(n, k, a=1.0, b=0.35):
    p = [((a + b * math.cos(v)) * math.cos(u), (a + b * math.cos(v)) * math.sin(u), b * math.sin(v)) for u in (math.tau * i / n for i in range(n)) for v in (math.tau * j / k for j in range(k))]
    return p, [[i * k + j, (i + 1) % n * k + j, (i + 1) % n * k + (j + 1) % k, i * k + (j + 1) % k] for i in range(n) for j in range(k)]
def ball(n, r):
    p = [(0.0, 0.0, 1.0)] + [(math.sin(math.pi * i / r) * math.cos(math.tau * j / n), math.sin(math.pi * i / r) * math.sin(math.tau * j / n), math.cos(math.pi * i / r)) for i in range(1, r) for j in range(n)] + [(0.0, 0.0, -1.0)]
    last = len(p) - 1
    f = [[0, 1 + j, 1 + (j + 1) % n] for j in range(n)]
    f += [[1 + (i - 1) * n + j, 1 + i * n + j, 1 + i * n + (j + 1) % n, 1 + (i - 1) * n + (j + 1) % n] for i in range(1, r - 1) for j in range(n)]
    return p, f + [[last, 1 + (r - 2) * n + (j + 1) % n, 1 + (r - 2) * n + j] for j in range(n)]
def prism(outline, high=1.0):
    n = len(outline)
    p = [(x, y, 0.0) for x, y in outline] + [(x, y, high) for x, y in outline]
    return p, [list(range(n))[::-1], [n + i for i in range(n)]] + [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
def shaken(m, by, rnd): return [tuple(c + rnd.uniform(-by, by) for c in p) for p in m[0]], m[1]
def without(m, share, rnd):
    f = [c for c in m[1] if rnd.random() > share]
    return m[0], f or m[1][:1]
def both(a, b, by=(0.0, 0.0, 0.0)):
    n = len(a[0])
    return a[0] + [tuple(c + d for c, d in zip(p, by)) for p in b[0]], a[1] + [[n + i for i in f] for f in b[1]]

def shapes(rnd):
    ell = prism([(0, 0), (2, 0), (2, 1), (1, 1), (1, 2), (0, 2)])
    star = prism([((1.0 if i % 2 else 0.45) * math.cos(math.tau * i / 14), (1.0 if i % 2 else 0.45) * math.sin(math.tau * i / 14)) for i in range(14)], 0.4)
    yield "cube", box()
    yield "slab", box(1.5, 1.0, 0.1)
    yield "shaken cube", shaken(box(), 0.3, rnd)
    yield "moved cube", ([(x + 1.0, y, z) for x, y, z in box()[0]], box()[1])
    yield "plane", grid(1, 1)
    yield "sheet", grid(5, 4)
    yield "hills", grid(7, 6, 0.15, rnd)
    yield "torus", torus(12, 8)
    yield "torus with holes", without(torus(12, 8), 0.2, rnd)
    yield "ball", ball(12, 7)
    yield "shaken ball", shaken(ball(10, 6), 0.05, rnd)
    yield "ball with holes", without(ball(12, 7), 0.25, rnd)
    yield "ell", ell
    yield "star", star
    yield "shaken star", shaken(star, 0.03, rnd)
    yield "two", both(box(), ball(8, 5), (0.7, 0.4, 0.2))
    yield "fan", ([(0, 0, 0), (0, 0, 1), (1, 0, 0), (1, 0, 1), (-1, 0.5, 0), (-1, 0.5, 1), (-0.5, -1, 0), (-0.5, -1, 1)], [[0, 2, 3, 1], [0, 4, 5, 1], [0, 6, 7, 1]])
    yield "loose cube", (box()[0] + [(3.0, 3.0, 3.0)], box()[1])

def stacks(rnd):
    u = rnd.uniform
    one = [
        (0, [1, 0, 0, 0.001]), (0, [1, 1, 0, 0.3]), (0, [1, 1, 1, 0.0]), (0, [0, 0, 1, u(0, 0.5)]),
        (1, [2, 1, 0, 0, 0, 0, 0, 0]), (1, [3, 1, 0, 0, 0, 0, 0, 0.01]), (1, [4, u(-1, 1), u(-1, 1), u(-1, 1), u(-1, 1), u(-1, 1), u(-1, 1), u(0, 0.2)]), (1, [3, 0, 0, 1, 0, 0, 0, 0.001]),
        (2, [0.1, -1, 1]), (2, [0.1, 1, 0]), (2, [u(-0.3, 0.3), u(-1, 1), 1]), (2, [0.8, 0, 1]),
        (3, [1, 0, 1]), (3, [2, 0, 1]), (3, [2, 1, 1]), (3, [3, 0, 0]),
        (4, [0.1, 1, 30]), (4, [0.1, 3, 30]), (4, [u(0, 0.5), 2, u(0, 90)]), (4, [5.0, 4, 10]),
        (6, [0.5]), (6, [0.2]), (6, [u(0, 1)]), (6, [0.0]),
        (7, [0.2, 1]), (7, [0.13, 0]), (7, [u(0.08, 0.5), 1]), (7, [20.0, 1]),
        (9, [30]), (9, [u(0, 180)]),
    ]
    for m in one: yield [m]
    small = [m for m in one if m[0] not in (3, 7) and not (m[0] == 0 and sum(m[1][:3]) > 1)]
    for _ in range(12): yield rnd.sample(small, 2) + ([(3, [1, 0, 1])] if rnd.random() < 0.3 else [])

def make(to):
    rnd = random.Random(7)
    with open(to, "w") as out:
        for turn in range(4):
            for name, (points, faces) in shapes(rnd):
                edges = sorted({(min(a, b), max(a, b)) for f in faces for a, b in zip(f, f[1:] + f[:1])})
                flat = [i for i in range(len(faces)) if rnd.random() < 0.2] if turn % 2 else []
                marks = [(a, b, rnd.choice([0, 1, 1]), rnd.choice([0.0, 1.0, rnd.random()])) for a, b in edges if rnd.random() < 0.3] if turn else []
                if turn == 3: points = [tuple(c * 40 + 900 for c in p) for p in points]
                for stack in stacks(rnd):
                    if turn == 3: stack = [(k, [v[0] * 40] + v[1:]) if k in (2, 4, 7) else (k, v) for k, v in stack]
                    w = [len(points)] + [bits(c) for p in points for c in p] + [len(faces)]
                    for f in faces: w += [len(f)] + f
                    w += [len(flat)] + flat + [len(marks)]
                    for a, b, how, crease in marks: w += [a, b, how, bits(crease)]
                    w += [len(stack)]
                    for kind, v in stack: w += [kind, len(v)] + [bits(x) for x in v]
                    out.write(" ".join(map(str, w)) + "\n")

def read(line):
    words, _, said = line.partition("#")
    w = list(map(int, words.split())); at = 1 + w[0] * 3
    points = [value(b) for b in w[1:at]]
    return points, w[at:], said.strip()
NAMES = {0: "Mirror", 1: "Array", 2: "Solidify", 3: "Subdivision", 4: "Bevel", 6: "Decimate", 7: "Remesh", 9: "Smooth by angle"}
def stack_of(line):
    w = list(map(int, line.split())); at = 1 + w[0] * 3; n = w[at]; at += 1
    for _ in range(n): at += w[at] + 1
    at += w[at] + 1; at += w[at] * 4 + 1; out = []; n = w[at]; at += 1
    for _ in range(n): out.append((NAMES[w[at]], [round(value(b), 4) for b in w[at + 2:at + 2 + w[at + 1]]])); at += 2 + w[at + 1]
    return out
def compare(given, one, two):
    given, one, two = (open(p).read().splitlines() for p in (given, one, two))
    if not len(given) == len(one) == len(two): sys.exit("not the same number of lines: %d %d %d" % (len(given), len(one), len(two)))
    same = near = 0; far = 0.0; bad = []
    for i, (g, a, b) in enumerate(zip(given, one, two)):
        if a.split() == b.split(): same += 1; continue
        try: (p, f, s), (q, h, t) = read(a), read(b)
        except ValueError: bad.append((i, "not to be read")); continue
        if f != h or s != t or len(p) != len(q): bad.append((i, "points %d %d, words %d %d, %r %r" % (len(p) // 3, len(q) // 3, len(f), len(h), s, t))); continue
        size = max([1.0] + [abs(v) for v in p]); off = max(abs(x - y) for x, y in zip(p, q)) / size if p else 0.0
        if off <= 1.0e-5: near += 1; far = max(far, off)
        else: bad.append((i, "a point is off by %g" % off))
    print("%d the same to the last bit, %d as good as (off by %.1e at most), %d not" % (same, near, far, len(bad)))
    for i, w in bad[:30]: print("  %d %s: %s" % (i, stack_of(given[i]), w))
    if bad: sys.exit(1)
if __name__ == "__main__": make(sys.argv[2]) if sys.argv[1] == "make" else compare(*sys.argv[2:5])
