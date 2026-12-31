# Makes random glTF files for tools/test_blender.sh, with what other programs write into them and some nonsense:
#   gltf.py make OUT N           OUT/g_<number>.glb or .gltf, and what lies beside them in OUT/beside
#   gltf.py harm IN OUT N        copies of the files in IN, damaged in N ways each
import base64
import json
import os
import random
import struct
import sys
import zlib

R = random.Random(11)
NAMES = ["Box", "Wärme", "a.001", "Très long " * 9, "x|y", "日本", "", "Tab\t\"q\" \\ /", "😀 smile"]
KINDS = {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def vec(a, b, n=3):
    return [R.uniform(a, b) for _ in range(n)]


def chance(p):
    return R.random() < p


def turn():
    q = vec(-1, 1, 4)
    k = sum(v * v for v in q) ** 0.5 or 1
    return [v / k for v in q]


def picture():
    w, h = 4, 2
    rows = b"".join(b"\0" + bytes(R.randrange(256) for _ in range(w * 3)) for _ in range(h))

    def part(name, d):
        return struct.pack(">I", len(d)) + name + d + struct.pack(">I", zlib.crc32(name + d))
    return b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + part(b"IDAT", zlib.compress(rows)) + part(b"IEND", b"")


class File:
    def __init__(self):
        self.bin = bytearray()
        self.j = {"asset": {"version": "2.0"}, "buffers": [], "bufferViews": [], "accessors": [], "meshes": [], "nodes": [], "materials": [], "images": [], "textures": []}

    def add(self, name, what):
        self.j.setdefault(name, []).append(what)
        return len(self.j[name]) - 1

    def view(self, d, **more):
        while len(self.bin) % 4:
            self.bin.append(0)
        at = len(self.bin)
        self.bin += d
        return self.add("bufferViews", dict(buffer=0, byteOffset=at, byteLength=len(d), **more))

    def numbers(self, rows, kind, sort, part=False):
        c = KINDS[sort]
        one = struct.calcsize("<" + c) * WIDE[kind]
        step = one
        if chance(0.2):
            step = (one + 3) // 4 * 4 + R.choice([0, 4, 8])
        d = bytearray()
        for r in rows:
            if sort != 5126:
                top = {5120: 127, 5121: 255, 5122: 32767, 5123: 65535, 5125: 2 ** 32 - 1}[sort]
                low = -top if c.islower() else 0
                r = [min(max(int(round(v * top if part else v)), low), top) for v in r]
            d += struct.pack("<%d%s" % (len(r), c), *r)
            d += b"\0" * (step - one)
        a = {"componentType": sort, "count": len(rows), "type": kind}
        if part:
            a["normalized"] = True
        if step != one:
            a["bufferView"] = self.view(d, byteStride=step)
        else:
            a["bufferView"] = self.view(d)
        if chance(0.1) and rows and len(rows) > 3:
            # Some of them are said on their own.
            some = sorted(R.sample(range(len(rows)), 2))
            few = b"".join(struct.pack("<%d%s" % (WIDE[kind], c), *(R.randrange(0, 2) for _ in range(WIDE[kind]))) for _ in some)
            a["sparse"] = {"count": 2, "indices": {"bufferView": self.view(struct.pack("<2H", *some)), "componentType": 5123}, "values": {"bufferView": self.view(few)}}
            if chance(0.4):
                del a["bufferView"]
        return self.add("accessors", a)


def primitive(f, materials):
    n = R.randrange(2, 5)
    points = [[x / 2 + R.uniform(-.1, .1), R.uniform(-.4, .4), y / 2] for y in range(n) for x in range(n)]
    mode = R.choice([4, 4, 4, 4, 5, 6, None, 1])
    faces = []
    for y in range(n - 1):
        for x in range(n - 1):
            a = y * n + x
            faces += [a, a + 1, a + n, a + 1, a + n + 1, a + n]
    if chance(0.3):
        points = [points[i] for i in faces]
        faces = list(range(len(faces)))
    a = {}
    if chance(0.15):
        a["POSITION"] = f.numbers(points, "VEC3", R.choice([5120, 5122]), True)
    else:
        a["POSITION"] = f.numbers(points, "VEC3", 5126)
    if chance(0.7):
        same = chance(0.4)
        a["NORMAL"] = f.numbers([[0, 1, 0] if same else vec(-1, 1) for _ in points], "VEC3", 5126)
    if chance(0.6):
        k = R.choice([5126, 5126, 5121, 5123])
        a["TEXCOORD_0"] = f.numbers([vec(0, 1, 2) for _ in points], "VEC2", k, k != 5126)
    if chance(0.1):
        a["COLOR_0"] = f.numbers([vec(0, 1) for _ in points], "VEC3", 5126)
    p = {"attributes": a}
    if mode is not None:
        p["mode"] = mode
    if chance(0.8):
        if chance(0.05):
            faces[R.randrange(len(faces))] = len(points) + 3
        p["indices"] = f.numbers([[i] for i in faces], "SCALAR", R.choice([5121, 5123, 5123, 5125]))
        if chance(0.9):
            f.j["accessors"][p["indices"]].pop("sparse", 0)
            if "bufferView" not in f.j["accessors"][p["indices"]]:
                del p["indices"]
    if materials and chance(0.8):
        p["material"] = R.randrange(materials + (1 if chance(0.05) else 0))
    if chance(0.05):
        p["targets"] = [{"POSITION": a["POSITION"]}]
    return p


def texture(f):
    t = {"index": R.randrange(len(f.j["textures"]) + (1 if chance(0.05) else 0))}
    if chance(0.1):
        t["texCoord"] = 1
    if chance(0.3):
        k = {}
        if chance(0.7):
            k["offset"] = vec(-1, 1, 2)
        if chance(0.7):
            k["scale"] = vec(-3, 3, 2)
        if chance(0.5):
            k["rotation"] = R.uniform(-3, 3)
        t["extensions"] = {"KHR_texture_transform": k}
    return t


def material(f):
    m = {"name": R.choice(NAMES)}
    if chance(0.85):
        p = {}
        if chance(0.8):
            p["baseColorFactor"] = vec(0, 1, 4)
        if chance(0.7):
            p["metallicFactor"] = R.random()
        if chance(0.7):
            p["roughnessFactor"] = R.random()
        if f.j["textures"] and chance(0.4):
            p["baseColorTexture"] = texture(f)
        if f.j["textures"] and chance(0.1):
            p["metallicRoughnessTexture"] = texture(f)
        m["pbrMetallicRoughness"] = p
    if chance(0.3):
        m["emissiveFactor"] = vec(0, 1)
    if chance(0.4):
        m["alphaMode"] = R.choice(["OPAQUE", "BLEND", "MASK"])
    if chance(0.2):
        m["alphaCutoff"] = R.random()
    if chance(0.1) and f.j["textures"]:
        m["normalTexture"] = texture(f)
    e = {}
    for name, what in (("KHR_materials_transmission", {"transmissionFactor": R.random()}), ("KHR_materials_ior", {"ior": R.uniform(1, 3)}), ("KHR_materials_clearcoat", {"clearcoatFactor": R.random(), "clearcoatRoughnessFactor": R.random()}), ("KHR_materials_emissive_strength", {"emissiveStrength": R.uniform(0, 20)}), ("KHR_materials_unlit", {}), ("KHR_materials_sheen", {"sheenRoughnessFactor": .5}), ("KHR_materials_volume", {"thicknessFactor": R.choice([0, 1])}), ("KHR_materials_specular", {"specularFactor": R.choice([1, R.random()]), "specularColorFactor": R.choice([[1, 1, 1], vec(0, 1)])}), ("KHR_materials_iridescence", {}), ("KHR_materials_anisotropy", {}), ("KHR_materials_pbrSpecularGlossiness", {"diffuseFactor": vec(0, 1, 4), "glossinessFactor": R.random()})):
        if chance(0.12):
            e[name] = what
    if e:
        m["extensions"] = e
    return m


def lie(n):
    how = R.random()
    if how < 0.15:
        n["matrix"] = [R.uniform(-1, 1), R.uniform(-1, 1), 0, 0, 0, R.uniform(.5, 1), 0.2, 0, .3, 0, R.uniform(-1, 1), 0, *vec(-5, 5), 1]
    else:
        if chance(0.7):
            n["translation"] = vec(-5, 5)
        if chance(0.6):
            n["rotation"] = turn()
        if chance(0.4):
            n["scale"] = R.choice([[1, 1, 1], [2, 2, 2], vec(.3, 2), vec(-2, 2)])


def scene(path, i):
    f = File()
    for _ in range(R.randrange(3)):
        d = picture()
        im = {"name": R.choice(NAMES)}
        how = R.random()
        if how < 0.5:
            im.update(bufferView=f.view(d), mimeType="image/png")
        elif how < 0.75:
            im["uri"] = "data:image/png;base64," + base64.b64encode(d).decode()
        else:
            name = "pic %d.png" % i
            open(os.path.join(path, "beside", name), "wb").write(d)
            im["uri"] = name.replace(" ", "%20") if chance(0.8) else "not there.png"
        f.add("textures", {"source": f.add("images", im)} if chance(0.9) else {"extensions": {"EXT_texture_webp": {"source": f.add("images", im)}}})
    for _ in range(R.randrange(5)):
        f.add("materials", material(f))
    for _ in range(R.randrange(1, 4)):
        f.add("meshes", {"name": R.choice(NAMES), "primitives": [primitive(f, len(f.j["materials"])) for _ in range(R.choice([1, 1, 2, 3]))]})
    lights = [{"type": t, "color": vec(0, 1), "intensity": R.uniform(0, 900), "name": "l", "spot": {"innerConeAngle": R.uniform(0, .4), "outerConeAngle": R.uniform(.4, 1.5)}} for t in ("point", "directional", "spot")]
    f.j["cameras"] = [{"type": "perspective", "perspective": {"yfov": R.uniform(.2, 2), "aspectRatio": R.uniform(.4, 2.5), "znear": .1}}, {"type": "orthographic", "orthographic": {"xmag": R.uniform(1, 9), "ymag": R.uniform(1, 9), "znear": .1, "zfar": 99}}]
    many = R.randrange(1, 12)
    for k in range(many):
        n = {}
        if chance(0.85):
            n["name"] = R.choice(NAMES)
        lie(n)
        how = R.random()
        if how < 0.6:
            n["mesh"] = R.randrange(len(f.j["meshes"]) + (1 if chance(0.03) else 0))
            if chance(0.07):
                c = R.randrange(1, 6)
                a = {}
                if chance(0.9):
                    a["TRANSLATION"] = f.numbers([vec(-4, 4) for _ in range(c)], "VEC3", 5126)
                if chance(0.5):
                    a["ROTATION"] = f.numbers([turn() for _ in range(c)], "VEC4", R.choice([5126, 5120, 5122]) if chance(.3) else 5126)
                if chance(0.5):
                    a["SCALE"] = f.numbers([vec(.5, 2) for _ in range(c)], "VEC3", 5126)
                n["extensions"] = {"EXT_mesh_gpu_instancing": {"attributes": a}}
        elif how < 0.75:
            n["extensions"] = {"KHR_lights_punctual": {"light": R.randrange(3)}}
        elif how < 0.85:
            n["camera"] = R.randrange(2)
        # In the Blood version a group and a thing never have one name, in beemodelrt they may.
        if "camera" in n or "KHR_lights_punctual" in n.get("extensions", {}):
            n.pop("name", 0)
        elif "mesh" not in n and "name" in n:
            n["name"] = "Group %d" % k
        f.add("nodes", n)
    under = set()
    for k in range(1, many):
        if chance(0.5):
            f.j["nodes"][R.randrange(k)].setdefault("children", []).append(k)
            under.add(k)
    if chance(0.8):
        f.j["scenes"] = [{"nodes": [k for k in range(many) if k not in under]}] * R.choice([1, 1, 1, 2])
        f.j["scene"] = 0
    if chance(0.02):
        f.j["nodes"][-1].setdefault("children", []).append(0)
    f.j["extensions"] = {"KHR_lights_punctual": {"lights": lights}}
    for _ in range(R.choice([0, 0, 1, 2])):
        a = {"channels": [], "samplers": []}
        for _ in range(R.randrange(1, 5)):
            t = sorted(R.uniform(0, 2) for _ in range(R.randrange(1, 6)))
            what = R.choice(["translation", "rotation", "scale", "rotation", "translation", "weights"])
            how = R.choice(["LINEAR", "LINEAR", "STEP", "CUBICSPLINE", None])
            rows = [turn() if what == "rotation" else vec(-2, 2) for _ in range(len(t) * (3 if how == "CUBICSPLINE" else 1))]
            s = {"input": f.numbers([[v] for v in t], "SCALAR", 5126), "output": f.numbers(rows, "VEC4" if what == "rotation" else "VEC3", 5126)}
            if how:
                s["interpolation"] = how
            a["samplers"].append(s)
            a["channels"].append({"sampler": len(a["samplers"]) - 1, "target": {"node": R.randrange(many), "path": what}})
        f.add("animations", a)
    if chance(0.03):
        f.j["extensionsRequired"] = [R.choice(["KHR_draco_mesh_compression", "EXT_meshopt_compression", "ACME_thing", "KHR_texture_transform"])]
    name = os.path.join(path, "g_%04d" % i)
    for k in ("images", "textures", "materials"):
        if not f.j[k]:
            del f.j[k]
    while len(f.bin) % 4:
        f.bin.append(0)
    f.j["buffers"] = [{"byteLength": len(f.bin)}]
    how = R.random()
    if how < 0.6:
        d = json.dumps(f.j, ensure_ascii=chance(0.5)).encode()
        d += b" " * (-len(d) % 4)
        open(name + ".glb", "wb").write(struct.pack("<4sIIII", b"glTF", 2, 28 + len(d) + len(f.bin), len(d), 0x4E4F534A) + d + struct.pack("<II", len(f.bin), 0x4E4942) + f.bin)
        return
    if how < 0.8:
        f.j["buffers"][0]["uri"] = "data:application/octet-stream;base64," + base64.b64encode(f.bin).decode()
    else:
        open(os.path.join(path, "beside", "data %d.bin" % i), "wb").write(f.bin)
        f.j["buffers"][0]["uri"] = "data%%20%d.bin" % i if chance(0.95) else "gone.bin"
    open(name + ".gltf", "w", encoding="utf-8").write(("\ufeff" if chance(0.1) else "") + json.dumps(f.j, indent=R.choice([None, 2])))


def harm(source, out, n):
    # Mostly the description, by whole words of it.
    for name in sorted(os.listdir(source)):
        if not name.endswith((".glb", ".gltf")):
            continue
        d = open(os.path.join(source, name), "rb").read()
        whole = name.endswith(".glb")
        head, end = (20, 20 + struct.unpack_from("<I", d, 12)[0]) if whole else (0, len(d))
        text = d[head:end]
        at = [i for i, c in enumerate(text) if 48 <= c < 58 or c in b"[]{},:\""]
        for i in range(n):
            t, more = bytearray(text), bytearray(d[end:])
            for _ in range(R.choice([1, 1, 2, 4])):
                k = R.choice(at)
                if i % 4 == 0:
                    t[k:k + 1] = R.choice([b"0", b"9", b"-1", b"99", b"4294967295", b"1e30", b"null", b"", b"{}", b"[]", b"0.5"]) if 48 <= t[min(k, len(t) - 1)] < 58 else R.choice([b"", b",", b"[", b"}"])
                elif i % 4 == 1 and 48 <= t[k] < 58:
                    t[k] = R.randrange(48, 58)
                elif i % 4 == 2:
                    for _ in range(20):
                        if len(more) > 16:
                            more[R.randrange(8, len(more))] = R.choice([0, 1, 127, 128, 255])
                elif 48 <= t[k] < 58:
                    t[k:k + 1] = b"%d" % R.randrange(300)
            t += b" " * (-len(t) % 4) if whole else b""
            e = d[:12] + struct.pack("<I", len(t)) + d[16:20] + t + more if whole else bytes(t)
            if R.random() < 0.05:
                e = e[:R.randrange(len(e))]
            stem, dot = name.rsplit(".", 1)
            open(os.path.join(out, "%s_%03d.%s" % (stem, i, dot)), "wb").write(e)


if __name__ == "__main__":
    if sys.argv[1] == "make":
        os.makedirs(os.path.join(sys.argv[2], "beside"), exist_ok=True)
        for i in range(int(sys.argv[3])):
            scene(sys.argv[2], i)
    else:
        harm(sys.argv[2], sys.argv[3], int(sys.argv[4]))
