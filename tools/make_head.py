#!/usr/bin/env python3
"""A head with the face shapes of ARKit, as programs of others write one: tools/make_head.py OUT.glb [--vrm]. It is our own, so it may lie in the
repository: BeeModel/gltf/samples/arkit_head.glb is made by this. Its lips lie in one place at rest and go apart, as those of most such heads.
--vrm: the shapes have names that say nothing, and the file says what they are for, as VRM 1 does."""
import math, sys
sys.argv, given = [sys.argv[0]], sys.argv[1:]
from fake_drawing import Glb

def mix(a, b, k): return a + (b - a) * k
def soft(x): x = max(0.0, min(1.0, x)); return x * x * (3 - 2 * x)
def bump(p, q, r): return soft(1 - math.dist(p, q) / r)
MOUTH = (0.0, -0.035, 0.086)   # Y is up and the face looks along +Z, as glTF has it. In metres.
EYES = [("Left", 0.032), ("Right", -0.032)]
EYE_Y, EYE_Z, EYE_R = 0.018, 0.071, 0.0165

def head():
    """Rings around the mouth, from its slit to the back of the head; and a bag inward."""
    n, rings = 44, 24
    pole = (0.0, -0.40, 0.917)
    side, up = (1.0, 0.0, 0.0), (0.0, 0.917, 0.40)
    points, tags = [], []
    for k in range(rings + 1):
        t = (k / rings) ** 1.35 * math.pi * 0.985 + 0.02
        for i in range(n):
            a = 2 * math.pi * i / n
            wide = [math.cos(a) * math.sin(t), math.sin(a) * math.sin(t)]
            d = [pole[c] * math.cos(t) + side[c] * wide[0] + up[c] * wide[1] for c in range(3)]
            p = [d[0] * 0.082, d[1] * 0.100, d[2] * 0.092]
            slit = [0.024 * math.cos(a), MOUTH[1] - 0.003 * (1 - math.cos(a) ** 2) + 0.003, 0]
            slit[2] = 0.092 * math.sqrt(max(0.0, 1 - (slit[0] / 0.082) ** 2 - (slit[1] / 0.1) ** 2)) + 0.002
            w = soft(k / 5.0)
            p = [mix(slit[c], p[c], w) for c in range(3)]
            p[2] += 0.004 * math.sin(math.pi * min(1.0, k / 3.0)) * (1 - soft((k - 1) / 3.0))
            # A nose.
            p[2] += 0.017 * bump(p, (0.0, -0.006, 0.092), 0.022)
            points.append(tuple(p)); tags.append((a, k))
    faces = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(rings) for i in range(n)]
    last = rings * n
    faces += [(last + i, last + (i + 1) % n, last + (i + 2) % n, last + (i + 2) % n) for i in range(0, n - 2)][:0]
    points.append((0.0, 0.039, -0.0875)); tags.append((0.0, rings))
    skin = [(f[0], f[1], f[2]) for f in faces] + [(f[0], f[2], f[3]) for f in faces] + [(last + i, last + (i + 1) % n, len(points) - 1) for i in range(n)]
    first = len(points)
    for d in range(1, 5):
        for i in range(n):
            a, q = 2 * math.pi * i / n, points[i]
            points.append((q[0] * (1 - 0.05 * d), q[1], q[2] - 0.011 * d)); tags.append((a, -d))
    row = lambda d, i: i % n if d == 0 else first + (d - 1) * n + i % n
    bag = []
    for d in range(4):
        for i in range(n): bag += [(row(d, i), row(d + 1, i), row(d + 1, i + 1)), (row(d, i), row(d + 1, i + 1), row(d, i + 1))]
    return points, tags, skin, bag

def lower(p, tag):
    """How much the jaw takes it along."""
    a, k = tag
    s = math.sin(a)
    if k <= 0: return max(0.0, -s) ** 0.5 if s < 0 else 0.0
    return (max(0.0, -s) ** 0.5 if s < 0 else 0.0) * (1 - soft((k - 4) / 9.0))
