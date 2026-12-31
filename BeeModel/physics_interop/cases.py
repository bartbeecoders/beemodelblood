#!/usr/bin/env python3
"""Worlds for tools/test_physics.sh: `make DIR` writes them, each a file of whole numbers; `compare DIR` says whether both
programs let them fall alike. Numbers with a point are written as the bits of 32-bit floats, so that both read the same."""
import math, pathlib, random, struct, sys

def f(x): return struct.unpack("<I", struct.pack("<f", x))[0]
def fs(l): return [f(x) for x in l]

class World:
    def __init__(self, name, frames, gravity=(0, 0, -9.81)):
        self.name, self.frames, self.gravity = name, frames, gravity
        self.things, self.joints, self.shoves, self.carried, self.led = [], [], [], [], []
        self.glued = []
        self.sheets, self.hangs, self.fields, self.grown, self.sprays, self.taps = [], [], [], [], [], []
    def add(self, at, form, still=False, mass=1.0, friction=0.5, bounce=0.0, drag=0.04, spin_drag=0.1):
        self.things.append([int(still)] + fs([*at, mass, friction, bounce, drag, spin_drag]) + form)
        return len(self.things) - 1
    def glue(self, at, pieces, holds, still=False, mass=40.0, burst=None, friction=0.5):
        """`pieces`: where each is and its forms. All things have to be there already; the number of the whole, those of its pieces come next."""
        n = len(self.things) + sum(g[0] for g in self.glued)
        self.glued.append((1 + len(pieces), [int(still)] + fs([*at, mass, friction, 0, 0.04, 0.1]) + many() + [f(holds), 0 if burst is None else burst + 1, len(pieces)] + [w for p, l in pieces for w in fs(p) + [len(l)] + [x for k in l for x in k]]))
        return n
    def join(self, hold, who, on, at, axes=(1, 0, 0, 0, 1, 0, 0, 0, 1), to=(0, 0, 0), length=1.0, ends=None, speed=0.0, force=0.0, breaks=0.0, meet=False, stiff=0.0, damp=0.0):
        self.joints.append([hold, who, 0 if on is None else on + 1] + fs([stiff, damp, *at, *axes, *to, length]) + [int(ends is not None)] + fs([*(ends or (0, 0)), speed, force, breaks]) + [int(meet)])
    def shove(self, i, v, w=(0, 0, 0)): self.shoves.append([i] + fs([*v, *w]))
    def carry(self, i, until, on=None): self.carried.append([i, until, 0 if on is None else on + 1])
    def lead(self, i, places): self.led.append([i] + [w for p in places for w in fs(p)])
    def drape(self, p, faces, mass=0.3, stretch=0.01, fold=0.03, air=1.0, friction=0.5, thick=0.01, meets=True):
        self.sheets.append([0] + net(p, faces) + fs([mass, stretch, fold, air, friction, thick]) + [int(meets)])
        return len(self.sheets) - 1
    def jelly(self, p, faces, axes=(1, 0, 0, 0, 1, 0, 0, 0, 1), mass=5.0, firm=0.5, damp=0.3, friction=0.5, thick=0.01, cells=5):
        self.sheets.append([1] + net(p, faces) + fs([*axes, mass, firm, damp, friction, thick]) + [cells])
        return len(self.sheets) - 1
    def hang(self, sheet, points, body): self.hangs.append([sheet, body, len(points), *points])
    def blow(self, l):
        """Of each frame, what blows and pulls: always as many."""
        self.fields = [len(l[0])] + [w for k in l for x in k for w in x]
    def grow(self, i, scales): self.grown.append([i] + [w for k in scales for w in fs((k[0], 0, 0, 0, k[1], 0, 0, 0, k[2]))])
    def spray(self, tris, places, count=200, first=0.0, last=4.0, life=2.0, speed=3.0, spread=0.3, size=0.05, vary=0.5, weight=1.0, air=0.0, meets=0, bounce=0.4, spin=1.0, round=0.5, seed=1, own=None, closed=False, on=None):
        """`places`: how it lies at the start and after each frame, or once for all of them: its axes, and where it is."""
        places = places if isinstance(places, list) else [places] * (self.frames + 1)
        self.sprays.append([len(tris)] + [w for t in tris for p in t for w in fs(p)] + [count] + fs([first, last, life, speed, spread, size, vary, weight, air]) + [meets] + fs([bounce, spin, round]) + [seed, 0 if own is None else own + 1, int(closed), 0 if on is None else on + 1] + [w for p in places for w in fs(p)])
    def liquid(self, tris, places, size, pours=None, part=0, thick=0.001, seed=1):
        """`pours`: from when, to when and how fast; or it is full at the start."""
        places = places if isinstance(places, list) else [places] * (self.frames + 1)
        self.taps.append([len(tris)] + [w for t in tris for p in t for w in fs(p)] + [int(pours is not None)] + fs(pours or (0, 0, 0)) + [part] + fs([thick]) + [seed] + fs([size]) + [w for p in places for w in fs(p)])
    def words(self):
        out = [self.frames] + fs(self.gravity)
        for l in (self.things, [g[1] for g in self.glued], self.joints, self.shoves, self.carried, self.led):
            out.append(len(l))
            for k in l: out += k
        for l in (self.sheets, self.hangs):
            out.append(len(l))
            for k in l: out += k
        out += self.fields or [0]
        out.append(len(self.grown))
        for k in self.grown: out += k
        out.append(len(self.sprays))
        for k in self.sprays: out += k
        out.append(len(self.taps))
        for k in self.taps: out += k
        return out

