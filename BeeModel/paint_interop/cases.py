"""`make N OUT` writes strokes for both versions; `compare CASES RATTLE BLOOD` compares the pictures after them."""
import random, struct, sys
SIZE = 512 * 512 * 4
PLACES = ((0.2, 0.3, 1.0), (2.3, 0.0, 0.8), (-2.1, 0.0, 1.0))

def make(n, path):
    rnd = random.Random(7)
    with open(path, "w") as out:
        for i in range(n):
            thing, how = i % 3, rnd.choice((0, 0, 0, 0, 0, 1, 1, 2))
            w, h = rnd.randrange(200, 900), rnd.randrange(200, 700)
            v = [thing, how, int(rnd.random() < 0.35)] + [rnd.randrange(256) for _ in range(3)]
            v += [rnd.choice((1.5, 6, 20, 60, 150)) * rnd.uniform(0.7, 1.3), rnd.choice((1, 1, 0.5, 0.1, 0)), rnd.choice((0, 0.5, 0.9, 1))]
            v += [rnd.uniform(-180, 180), rnd.uniform(-80, 80), rnd.uniform(1.8, 12)] + [c + rnd.uniform(-0.5, 0.5) for c in PLACES[thing]]
            v += [int(rnd.random() < 0.25), w, h]
            if how == 1: w = h = 512
            x, y = rnd.uniform(0.2, 0.8) * w, rnd.uniform(0.2, 0.8) * h
            for _ in range(rnd.randrange(1, 9)):
                v += [x, y]
                x += rnd.gauss(0, w / 10); y += rnd.gauss(0, h / 10)
            out.write(" ".join(str(struct.unpack("<I", struct.pack("<f", c))[0]) for c in v) + "\n")

def compare(cases, one, two):
    lines = open(cases).read().splitlines()
    same = 0
    worst = []
    with open(one, "rb") as f, open(two, "rb") as g:
        for i in range(len(lines)):
            a, b = f.read(SIZE), g.read(SIZE)
            assert len(a) == len(b) == SIZE, f"stroke {i} is missing"
            if a == b: same += 1; continue
            off = [abs(p - q) for p, q in zip(a, b) if p != q]
            worst.append((sum(o > 2 for o in off), max(off), len(off), i))
        assert not f.read(1) and not g.read(1)
    worst.sort(reverse=True)
    far = [w for w in worst if w[0] > 480]
    print(f"{len(lines)} strokes: {same} the same, {len(worst) - len(far)} but for at most 480 of a million bytes that are more than 2 of 255 off, {len(far)} others")
    for w in worst[:5]: print("  %d bytes more than 2 off, at most %d; %d in all, in stroke %d" % w)
    if far: sys.exit(1)
if sys.argv[1] == "make": make(int(sys.argv[2]), sys.argv[3])
else: compare(*sys.argv[2:5])