def near_mouth(p, tag): return 1 - soft(max(0, tag[1]) / 7.0)

def head_shapes(points, tags):
    def each(f): return [f(p, t) for p, t in zip(points, tags)]
    def corner(side, dx, dy): return each(lambda p, t: (lambda w: (side * dx * w, dy * w, -0.25 * dx * w))(max(0.0, side * p[0] / 0.024) ** 1.5 * near_mouth(p, t) if abs(p[0]) < 0.06 else 0.0))
    def lips(x, z, up, down): return each(lambda p, t: (lambda w, s: (p[0] * x * w, (up if s > 0 else down) * w * abs(s), z * w))(near_mouth(p, t), math.sin(t[0])))
    return {
        "jawOpen": each(lambda p, t: (0.0, -0.036 * lower(p, t), -0.008 * lower(p, t))),
        "mouthSmileLeft": corner(1, 0.009, 0.013), "mouthSmileRight": corner(-1, 0.009, 0.013),
        "mouthFrownLeft": corner(1, 0.002, -0.011), "mouthFrownRight": corner(-1, 0.002, -0.011),
        "mouthStretchLeft": corner(1, 0.010, -0.001), "mouthStretchRight": corner(-1, 0.010, -0.001),
        "mouthPucker": lips(-0.45, 0.010, 0.001, -0.001), "mouthFunnel": lips(-0.35, 0.008, 0.006, -0.007),
        "mouthUpperUpLeft": each(lambda p, t: (0.0, 0.005 * near_mouth(p, t) * max(0.0, math.sin(t[0])) * (1.0 if p[0] > 0 else 0.5 if p[0] == 0 else 0.0), 0.0)),
        "mouthUpperUpRight": each(lambda p, t: (0.0, 0.005 * near_mouth(p, t) * max(0.0, math.sin(t[0])) * (1.0 if p[0] < 0 else 0.5 if p[0] == 0 else 0.0), 0.0)),
        "cheekPuff": each(lambda p, t: (0.25 * p[0] * bump((abs(p[0]), p[1], p[2]), (0.05, -0.025, 0.06), 0.04), 0.0, 0.004 * bump((abs(p[0]), p[1], p[2]), (0.05, -0.025, 0.06), 0.04))),
    }

def ball(mid, r, n=18, rings=10, turn=0.0, half=False):
    """Its pole looks up, or is turned to the front by so much."""
    points, faces = [], []
    for k in range(rings + 1):
        t = math.pi * k / rings * (0.5 if half else 1.0)
        for i in range(n):
            a = 2 * math.pi * i / n
            x, y, z = math.sin(t) * math.cos(a), math.cos(t), math.sin(t) * math.sin(a)
            c, s = math.cos(turn), math.sin(turn)
            points.append((mid[0] + r * x, mid[1] + r * (y * c - z * s), mid[2] + r * (y * s + z * c)))
    for k in range(rings):
        for i in range(n):
            a, b, c, d = k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i
            faces += [(a, b, c), (a, c, d)]
    return points, faces
def joined(parts):
    points, faces = [], []
    for p, f in parts:
        n = len(points)
        points += p; faces += [tuple(i + n for i in t) for t in f]
    return points, faces
def less(a, b): return [tuple(x - y for x, y in zip(p, q)) for p, q in zip(a, b)]