WIND, WHIRL, FORCE = range(3)
def field(kind, at=(0, 0, 0), way=(1, 0, 0), strength=5.0, gusts=0.0, grain=1.0, reach=0.0, width=0.0, inward=0.0, lift=0.0, falls=0.0, on=None):
    return [kind] + fs([*at, *way, strength, gusts, grain, reach, width, inward, lift, falls]) + [0 if on is None else on + 1]
def net(p, faces):
    starts, corners = [0], []
    for k in faces: corners += k; starts.append(len(corners))
    return [len(p)] + fs([x for q in p for x in q]) + [len(starts)] + starts + [len(corners)] + corners
def linen(n, m, a, b, at=(0, 0, 0), up=False):
    """A cloth of n by m faces of four corners, a by b large."""
    p = [((i / n - 0.5) * a, (k / m - 0.5) * b) for k in range(m + 1) for i in range(n + 1)]
    p = [(at[0] + x, at[1], at[2] + y) if up else (at[0] + x, at[1] + y, at[2]) for x, y in p]
    return p, [[k * (n + 1) + i, k * (n + 1) + i + 1, (k + 1) * (n + 1) + i + 1, (k + 1) * (n + 1) + i] for k in range(m) for i in range(n)]
def globe(r, n, m, at=(0, 0, 0)):
    p = [(at[0], at[1], at[2] - r)] + [(at[0] + r * math.sin(k * math.pi / m) * math.cos(i * math.tau / n), at[1] + r * math.sin(k * math.pi / m) * math.sin(i * math.tau / n), at[2] - r * math.cos(k * math.pi / m)) for k in range(1, m) for i in range(n)] + [(at[0], at[1], at[2] + r)]
    q = lambda k, i: 1 + (k - 1) * n + i % n
    f = [[0, q(1, i + 1), q(1, i)] for i in range(n)] + [[len(p) - 1, q(m - 1, i), q(m - 1, i + 1)] for i in range(n)]
    return p, f + [[q(k, i), q(k, i + 1), q(k + 1, i + 1), q(k + 1, i)] for k in range(1, m - 1) for i in range(n)]
def chest(x, y, z, at=(0, 0, 0)):
    return by(corners(x, y, z), at), [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]

def ball(r, mid=(0, 0, 0)): return [0] + fs([*mid, r])
def hull(points): return [1, len(points)] + fs([x for p in points for x in p])
def ground(points, corners): return [2, len(points)] + fs([x for p in points for x in p]) + [len(corners)] + corners
def pieces(points, corners, many, near): return [4, len(points)] + fs([x for p in points for x in p]) + [len(corners)] + corners + [many, f(near)]
def many(*forms): return [3, len(forms)] + [w for k in forms for w in k]
def corners(x, y, z): return [(sx * x / 2, sy * y / 2, sz * z / 2) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
def block(x, y, z): return hull(corners(x, y, z))
def by(points, d): return [tuple(a + b for a, b in zip(p, d)) for p in points]
def cylinder(r, h, n): return [(math.cos(i * math.tau / n) * r, math.sin(i * math.tau / n) * r, s * h / 2) for i in range(n) for s in (-1, 1)]
def cone(r, h, n): return [(math.cos(i * math.tau / n) * r, math.sin(i * math.tau / n) * r, -h / 2) for i in range(n)] + [(0, 0, h / 2)]
def quat(axis, a): s = math.sin(a / 2); return (axis[0] * s, axis[1] * s, axis[2] * s, math.cos(a / 2))
def matrix(q):
    x, y, z, w = q
    return ((1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)), (2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)), (2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)))
def turned(points, q): m = matrix(q); return [tuple(sum(r[i] * p[i] for i in range(3)) for r in m) for p in points]
def any_turn(r):
    q = [r.gauss(0, 1) for _ in range(4)]; n = math.sqrt(sum(x * x for x in q))
    return tuple(x / n for x in q)
def mesh(n, wide, high=lambda x, y: 0.0):
    p = []
    for y in range(n + 1):
        for x in range(n + 1):
            a, b = (x / n - 0.5) * wide, (y / n - 0.5) * wide
            p.append((a, b, high(a, b)))
    c = []
    for y in range(n):
        for x in range(n):
            a = y * (n + 1) + x
            c += [a, a + 1, a + n + 2, a, a + n + 2, a + n + 1]
    return ground(p, c)
def toy(i, r, size):
    u = lambda a, b: r.uniform(a, b) * size
    q = any_turn(r)
    k = i % 6
    if k == 0: return ball(u(0.25, 0.5))
    if k == 1: return hull(turned(corners(u(0.4, 1), u(0.4, 1), u(0.4, 1)), q))
    if k == 2: return hull([(u(-0.5, 0.5), u(-0.5, 0.5), u(-0.5, 0.5)) for _ in range(24)])
    if k == 3: return hull(turned(cylinder(size * 0.35, size * 0.7, 12), q))
    if k == 4: return hull(turned(cone(size * 0.45, size * 0.9, 12), q))
    # A table: what has parts.
    legs = [turned(by(corners(size * 0.12, size * 0.12, size * 0.5), (x * size, y * size, -size * 0.3)), q) for x in (-0.4, 0.4) for y in (-0.4, 0.4)]
    return many(hull(turned(corners(size, size, size * 0.12), q)), *[hull(l) for l in legs])

