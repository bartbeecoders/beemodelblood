#!/usr/bin/env python3
"""Stands in for the two programs that make a character of a drawing, in the tests and for the sample.

Called trellis-cli it makes a body out of round parts and lays the picture on it from the front; called skintokens-cli it gives such a body
bones, in the way that program does: they have only numbers for names, and the body comes back without its picture. What it was asked goes into
asked.txt in the folder above its own. `fake_drawing.py puppet OUT.glb` makes the sample of BeeModel/gltf: the same body as other programs have it,
100 times smaller, with other names, fingers, a hat on the head and a movement; and it tells where some points are at its frames."""
import json, math, os, struct, sys, time

# Where the joints are: left is +X, Y is up, and it looks along +Z. The second is the one that it hangs on.
SPOTS = {
    "Hips": (None, (0, -0.10, 0)), "Spine": ("Hips", (0, -0.03, 0)), "Spine1": ("Spine", (0, 0.05, 0)), "Spine2": ("Spine1", (0, 0.11, 0)),
    "Neck": ("Spine2", (0, 0.17, 0)), "Head": ("Neck", (0, 0.21, 0)), "HeadTop_End": ("Head", (0, 0.47, 0)),
    "Shoulder": ("Spine2", (0.03, 0.145, 0)), "Arm": ("Shoulder", (0.085, 0.14, 0)), "ForeArm": ("Arm", (0.19, 0.05, -0.008)), "Hand": ("ForeArm", (0.28, -0.03, 0)),
    "HandIndex1": ("Hand", (0.305, -0.055, 0.012)), "HandIndex2": ("HandIndex1", (0.32, -0.07, 0.014)), "HandPinky1": ("Hand", (0.305, -0.055, -0.012)), "HandPinky2": ("HandPinky1", (0.32, -0.07, -0.014)),
    "UpLeg": ("Hips", (0.05, -0.13, 0)), "Leg": ("UpLeg", (0.055, -0.29, 0.008)), "Foot": ("Leg", (0.055, -0.44, 0)), "ToeBase": ("Foot", (0.06, -0.47, 0.05)),
}
MIDDLE = ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "HeadTop_End"]

def skeleton():
    """All joints, each after the one that it hangs on."""
    out = [(n, SPOTS[n][0], SPOTS[n][1]) for n in MIDDLE]
    for side, k in (("Left", 1), ("Right", -1)):
        for n, (up, p) in SPOTS.items():
            if n not in MIDDLE: out.append((side + n, up if up in MIDDLE else side + up, (p[0] * k, p[1], p[2])))
    return out

def sub(a, b): return [a[i] - b[i] for i in range(3)]
def far(p, a, b):
    """How far a point is from a line between two places."""
    d, v = sub(b, a), sub(p, a)
    t = max(0.0, min(1.0, sum(x * y for x, y in zip(d, v)) / max(1e-12, sum(x * x for x in d))))
    return math.sqrt(sum((v[i] - d[i] * t) ** 2 for i in range(3)))

def parts():
    at = {n: p for n, _, p in skeleton()}
    l = [((0, -0.09, 0), (0, 0.08, 0), 0.085), ((0, 0.12, 0), (0, 0.2, 0), 0.04), ((0, 0.32, 0), (0, 0.345, 0), 0.125)]
    for s in ("Left", "Right"):
        for a, b, r in (("Arm", "ForeArm", 0.034), ("ForeArm", "Hand", 0.03), ("Hand", "HandIndex2", 0.036), ("UpLeg", "Leg", 0.046), ("Leg", "Foot", 0.04), ("Foot", "ToeBase", 0.036)): l.append((at[s + a], at[s + b], r))
    return l
def depth(p, l):
    """Less than 0 within the body; the parts run into each other."""
    k, s = 0.018, 0.0
    for a, b, r in l: s += math.exp(-(far(p, a, b) - r) / k)
    return -k * math.log(max(s, 1e-300))