def main():
    vrm = "--vrm" in given
    g = Glb()
    meshes, nodes, used = [], [], []
    names = {}
    def put(name, runs, shapes):
        """`runs`: points, faces, material; `shapes`: of each name how far each point of each run goes."""
        prims = []
        for r, (points, faces, stuff) in enumerate(runs):
            at = {"POSITION": g.points(points), "JOINTS_0": g.put([(1, 0, 0, 0)] * len(points), "VEC4", "H"), "WEIGHTS_0": g.put([(1.0, 0.0, 0.0, 0.0)] * len(points), "VEC4", "f"), "NORMAL": g.put(normals(points, faces), "VEC3", "f")}
            p = {"attributes": at, "indices": g.put([[i] for f in faces for i in f], "SCALAR", "I"), "material": stuff}
            if shapes: p["targets"] = [{"POSITION": g.points(s[r])} for s in shapes.values()]
            prims.append(p)
        m = {"name": name, "primitives": prims}
        if shapes:
            m["weights"] = [0.0] * len(shapes)
            m["extras"] = {"targetNames": [f"Key {k + 1}" if vrm else n for k, n in enumerate(shapes)]}
            names[len(meshes)] = list(shapes)
        nodes.append({"name": name, "mesh": len(meshes), "skin": 0})
        meshes.append(m)
    points, tags, skin, bag = head()
    shapes = head_shapes(points, tags)
    put("Skin", [(points, skin, 0), (points, bag, 1)], {n: [s, s] for n, s in shapes.items()})
    # Eyes that look, by shapes too.
    whites, dark = joined([ball((x, EYE_Y, EYE_Z), EYE_R) for _, x in EYES]), lambda ax, up: joined([ball((x + ax.get(s, 0.0), EYE_Y + up.get(s, 0.0), EYE_Z + EYE_R * 0.80 - 16 * (ax.get(s, 0.0) ** 2 + up.get(s, 0.0) ** 2)), EYE_R * 0.46, 14, 8) for s, x in EYES])
    still = dark({}, {})
    looks = {}
    for s, x in EYES:
        out = 1 if s == "Left" else -1
        for n, ax, up in [("In", -out, 0), ("Out", out, 0), ("Up", 0, 1), ("Down", 0, -1)]: looks[f"eyeLook{n}{s}"] = [less(whites[0], whites[0]), less(dark({s: ax * 0.0065}, {s: up * 0.0055})[0], still[0])]
    put("Eyes", [(*whites, 2), (*still, 3)], looks)
    # Lids: half a shell over each eye, which turns down.
    def lids(turns): return joined([ball((x, EYE_Y, EYE_Z), EYE_R * 1.10, 20, 8, turns.get(s, math.radians(-12)), True) for s, x in EYES])
    open_ = lids({})
    moved = {f"eyeBlink{s}": [less(lids({s: math.radians(78)})[0], open_[0])] for s, _ in EYES}
    moved |= {f"eyeWide{s}": [less(lids({s: math.radians(-34)})[0], open_[0])] for s, _ in EYES}
    put("Lids", [(*open_, 0)], moved)
    # Brows, each a bent bar.
    def brows(f):
        parts = []
        for s, x in EYES:
            p, t = ball((0, 0, 0), 1.0, 12, 12)
            q = []
            for a in p:
                u = a[1]
                px = x + u * 0.019 * (1 if s == "Left" else -1)
                outer = (u + 1) / 2
                q.append((px, 0.047 - 0.006 * (u - 0.1) ** 2 + a[0] * 0.0032 + f(s, outer), 0.0835 - 0.010 * (outer ** 2) + a[2] * 0.004))
            parts.append((q, t))
        return joined(parts)
    rest = brows(lambda s, o: 0.0)
    lifts = {"browInnerUp": lambda s, o: 0.011 * (1 - o)}
    for side, _ in EYES:
        lifts[f"browOuterUp{side}"] = lambda s, o, side=side: 0.009 * (0.35 + 0.65 * o) if s == side else 0.0
        lifts[f"browDown{side}"] = lambda s, o, side=side: -0.010 * (1.1 - 0.7 * o) if s == side else 0.0
    put("Brows", [(*rest, 4)], {n: [less(brows(f)[0], rest[0])] for n, f in lifts.items()})
    # Hair, a neck and teeth, which have no shapes.
    p, f = ball((0.0, 0.010, -0.008), 0.1, 28, 16)
    p = [(a[0] * 0.90, a[1] * 1.0 + 0.006, a[2] * 0.97) for a in p]
    f = [t for t in f if all(p[i][1] > 0.055 - 0.7 * max(0.0, 0.045 - p[i][2]) for i in t)]
    put("Hair", [(p, f, 4)], {})
    n, t = ball((0.0, -0.13, -0.012), 1.0, 20, 6)
    n = [((a[0]) * 0.036, -0.115 + (a[1] + 0.13) * 0.05, -0.012 + (a[2] + 0.012) * 0.036) for a in n]
    put("Neck", [(n, t, 0)], {})
    k, t = ball((0.0, 0.0, 0.0), 1.0, 20, 6)
    k = [(a[0] * 0.019, MOUTH[1] + 0.0035 + a[1] * 0.0035, 0.074 + a[2] * 0.006) for a in k]
    put("Teeth", [(k, t, 2)], {})
    first = len(nodes)
    nodes += [{"name": "Neck bone", "translation": [0.0, -0.15, -0.012], "children": [first + 1]}, {"name": "Head bone", "translation": [0.0, 0.06, 0.0]}]
    bind = lambda y: [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, y, 0.012, 1]
    colors = [("Skin", (0.80, 0.50, 0.36), 0.6), ("Mouth", (0.12, 0.015, 0.02), 0.8), ("White", (0.90, 0.90, 0.88), 0.25), ("Eye", (0.02, 0.03, 0.05), 0.1), ("Hair", (0.10, 0.045, 0.02), 0.7)]
    more = {}
    if vrm:
        find = lambda name: next((({"node": m, "index": l.index(name), "weight": 1.0}) for m, l in names.items() if name in l), None)
        says = {"aa": ["jawOpen"], "ou": ["mouthPucker"], "oh": ["mouthFunnel"], "ee": ["mouthStretchLeft", "mouthStretchRight"], "happy": ["mouthSmileLeft", "mouthSmileRight"], "sad": ["mouthFrownLeft", "mouthFrownRight"],
            "angry": ["browDownLeft", "browDownRight"], "blinkLeft": ["eyeBlinkLeft"], "blinkRight": ["eyeBlinkRight"], "lookUp": ["eyeLookUpLeft", "eyeLookUpRight"], "lookDown": ["eyeLookDownLeft", "eyeLookDownRight"],
            "lookLeft": ["eyeLookOutLeft", "eyeLookInRight"], "lookRight": ["eyeLookInLeft", "eyeLookOutRight"]}
        more = {"extensionsUsed": ["VRMC_vrm"], "extensions": {"VRMC_vrm": {"specVersion": "1.0", "expressions": {"preset": {k: {"morphTargetBinds": [find(n) for n in l]} for k, l in says.items()}}}}}
    g.write(given[0], scenes=[{"nodes": list(range(first + 1))}], nodes=nodes, meshes=meshes, skins=[{"joints": [first, first + 1], "inverseBindMatrices": g.put([bind(0.15), bind(0.09)], "MAT4", "f"), "skeleton": first}],
        materials=[{"name": n, "doubleSided": True, "pbrMetallicRoughness": {"baseColorFactor": [*c, 1.0], "metallicFactor": 0.0, "roughnessFactor": r}} for n, c, r in colors], **more)

def normals(points, faces):
    sums = [[0.0, 0.0, 0.0] for _ in points]
    for a, b, c in faces:
        u, v = [points[b][i] - points[a][i] for i in range(3)], [points[c][i] - points[a][i] for i in range(3)]
        n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
        for i in (a, b, c):
            for k in range(3): sums[i][k] += n[k]
    return [tuple(x / max(1e-12, math.hypot(*s)) for x in s) if math.hypot(*s) > 1e-12 else (0.0, 1.0, 0.0) for s in sums]

main()