def heap(n, frames):
    w = World(f"heap {n}", frames)
    w.add((0, 0, 0), mesh(1, 100), still=True)
    for i in range(n): w.add((i % 10 * 1.1 + i // 100 * 0.07, i // 10 % 10 * 1.1, i // 100 * 1.1 + 1), ball(0.5) if i % 4 == 0 else block(1, 1, 1))
    return w
def pen(n, frames):
    w, r = World(f"pen {n}", frames), random.Random(5)
    w.add((0, 0, 0), mesh(20, 40), still=True)
    for x, y in ((6.5, 0), (-6.5, 0), (0, 6.5), (0, -6.5)): w.add((x, y, 3), block(1, 14, 6) if x else block(14, 1, 6), still=True)
    for i in range(n):
        c, l = i % 36, i // 36
        w.add((c % 6 * 1.7 - 4.25 + r.uniform(-0.2, 0.2), c // 6 * 1.7 - 4.25 + r.uniform(-0.2, 0.2), 1 + l * 1.1 + r.uniform(0, 0.2)), toy(i, r, 1.0), bounce=0.6 if i % 9 == 0 else 0.0, mass=30.0 if i % 40 == 7 else 1.0)
    return w
def wall(frames):
    w = World("wall", frames)
    w.add((0, 0, 0), mesh(1, 80), still=True, friction=0.7, bounce=0.6)
    for row in range(12):
        for c in range(16): w.add((3, c - 8 + (0.3 if row % 2 else 0), 0.245 + row * 0.485), block(0.5, 0.96, 0.48), friction=0.8)
    for k in range(3):
        y = (k - 1) * 4.8 - 0.35
        w.add((-4.2, y, 1.45), hull(turned(corners(7, 2.2, 0.2), quat((0, 1, 0), math.radians(24)))), still=True, friction=0.6)
        w.add((-6.6, y, 3.5 + k * 0.4), ball(0.65), mass=25.0)
    return w
def dominoes(n, frames):
    w, a = World("dominoes", frames), 0.0
    w.add((0, 0, 0), mesh(1, 120), still=True, friction=0.7)
    for _ in range(n):
        r = 4 + 0.16 * a
        w.add((r * math.cos(a), r * math.sin(a), 0.45), hull(turned(corners(0.12, 0.5, 0.9), quat((0, 0, 1), a + math.pi / 2))), friction=0.6)
        a += 0.5 / r
    w.shove(w.add((4, -1, 0.9), ball(0.2), mass=2.0), (0, 4, 0))
    return w
def hill(x, y): return 4.0 if abs(x) > 14 or abs(y) > 14 else 0.3 * max(y, 0) + 0.012 * x * x + 0.06 * math.sin(1.3 * x) * math.cos(1.1 * y)
def slope(n, frames):
    w, r = World("slope", frames), random.Random(11)
    w.add((0, 0, 0), mesh(60, 30, hill), still=True)
    for i in range(n):
        c, l = i % 126, i // 126
        x, y = c % 14 * 1.1 - 7.15, c // 14 + 4.5
        w.add((x, y, hill(x, y) + 1 + l), toy(i, r, 0.8))
    return w
def bowl(n, frames):
    w, r = World("bowl", frames), random.Random(23)
    w.add((0, 0, 0), mesh(48, 16, lambda x, y: min(0.12 * (x * x + y * y), 4)), still=True)
    for i in range(n):
        c, l = i % 25, i // 25
        w.add((c % 5 - 2 + r.uniform(0, 0.2), c // 5 - 2 + r.uniform(0, 0.2), 3 + l), toy(i, r, 0.7))
    return w
def pyramid(base, frames):
    w = World("pyramid", frames)
    w.add((0, 0, 0), mesh(1, 120), still=True)
    for row in range(base):
        for i in range(base - row): w.add(((i - (base - row) / 2) * 1.02, 0, 0.5 + row), block(1, 1, 1))
    w.shove(w.add((-0.5, -30, 1), ball(1), mass=30.0, drag=0.0), (0, 10, 0), (-10, 0, 0))
    return w
LYING = (0, 0, 1, 1, 0, 0, 0, 1, 0)
FIXED, POINT, HINGE, SLIDER, SPRING, ROPE = range(6)
def links(frames):
    w = World("links", frames)
    w.add((0, 0, 0), mesh(1, 60), still=True)
    for c in range(3):
        y = c * 1.5
        l = [w.add((i * 0.5, y, 3), block(0.45, 0.2, 0.1)) for i in range(20)]
        for i in range(20): w.join(HINGE, l[i], None if i == 0 else l[i - 1], (i * 0.5 - 0.25, y, 3), LYING, breaks=300.0 if c == 2 else 0.0)
        if c != 1: w.join(HINGE, l[19], None, (9.75, y, 3), LYING)
        for k in range(6): w.add((1 + k * 1.4, y, 4 + k * 0.5), ball(0.2) if k % 2 == 0 else block(0.3, 0.3, 0.3), mass=8.0 if c == 2 else 1.0)
    l = [w.add((-3, 0, 6.75 - 0.5 * i), block(0.1, 0.1, 0.45)) for i in range(10)]
    for i in range(10): w.join(POINT, l[i], None if i == 0 else l[i - 1], (-3, 0, 7 - 0.5 * i))
    b = w.add((-3, 0, 1.5), ball(0.5), mass=20.0)
    w.join(POINT, b, l[9], (-3, 0, 2))
    w.shove(b, (3, 0, 0))
    return w
def joints(frames):
    w, r = World("joints", frames), random.Random(31)
    w.add((0, 0, 0), mesh(4, 60), still=True)
    for n in range(24):
        x, y = n % 6 * 3.0, n // 6 * 4.0
        a = w.add((x, y, 3), block(0.6, 0.6, 0.6), still=n % 4 == 0, mass=r.uniform(0.5, 3))
        b = w.add((x + 1, y, 3), toy(n, r, 0.8), mass=r.uniform(0.5, 3))
        q = matrix(any_turn(r)); axes = [q[j][i] for i in range(3) for j in range(3)]
        kind = n % 6
        on = None if n % 5 == 0 else a
        if kind == HINGE: w.join(HINGE, b, on, (x + 0.5, y, 3), axes, ends=(-0.7, 0.9) if n % 4 < 2 else None, speed=r.uniform(-4, 4), force=6.0 if n % 3 == 2 else 0.0, meet=n % 2 == 0)
        elif kind == SLIDER: w.join(SLIDER, b, on, (x + 0.5, y, 3), axes, ends=(-0.5, 0.7) if n % 4 < 2 else None, speed=1.5, force=25.0 if n % 2 else 0.0)
        elif kind == SPRING: w.join(SPRING, b, on, (x, y, 3), axes, to=(x + 1, y, 3), length=0.7, stiff=60.0, damp=1.5)
        elif kind == ROPE: w.join(ROPE, b, on, (x, y, 3), axes, to=(x + 1.2, y, 3.1), length=1.3)
        else: w.join(kind, b, on, (x + 0.5, y, 3), axes, breaks=30.0 if n % 2 else 0.0)
    return w
def led(frames):
    """A lift, a turning arm, and things that are carried by the lift until they are let go."""
    w, r = World("led", frames), random.Random(3)
    w.add((0, 0, 0), mesh(6, 40), still=True, friction=0.8)
    lift = w.add((0, 0, 0.5), block(4, 4, 0.4), still=True, friction=1.0)
    arm = w.add((6, 0, 0.8), block(5, 0.4, 0.6), still=True)
    for i in range(30): w.add((r.uniform(-1.5, 1.5), r.uniform(-1.5, 1.5), 1.2 + i * 0.6), toy(i, r, 0.6), friction=0.9)
    for i in range(12): w.add((4 + i % 4 * 1.2, -2 + i // 4 * 2.0 + 0.7, 0.6), toy(i, r, 0.7))
    c = w.add((0, 5, 4), toy(3, r, 0.8))
    w.carry(c, frames // 3)
    places = [((k + 1) / 24 if k < frames // 2 else frames / 48, 0, 0.5 + 0.5 * math.sin(k / 20), 0, 0, 0, 1) for k in range(frames)]
    w.lead(lift, places)
    w.lead(arm, [(6, 0, 0.8, *quat((0, 0, 1), (k + 1) * 0.06)) for k in range(frames)])
    w.lead(c, [(0, 5 - (k + 1) * 0.02, 4, *quat((1, 0, 0), (k + 1) * 0.03)) for k in range(frames)])
    return w
def thin(frames):
    w, r = World("thin", frames), random.Random(17)
    w.add((0, 0, 0), mesh(20, 40, lambda x, y: 0.2 * math.sin(x) * math.sin(y)), still=True)
    sizes = ((0.02, 0.02, 0.3), (0.02, 0.1, 1.0), (0.03, 0.03, 0.003), (0.01, 0.2, 0.2))
    for i in range(200):
        k = w.add((i % 10 * 3 - 14, i // 10 * 1.5 - 14, 1.5), ball(0.01) if i % 5 == 4 else hull(turned(corners(*sizes[i % 5]), any_turn(r))))
        w.shove(k, (r.uniform(-5, 5), r.uniform(-5, 5), -r.uniform(5, 40)), (r.uniform(-9, 9), r.uniform(-9, 9), r.uniform(-9, 9)))
    return w
def spread(frames):
    """Very large and very small things, and few of many: whatever finds the pairs has to change its way."""
    w, r = World("spread", frames), random.Random(41)
    w.add((0, 0, 0), mesh(2, 400), still=True)
    for i in range(40): w.add((r.uniform(-30, 30), r.uniform(-30, 30), 8), block(r.uniform(3, 9), r.uniform(3, 9), r.uniform(2, 6)), mass=500.0)
    for i in range(400): w.add((r.uniform(-20, 20), r.uniform(-20, 20), r.uniform(1, 14)), toy(i, r, 10 ** r.uniform(-1, 0)))
    return w
def lathe(line, n, closed):
    m = len(line)
    p = [(r * math.cos(i / n * math.tau), r * math.sin(i / n * math.tau), z) for i in range(n) for r, z in line]
    c = []
    for i in range(n):
        for k in range(m if closed else m - 1):
            a, b, d, e = i * m + k, (i + 1) % n * m + k, (i + 1) % n * m + (k + 1) % m, i * m + (k + 1) % m
            c += [a, b, d, a, d, e]
    return p, c
def boxes(*l):
    p, c = [], []
    for mid, size in l:
        n = len(p)
        p += by(corners(*size), mid)
        for a in ((0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)): c += [n + a[k] for k in (0, 1, 2, 0, 2, 3)]
    return p, c
def dents(frames):
    """Cups, rings and chairs, that are cut into pieces first; one of them has so many sides that it is made rougher."""
    w, r = World("dents", frames), random.Random(29)
    w.add((0, 0, 0), mesh(4, 40), still=True)
    cup = [(0, 0), (0.4, 0), (0.5, 1), (0.42, 1), (0.32, 0.1), (0, 0.1)]
    ring = [(0.35, -0.08), (0.5, -0.08), (0.5, 0.08), (0.35, 0.08)]
    chair = boxes(((0, 0, 0.05), (0.8, 0.8, 0.1)), *[((x, y, -0.25), (0.1, 0.1, 0.5)) for x in (-0.35, 0.35) for y in (-0.35, 0.35)], ((0, 0.35, 0.45), (0.8, 0.1, 0.7)))
    for i in range(27):
        p, c = [chair, lathe(cup, 1024 if i == 1 else 24, False), lathe(ring, 24, True)][i % 3]
        w.add((i % 3 * 1.2, i // 3 % 3 * 1.2, 1.5 + i // 9 * 1.5), pieces(turned(p, any_turn(r)), c, 32 if i % 2 else 16, 0.03))
    return w

def bricks(wide, high, by): return [((i % wide * 0.5 - wide * 0.25 + 0.25 + by[0], by[1], i // wide * 0.5 + 0.25 + by[2]), [block(0.5, 0.2, 0.5)]) for i in range(wide * high)]
def broken(frames):
    """Walls of bricks: one that a ball goes through, one that something led goes through, some that fall, burst, hang and are carried."""
    w = World("broken", frames)
    w.add((0, 0, 0), mesh(1, 60), still=True)
    balls = [w.add((x, -3, 1.6), ball(0.25), mass=m, drag=0.0) for x, m in ((0.1, 5.0), (-1.4, 0.05), (12, 9.0))]
    lead = w.add((6, -2, 1.5), ball(0.4), still=True)
    w.add((0, 8, 2), block(2.5, 2, 0.1), mass=5.0)
    w.glue((0, 0, 0), bricks(8, 6, (0, 0, 0)), 2.0, still=True)
    w.glue((6, 0, 0), bricks(8, 6, (6, 0, 0)), 2.0, still=True)
    for k in range(4): w.glue((-6, k * 3, 0), bricks(4 + k, 4, (-6, k * 3, 1 + k * 1.3)), 2.0)
    w.glue((0, 8, 2.1), bricks(4, 4, (0, 8, 2.1)), 2.0)
    w.glue((0, 12, 3), bricks(5, 5, (0, 12, 3)), 1e30, burst=9)
    hangs = w.glue((12, 0, 3), bricks(5, 5, (12, 0, 1)), 3.0)
    w.join(POINT, hangs, None, (11, 0, 3.5)); w.join(HINGE, hangs, None, (13, 0, 3.5), LYING, breaks=900.0)
    c = w.glue((12, 6, 0), bricks(4, 4, (12, 6, 2)), 2.0)
    w.carry(c, 20)
    w.lead(c, [(12, 6 + k * 0.02, 0, *quat((0, 1, 0), k * 0.02)) for k in range(frames)])
    w.lead(lead, [(6, -2 + (k + 1) / 6, 1.5, 0, 0, 0, 1) for k in range(frames)])
    for b in balls: w.shove(b, (0, 12, 0))
    return w
def shards(frames):
    """Odd pieces of all sizes, each of one to three forms, that fall on a hill and on each other."""
    w, r = World("shards", frames), random.Random(13)
    w.add((0, 0, 0), mesh(40, 30, hill), still=True)
    for i in range(12): w.add((i % 4 * 2.5 - 4, i // 4 * 3 - 1, 9 + i * 0.3), toy(i, r, 1.0), mass=r.uniform(1, 60))
    for i in range(8):
        x, y, z, l = i % 4 * 2.6 - 4, i // 4 * 3.5, 3.5 + i * 0.4, []
        for k in range(3 * 3 * 4):
            m = [x + (k % 3 - 1) * 0.5, y + (k // 3 % 3 - 1) * 0.5, z + (k // 9) * 0.5]
            odd = lambda s: hull([tuple(c * s + r.uniform(-0.08, 0.08) for c in p) for p in corners(0.5, 0.5, 0.5)])
            l.append((m, [ball(r.uniform(0.15, 0.25))] if k % 11 == 5 else [odd(0.9)] if k % 3 else [odd(0.6), ball(0.15, (0, 0, 0.2)), odd(0.5)]))
        w.glue((x, y, z), l, r.uniform(1.5, 5), mass=r.uniform(5, 200), burst=30 if i == 5 else None)
    return w

def cloth(frames):
    """Cloths that fall over a table and a spike, hang, catch balls, lie on each other, and are held by what is led and grows."""
    w = World("cloth", frames)
    w.add((0, 0, 0), mesh(6, 40), still=True)
    w.add((0, 0, 0.5), block(1, 1, 1), still=True)
    w.add((0, 0, 1.2), ball(0.15), mass=0.4)
    w.drape(*linen(24, 24, 2, 2, (0, 0, 1.5)))
    w.drape(*linen(10, 10, 1.2, 1.2, (0.2, 0.1, 1.8)), mass=0.6, fold=0.1, stretch=0.05)
    w.add((4, 0, 0.6), hull(cone(0.4, 1.2, 8)), still=True)
    w.drape(*linen(14, 14, 1.6, 1.6, (4, 0, 1.6)), fold=0.0)
    # It hangs by two corners, from one that swings and one that grows away.
    a, b = w.add((-1, 4, 3), ball(0.02), still=True), w.add((1, 4, 3), ball(0.02), still=True)
    s = w.drape(*linen(16, 16, 2, 2, (0, 4, 2), up=True), mass=0.2)
    w.hang(s, [16 * 17], a); w.hang(s, [16 * 17 + 16], b)
    w.lead(a, [(-1, 4 + 0.5 * math.sin((k + 1) / 9), 3, 0, 0, 0, 1) for k in range(frames)])
    w.grow(b, [(1 + k / 300, 1, 1 - k / 400) for k in range(frames)])
    # A sheet between four, that things fall on: also what rests, and what is heavy.
    c = [w.add((x, 8 + y, 1.5), ball(0.05), still=True) for x in (-1, 1) for y in (-1, 1)]
    s = w.drape(*linen(20, 20, 2, 2, (0, 8, 1.5)), stretch=0.04, mass=0.5)
    for k, at in zip(c, (0, 20 * 21, 20, 20 * 21 + 20)): w.hang(s, [at], k)
    for i in range(6): w.add((-0.5 + i % 3 * 0.5, 7.7 + i // 3 * 0.6, 2 + i * 0.3), [ball(0.15), block(0.3, 0.3, 0.3), hull(cone(0.15, 0.4, 6))][i % 3], mass=[0.5, 3.0, 0.1][i % 3])
    # One on what falls itself, and one that goes over a table's edge with a thing on it.
    d = w.add((-4, 4, 3), block(0.5, 0.5, 0.1), mass=0.5)
    s = w.drape(*linen(8, 8, 0.8, 0.8, (-4, 4, 3.06)))
    w.hang(s, [4 * 9 + 4], d)
    w.add((-4, 0, 0.5), block(1.5, 1.5, 1), still=True)
    w.add((-4, 0, 1.2), block(0.2, 0.2, 0.2), mass=0.2)
    w.drape(*linen(16, 8, 2.4, 0.8, (-3.4, 0, 1.05)), mass=1.5, friction=0.2)
    # It falls together.
    w.drape(*linen(30, 6, 3, 0.4, (6, 5, 1.8), up=False), fold=0.01)
    w.drape(*linen(6, 30, 0.5, 2.5, (4, 5, 1.6), up=True), fold=0.004)
    return w
def jellies(frames):
    w = World("jellies", frames)
    w.add((0, 0, 0), mesh(8, 40), still=True)
    w.jelly(*chest(1, 1, 1, (0, 0, 1.5)))
    w.jelly(*globe(0.5, 16, 10, (0.2, 0.1, 3)), firm=0.2, mass=2, cells=8)
    q = quat((1, 0, 0), 0.6); m = matrix(q)
    p, f = chest(1.5, 0.5, 0.5)
    w.jelly(by(turned(p, q), (3, 0, 1.5)), f, axes=[m[j][i] for i in range(3) for j in range(3)], firm=0.8, cells=9)
    w.add((0, 0, 4.5), block(0.5, 0.5, 0.5), mass=3.0)
    w.add((3, 0, 2.5), ball(0.2), mass=1.0)
    a = w.add((-3, 0, 3), block(0.2, 0.2, 0.2), still=True)
    s = w.jelly(*chest(0.4, 0.4, 1.6, (-3, 0, 2.2)), firm=0.4, damp=0.8)
    w.hang(s, [4, 5, 6, 7], a)
    w.lead(a, [(-3 + 0.6 * math.sin((k + 1) / 7), 0, 3, *quat((0, 0, 1), k * 0.05)) for k in range(frames)])
    w.jelly(*globe(0.6, 12, 8, (0, 4, 1.2)), firm=0.0, damp=0.05)
    w.drape(*linen(14, 14, 2, 2, (0, 4, 2.2)))
    w.jelly([(x, y, -z) for x, y, z in globe(0.4, 10, 6, (0, -3, -1))[0]], globe(0.4, 10, 6)[1], firm=1.0)
    return w
def windy(frames):
    """Wind, whirls and forces, on all kinds of things: some of them go, some are on what moves."""
    w, r = World("windy", frames), random.Random(19)
    w.add((0, 0, 0), mesh(8, 60), still=True)
    lead = w.add((0, 8, 2), ball(0.3), still=True)
    magnet = w.add((-6, 6, 1), ball(0.4), mass=4.0)
    for i in range(40): w.add((i % 8 * 1.4 - 5, i // 8 * 1.4 - 3, 0.6), toy(i, r, 0.6), mass=r.uniform(0.02, 1))
    for i in range(12): w.add((r.uniform(-8, -4), r.uniform(4, 8), 0.5 + i * 0.4), toy(i, r, 0.4), mass=0.2)
    pole = w.add((0, -8, 2), block(0.1, 0.1, 4), still=True)
    s = w.drape(*linen(24, 12, 1.8, 1, (0.95, -8, 3.4), up=True), mass=0.15, fold=0.02)
    w.hang(s, [k * 25 for k in range(13)], pole)
    w.drape(*linen(10, 10, 1, 1, (3, 0, 2)), mass=0.1)
    w.jelly(*chest(0.6, 0.6, 0.6, (-6, 4, 1)), mass=0.5, firm=0.3, cells=4)
    s = w.jelly(*chest(0.3, 0.3, 1.2, (0, 8, 1.2)), mass=0.5, firm=0.3)
    w.hang(s, [4, 5, 6, 7], lead)
    w.blow([[field(WIND, way=(0.8, 0.6, 0), strength=6 + 3 * math.sin(k / 10), gusts=0.6, grain=1.5),
             field(WIND, at=(-6, 0, 0.5), way=(1, 0, 0), strength=14, reach=8, width=1.2),
             field(WHIRL, at=(3 + k / 60, 0, 0), way=(0, 0, 1), strength=9, reach=4, inward=3, lift=6),
             field(FORCE, at=(-6, 6, 1), strength=-20, falls=2, reach=9, on=magnet),
             field(FORCE, at=(0, 8 + 0.02 * k, 2), strength=5 if k < 50 else -8, falls=1, on=lead)] for k in range(frames)])
    w.lead(lead, [(0, 8 + 0.02 * (k + 1), 2, 0, 0, 0, 1) for k in range(frames)])
    return w
def torn(frames):
    """A wall that a cloth and a soft thing hang on is broken."""
    w = World("torn", frames)
    w.add((0, 0, 0), mesh(1, 60), still=True)
    b = w.add((0.3, -3, 1.6), ball(0.25), mass=6.0, drag=0.0)
    k = w.glue((0, 0, 0), bricks(8, 6, (0, 0, 0)), 2.0, still=True)
    s = w.drape(*linen(20, 10, 3, 1.5, (0, -0.15, 2), up=True))
    w.hang(s, [10 * 21 + i for i in range(0, 21, 2)], k)
    s = w.jelly(*chest(0.5, 0.5, 0.5, (1.2, 0.35, 2)))
    w.hang(s, [0, 1, 4, 5], k)
    w.shove(b, (0, 12, 0))
    return w

PLAIN = (1, 0, 0, 0, 1, 0, 0, 0, 1)
def v_plus(a, b): return tuple(x + y for x, y in zip(a, b))
def flat(r): return [(-r, -r, 0), (r, -r, 0), (r, r, 0), (-r, r, 0)], [[0, 1, 2, 3]]
def tris(p, faces): return [(p[k[0]], p[k[i - 1]], p[k[i]]) for k in faces for i in range(2, len(k))]
def grains(frames):
    """Rain that began before the start, a fountain on what moves, sparks that bounce, leaves in the wind, snow that lies on what falls."""
    w, r = World("grains", frames), random.Random(7)
    w.add((0, 0, 0), mesh(12, 40, lambda x, y: 0.3 * math.sin(x) * math.cos(y)), still=True)
    lead = w.add((0, 0, 1.5), block(1.5, 1.5, 0.2), still=True)
    w.lead(lead, [(math.sin((k + 1) / 8), 0, 1.5, *quat((0, 0, 1), (k + 1) * 0.1)) for k in range(frames)])
    for i in range(20): w.add((r.uniform(-4, 4), r.uniform(-4, 4), 2 + i * 0.3), toy(i, r, 0.8))
    up = tris(*linen(2, 2, 8, 8))
    w.spray([(a, c, b) for a, b, c in up], (*PLAIN, 0, 0, 6), count=900, first=-3, last=5, life=4, speed=5, spread=0.1, size=0.02, meets=2, seed=3)
    w.spray(tris(*globe(0.3, 8, 6)), (*PLAIN, 0, 0, 0.6), count=500, speed=5, life=1.5, air=0.5, on=lead, closed=True, own=lead, seed=4)
    w.spray(tris(*chest(0.4, 0.4, 0.4)), [(0.5, 0, 0, 0, 1, 0, 0, 0, -1, 3 - k * 0.05, 3, 0.7) for k in range(frames + 1)], count=300, speed=4, spread=1, bounce=0.7, life=0, seed=5, closed=True)
    w.spray([(a, c, b) for a, b, c in up], (*PLAIN, 0, 0, 5), count=400, first=-1, last=3, life=6, speed=0.3, weight=0.4, air=3, meets=1, size=0.03, seed=6)
    w.spray(up, (0.3, 0, 0, 0, 0.3, 0, 0, 0, 0.3, 0, 0, 3), count=100, speed=1, meets=3, air=1, seed=7)
    w.blow([[field(WIND, way=(0, 1, 0), strength=4 * math.sin(k / 15), gusts=0.5), field(FORCE, at=(2, 2, 2), strength=6, falls=1, reach=5)] for k in range(frames)])
    k = w.glue((-6, 0, 0), bricks(6, 5, (-6, 0, 0)), 2.0, still=True)
    w.shove(w.add((-6, -4, 1.5), ball(0.25), mass=6.0, drag=0.0), (0, 8, 0))
    return w

def basin(w, at, x, y, z, t=0.1, **more):
    """A box without a lid."""
    def turned(d): return v_plus(at, d)
    for d, s in (((0, 0, -z), (x, y, t)), ((x, 0, 0), (t, y, z)), ((-x, 0, 0), (t, y, z)), ((0, y, 0), (x, t, z)), ((0, -y, 0), (x, t, z))): w.add(turned(d), block(*s), still=True, **more)
def pail(r, h, t=0.05, n=12):
    """Round, open above, and thick: one closed surface."""
    p = [(q * math.cos(2 * math.pi * i / n), q * math.sin(2 * math.pi * i / n), z) for q, z in ((r, -h), (r, h), (r - t, h), (r - t, -h + t)) for i in range(n)]
    f = [list(range(n))[::-1], [3 * n + i for i in range(n)]]
    for k in range(3): f += [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for i in range(n)]
    c = [i for k in f for m in range(2, len(k)) for i in (k[0], k[m - 1], k[m])]
    return ground(p, c)
def water(frames):
    """A block of water falls apart in a basin with a thin wall in it, onto a hollow in a mesh, with things in it that float or sink."""
    w = World("water", frames)
    basin(w, (0, 0, 0.5), 1.2, 0.8, 0.5)
    w.add((0.3, 0, 0.3), block(0.01, 0.4, 0.25), still=True)
    w.add((-0.4, 0, 1.6), block(0.15, 0.15, 0.15), mass=5.0)
    w.add((-0.6, 0.3, 1.9), ball(0.12), mass=20.0)
    w.add((-0.8, -0.3, 1.9), ball(0.03), mass=0.05)
    w.add((-0.7, 0.4, 1.9), block(0.04, 0.04, 0.04), mass=1.0)
    w.liquid(tris(*chest(0.5, 0.6, 0.4)), (*PLAIN, -0.6, 0, 0.55), 0.08)
    w.liquid(tris(*globe(0.25, 10, 8)), (*PLAIN, 0.8, 0, 1.4), 0.08, part=1)
    return w
def taps(frames):
    """A tap that moves fills a pail that is led, and honey runs over a ball; and wind pushes nothing, but a force does."""
    w = World("taps", frames)
    w.add((0, 0, -0.1), block(2, 2, 0.1), still=True)
    p = w.add((0, 0, 0.35), pail(0.4, 0.3), still=True)
    w.lead(p, [(0.3 * math.sin(k / 12), 0, 0.35, *quat((0, 1, 0), 0.3 * math.sin(k / 20))) for k in range(1, frames + 1)])
    w.add((1.2, 0, 0.2), ball(0.2), still=True)
    w.add((1.2, 0.5, 0.15), block(0.12, 0.12, 0.12), mass=3.0)
    square = tris(*flat(0.12))
    w.liquid(square, [(1, 0, 0, 0, -1, 0, 0, 0, -1, 0.2 * math.sin(k / 9), 0, 1.2) for k in range(frames + 1)], 0.07, (0.0, 1.5, 1.5))
    w.liquid(square, (1, 0, 0, 0, -1, 0, 0, 0, -1, 1.2, 0.1, 0.9), 0.07, (0.2, 2.0, 0.8), part=1, thick=5.0)
    w.blow([[field(FORCE, at=(0, 2, 0.5), strength=3 * math.sin(k / 10), falls=1, reach=4)] for k in range(frames)])
    return w

def worlds(): return [water(60), taps(60), grains(96), cloth(120), jellies(120), windy(120), torn(72), dents(120), heap(500, 120), pen(600, 120), wall(120), dominoes(300, 120), slope(378, 120), bowl(300, 120), pyramid(30, 120), links(120), joints(120), led(120), thin(48), spread(72), broken(120), shards(120)]
def make(to, *only):
    to.mkdir(parents=True, exist_ok=True)
    for w in worlds():
        if not only or w.name in only: (to / (w.name.replace(" ", "_") + ".world")).write_text(" ".join(map(str, w.words())))
def compare(to):
    bad = 0
    for p in sorted(to.glob("*.world")):
        a, b = p.with_suffix(".rattle").read_text().split("\n"), p.with_suffix(".blood").read_text().split("\n")
        ta, tb = a.pop(0), b.pop(0)
        if a == b: print(f"{p.stem:10} the same to the last bit after each of {len(a) - 1} frames; {ta} ms by rustc, {tb} ms by Blood"); continue
        bad += 1
        at = next((i for i, (x, y) in enumerate(zip(a, b)) if x != y), min(len(a), len(b)))
        print(f"{p.stem:10} NOT THE SAME from frame {at + 1} on")
        x, y = (a[at] + " ").split(" "), (b[at] + " ").split(" ")
        print("   ", len(x), len(y), [(i // 8, i % 8, s, t) for i, (s, t) in enumerate(zip(x, y)) if s != t][:4])
    sys.exit(1 if bad else 0)
if __name__ == "__main__": {"make": make, "compare": compare}[sys.argv[1]](pathlib.Path(sys.argv[2]), *sys.argv[3:])