def body(cells):
    """A skin of squares around it: a point in each cell that it goes through."""
    l = parts()
    low, size = (-0.38, -0.53, -0.2), 1.02 / cells
    n = [int(0.76 / size) + 1, cells, int(0.4 / size) + 1]
    place = lambda i, j, k: (low[0] + i * size, low[1] + j * size, low[2] + k * size)
    v = {}
    for i in range(n[0] + 1):
        for j in range(n[1] + 1):
            for k in range(n[2] + 1): v[i, j, k] = depth(place(i, j, k), l)
    points, where, quads = [], {}, []
    corners = [(a, b, c) for a in (0, 1) for b in (0, 1) for c in (0, 1)]
    edges = [(a, b) for a in corners for b in corners if a < b and sum(x != y for x, y in zip(a, b)) == 1]
    for i in range(n[0]):
        for j in range(n[1]):
            for k in range(n[2]):
                got = []
                for a, b in edges:
                    x, y = v[i + a[0], j + a[1], k + a[2]], v[i + b[0], j + b[1], k + b[2]]
                    if (x < 0) != (y < 0): got.append([a[c] + (b[c] - a[c]) * x / (x - y) for c in range(3)])
                if got:
                    where[i, j, k] = len(points)
                    points.append([low[c] + ((i, j, k)[c] + sum(g[c] for g in got) / len(got)) * size for c in range(3)])
    for (i, j, k) in where:
        for axis in range(3):
            a, b = [c for c in range(3) if c != axis]
            one = [i, j, k]; one[axis] += 1
            x, y = v[i, j, k], v[tuple(one)]
            if (x < 0) == (y < 0): continue
            ring = []
            for da, db in ((0, 0), (1, 0), (1, 1), (0, 1)):
                c = [i, j, k]; c[a] -= da; c[b] -= db
                ring.append(where.get(tuple(c)))
            if None in ring: continue
            quads.append(ring if (x < 0) != (axis == 1) else ring[::-1])
    return points, [t for q in quads for t in ((q[0], q[1], q[2]), (q[0], q[2], q[3]))]

def weights(points, joints):
    """The four nearest bones of each point, and how much each has of it."""
    at = {n: p for n, _, p in joints}
    ends = []
    for i, (n, _, p) in enumerate(joints):
        under = [q for _, u, q in joints if u == n]
        ends.append((i, p, [sum(q[c] for q in under) / len(under) for c in range(3)] if under else p))
    who, much = [], []
    for p in points:
        d = sorted((far(p, a, b), i) for i, a, b in ends)[:4]
        w = [1 / (x + 0.004) ** 4 for x, _ in d]
        who.append([i for _, i in d]); much.append([x / sum(w) for x in w])
    return who, much

class Glb:
    def __init__(self): self.bin, self.views, self.accessors = b"", [], []
    def view(self, data):
        self.bin += b"\0" * (-len(self.bin) % 4)
        self.views.append({"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(data)})
        self.bin += data
        return len(self.views) - 1
    def put(self, rows, kind, letter, **more):
        number = {"f": 5126, "H": 5123, "I": 5125}[letter]
        flat = [x for r in rows for x in r]
        self.accessors.append({"bufferView": self.view(struct.pack(f"<{len(flat)}{letter}", *flat)), "componentType": number, "count": len(rows), "type": kind, **more})
        return len(self.accessors) - 1
    def points(self, rows): return self.put(rows, "VEC3", "f", min=[min(p[c] for p in rows) for c in range(3)], max=[max(p[c] for p in rows) for c in range(3)])
    def write(self, path, **more):
        self.bin += b"\0" * (-len(self.bin) % 4)
        text = json.dumps({"asset": {"version": "2.0", "generator": "fake_drawing.py"}, "scene": 0, "buffers": [{"byteLength": len(self.bin)}], "bufferViews": self.views, "accessors": self.accessors, **more}).encode()
        text += b" " * (-len(text) % 4)
        with open(path, "wb") as o: o.write(struct.pack("<4sIIII", b"glTF", 2, 28 + len(text) + len(self.bin), len(text), 0x4E4F534A) + text + struct.pack("<II", len(self.bin), 0x004E4942) + self.bin)

def read_body(path):
    """The points and triangles of a file that this has written."""
    d = open(path, "rb").read()
    n = struct.unpack_from("<I", d, 12)[0]
    j, b = json.loads(d[20:20 + n]), d[28 + n:]
    def rows(i, wide, letter):
        a = j["accessors"][i]
        flat = struct.unpack_from(f"<{a['count'] * wide}{letter}", b, j["bufferViews"][a["bufferView"]]["byteOffset"])
        return [flat[k:k + wide] for k in range(0, len(flat), wide)]
    p = j["meshes"][0]["primitives"][0]
    return rows(p["attributes"]["POSITION"], 3, "f"), rows(p["indices"], 1, "I")

def covered(path, picture, cells):
    points, faces = body(cells)
    g = Glb()
    # As somebody lies in the picture who is about as large as it.
    uv = [(0.5 + p[0] * 0.977, 0.957 - (p[1] + 0.5) * 0.908) for p in points]
    p = {"attributes": {"POSITION": g.points(points), "TEXCOORD_0": g.put(uv, "VEC2", "f")}, "indices": g.put([[i] for f in faces for i in f], "SCALAR", "I"), "material": 0}
    data = open(picture, "rb").read()
    g.write(path, scenes=[{"nodes": [0]}], nodes=[{"mesh": 0}], meshes=[{"primitives": [p]}], textures=[{"source": 0}],
        images=[{"bufferView": g.view(data), "mimeType": "image/png" if data[:4] == b"\x89PNG" else "image/jpeg"}],
        materials=[{"pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 0.8}}])

def boned(path, points, faces):
    joints = skeleton()
    who, much = weights(points, joints)
    g, nth = Glb(), {n: i for i, (n, _, _) in enumerate(joints)}
    nodes = []
    for n, up, p in joints:
        o = {"name": f"bone_{nth[n]}", "translation": sub(p, SPOTS_AT[up]) if up else list(p)}
        under = [nth[m] for m, u, _ in joints if u == n]
        if under: o["children"] = under
        nodes.append(o)
    nodes.append({"name": "SkinnedMesh", "mesh": 0, "skin": 0})
    binds = [[1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -p[0], -p[1], -p[2], 1] for _, _, p in joints]
    at = {"POSITION": g.points(points), "JOINTS_0": g.put(who, "VEC4", "H"), "WEIGHTS_0": g.put(much, "VEC4", "f")}
    still = g.put([(0.0,)], "SCALAR", "f", min=[0.0], max=[0.0])
    turn = g.put([(0.0, 0.0, 0.0, 1.0)], "VEC4", "f")
    p = {"attributes": at, "indices": g.put(faces, "SCALAR", "I")}
    g.write(path, scenes=[{"nodes": [0, len(joints)]}], nodes=nodes, meshes=[{"primitives": [p]}], skins=[{"joints": list(range(len(joints))), "inverseBindMatrices": g.put(binds, "MAT4", "f"), "skeleton": 0}],
        animations=[{"channels": [{"sampler": 0, "target": {"node": i, "path": "rotation"}} for i in range(len(joints))], "samplers": [{"input": still, "output": turn, "interpolation": "LINEAR"}]}])
SPOTS_AT = {n: p for n, _, p in skeleton()}

def turned(axis, degrees):
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    return [[1, 0, 0], [0, c, -s], [0, s, c]] if axis == 0 else [[c, -s, 0], [s, c, 0], [0, 0, 1]]
def puppet(path, cells):
    """Moved as other programs do: the left arm goes up, and it steps aside."""
    joints = skeleton()
    points, faces = body(cells)
    who, much = weights(points, joints)
    g, nth = Glb(), {n: i for i, (n, _, _) in enumerate(joints)}
    big = 100.0
    nodes = []
    for n, up, p in joints:
        o = {"name": "puppet:" + n, "translation": [x * big for x in (sub(p, SPOTS_AT[up]) if up else p)]}
        under = [nth[m] + 1 for m, u, _ in joints if u == n]
        if n == "Head": under.append(len(joints) + 2)
        if under: o["children"] = under
        nodes.append(o)
    body_at, hat = len(joints) + 1, len(joints) + 2
    nodes = [{"name": "Armature", "scale": [0.02, 0.02, 0.02], "translation": [0, 1, 0], "children": [1, body_at]}] + nodes
    nodes += [{"name": "Puppet", "mesh": 0, "skin": 0}, {"name": "Hat", "mesh": 1, "translation": [0, 27, 0]}]
    # The mesh is as large as the whole is in the end, and stands on the floor; so the binds take it back to the joints.
    grown = [[x * 2 for x in p] for p in points]
    for p in grown: p[1] += 1
    binds = [[1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1] for _ in joints]
    for b, (_, _, p) in zip(binds, joints):
        for c in range(3): b[c * 5], b[12 + c] = 50.0, -p[c] * big - (50.0 if c == 1 else 0.0)
    at = {"POSITION": g.points(grown), "JOINTS_0": g.put(who, "VEC4", "H"), "WEIGHTS_0": g.put(much, "VEC4", "f")}
    times = g.put([(0.0,), (0.5,), (1.0,)], "SCALAR", "f", min=[0.0], max=[1.0])
    half = lambda d: (0.0, 0.0, math.sin(math.radians(d / 2)), math.cos(math.radians(d / 2)))
    lift = g.put([half(0), half(80), half(0)], "VEC4", "f")
    hips = [x * big for x in SPOTS_AT["Hips"]]
    step = g.put([hips, [hips[0] + 10, hips[1], hips[2]], hips], "VEC3", "f")
    cube = [(x, y, z) for x in (-5, 5) for y in (-3, 3) for z in (-5, 5)]
    sides = [(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)]
    stuff = lambda c: {"pbrMetallicRoughness": {"baseColorFactor": [*c, 1], "metallicFactor": 0.0}}
    g.write(path, scenes=[{"nodes": [0]}], nodes=nodes, materials=[{"name": "Skin", **stuff((0.9, 0.5, 0.2))}, {"name": "Felt", **stuff((0.1, 0.2, 0.6))}],
        meshes=[{"primitives": [{"attributes": at, "indices": g.put([[i] for f in faces for i in f], "SCALAR", "I"), "material": 0}]}, {"primitives": [{"attributes": {"POSITION": g.points(cube)}, "indices": g.put([[i] for f in sides for i in f], "SCALAR", "I"), "material": 1}]}],
        skins=[{"joints": [i + 1 for i in range(len(joints))], "inverseBindMatrices": g.put(binds, "MAT4", "f")}],
        animations=[{"name": "Wave", "channels": [{"sampler": 0, "target": {"node": nth["LeftArm"] + 1, "path": "rotation"}}, {"sampler": 1, "target": {"node": 1, "path": "translation"}}], "samplers": [{"input": times, "output": lift}, {"input": times, "output": step}]}])
    # Where points are then, as glTF has it: all in the scene, with Z up. The arm turns about its own start, and all is 0.2 aside.
    arm = {nth[n] for n in nth if n.startswith("Left") and n[4:] in ("Arm", "ForeArm", "Hand", "HandIndex1", "HandIndex2", "HandPinky1", "HandPinky2")}
    o, r = [SPOTS_AT["LeftArm"][c] * 2 + (1 if c == 1 else 0) for c in range(3)], turned(2, 80)
    for want in ((0.56, 0.9, 0.0), (0.2, 1.2, 0.0), (0.0, 1.9, 0.1), (-0.1, 0.3, 0.05)):
        i = min(range(len(grown)), key=lambda i: sum((grown[i][c] - want[c]) ** 2 for c in range(3)))
        p, q = grown[i], [0.0, 0.0, 0.0]
        d = sub(p, o)
        over = [o[c] + sum(r[c][k] * d[k] for k in range(3)) for c in range(3)]
        for b, w in zip(who[i], much[i]):
            for c in range(3): q[c] += w * ((over if b in arm else p)[c] + (0.2 if c == 0 else 0.0))
        print(f"([{p[0]:.5f}, {-p[2]:.5f}, {p[1]:.5f}], [{q[0]:.5f}, {-q[2]:.5f}, {q[1]:.5f}]),")

def main():
    name, a = os.path.basename(sys.argv[0]), sys.argv[1:]
    if a[:1] == ["puppet"]: return puppet(a[1], 40)
    if a[:1] == ["sample"]:
        covered(a[2], a[1], 64)
        return boned(a[3], *read_body(a[2]))
    home = os.environ.get("FAKE_DRAWING_LOG") or os.path.dirname(os.path.dirname(os.path.abspath(sys.argv[0])))
    with open(os.path.join(home, "asked.txt"), "a") as log: print(name, *[os.path.basename(x) if "/" in x else x for x in a], file=log)
    time.sleep(float(os.environ.get("FAKE_DRAWING_SECONDS", "0.3")))
    if name == "trellis-cli":
        assert os.path.isdir(a[a.index("--models") + 1]), a
        if "refuse" in os.path.basename(os.path.realpath(a[0])): sys.exit("error: no object in the picture")
        print("[1/7] background", flush=True)
        covered(a[1], a[0], 44)
    elif name == "skintokens-cli":
        assert a[0] == "rig" and os.path.isdir(a[1]), a
        boned(a[3], *read_body(a[2]))
    else: sys.exit(f"{name}: it stands in for trellis-cli and skintokens-cli")
if __name__ == "__main__": main()
