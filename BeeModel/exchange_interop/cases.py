"""`make OUT N STEPS`: OBJ, STL and MTL files as other programs write them, and as nobody should, N of each and as many damaged;
half as many pictures, PNG and HDR and, if Python has them, JPEG by Pillow and EXR by OpenEXR; and what is in the STEP files of the folder STEPS, 40 times damaged for each.
`compare A B`: whether two runs found the same in them."""
import io, os, random, re, struct, sys, tempfile, zlib
try: from PIL import Image
except ImportError: Image = None
try:
    import OpenEXR
    import numpy
except ImportError: OpenEXR = None

def num(r):
    k = r.randrange(12)
    v = r.uniform(-5, 5)
    if k == 0: return str(r.randrange(-9, 9))
    if k == 1: return f"{v:.3e}"
    if k == 2: return f"{v * 10 ** r.randrange(-40, 40):.7g}"
    if k == 3: return f"{v:.17f}"
    if k == 4: return r.choice(["+1.5", ".5", "-.25", "3.", "1E2", "-0", "nan", "inf", "1e999", "0x10", "1,5", "--1", "1e", "e5", "1_0", ""])
    return f"{v:.6f}"

def obj(r):
    out, points, maps = [], 0, 0
    if r.random() < .1: out.append("\ufeff# marked")
    if r.random() < .6: out.append("mtllib " + r.choice(["a.mtl", "a b.mtl", "a.mtl b.mtl", " x.mtl "]))
    for part in range(r.randrange(1, 4)):
        if r.random() < .8: out.append(r.choice(["o ", "g ", "o\t"]) + r.choice(["Box", "a b", "", "über", "default", "x " * 40]))
        n = r.randrange(3, 12)
        for i in range(n):
            out.append("v " + " ".join(num(r) for _ in range(r.choice([3] * 8 + [4, 6, 7, 2]))))
        points += n
        if r.random() < .5:
            m = r.randrange(1, 9)
            out += ["vt " + " ".join(num(r) for _ in range(r.choice([2, 2, 2, 3, 1]))) for _ in range(m)]
            maps += m
        if r.random() < .3: out += ["vn 0 0 1"] * 2
        for i in range(r.randrange(1, 14)):
            if r.random() < .3: out.append("usemtl " + r.choice(["red", "blue", "a b", "", "grün"]))
            if r.random() < .2: out.append("s " + r.choice(["0", "1", "off", "on", "2", ""]))
            if r.random() < .1: out.append(r.choice(["# note", "l 1 2 3", "p 1", "curv 0 1", "vp 1 2", "surf 0 1 0 1 1 2", "", "cstype bezier", "call x.obj", "junk"]))
            kind, w = r.randrange(5), []
            for c in range(r.choice([3, 3, 4, 4, 5, 8, 2, 1])):
                p = r.randrange(1, points + 1)
                if r.random() < .2: p -= points + 1
                if r.random() < .02: p = r.choice([0, points + 3, -points - 2, 10 ** 12])
                t = r.randrange(1, maps + 2)
                w.append([f"{p}", f"{p}/{t}", f"{p}//1", f"{p}/{t}/1", f"{p}/"][kind])
            line = "f " + " ".join(w)
            if r.random() < .05: line = line.replace(" ", " \\\n", 2)
            out.append(line)
    end = r.choice(["\n", "\n", "\r\n", "\r"])
    return end.join(out + [""] * r.randrange(2)).encode()

def stl(r):
    n = r.randrange(0, 20)
    grid = [[r.choice([0.0, -0.0, 1.0, 2.5, r.uniform(-9, 9)]) for _ in range(3)] for _ in range(8)]
    tris = [[r.choice(grid) for _ in range(3)] for _ in range(n)]
    if r.random() < .5:
        head = r.choice([b"", b"solid x", b"COLOR=\1\2\3\4", bytes(80)]).ljust(80, r.choice([b"\0", b" "]))[:80]
        body = b"".join(struct.pack("<12fH", 0, 0, 1, *sum(t, []), r.choice([0, 0, 0x8001, 7])) for t in tris)
        return head + struct.pack("<I", n + r.choice([0] * 9 + [1, -n, 5])) + body + r.choice([b"", b"", b"more"])
    out = ["solid " + r.choice(["", "thing", "a b"])]
    for t in tris:
        out.append("facet normal 0 0 1\n outer loop")
        out += ["  vertex " + " ".join(num(r) if r.random() < .1 else repr(v) for v in p) for p in t]
        out.append(" endloop\nendfacet")
        if r.random() < .05: out.append("endsolid\nsolid second")
    out.append("endsolid")
    t = r.choice(["\n", "\r\n"]).join(out)
    return (t.upper() if r.random() < .1 else t).encode()

def mtl(r):
    out = []
    for m in range(r.randrange(0, 5)):
        out.append("newmtl " + r.choice(["red", "blue", "a b", "", "red"]))
        for i in range(r.randrange(0, 7)):
            k = r.choice(["Kd", "Kd", "Ke", "Pm", "Pr", "d", "Tr", "Ni", "map_Kd", "Ks", "kd"])
            out.append(k + " " + (r.choice(["a.png", "-s 1 1 1 a b.png", ""]) if k == "map_Kd" else " ".join(num(r) for _ in range(r.choice([1, 3])))))
    return "\n".join(out).encode()

def png(r):
    """Of every kind that there is, with every way to tell a row by what is around it."""
    kind, depth = r.choice([(0, 1), (0, 2), (0, 4), (0, 8), (0, 16), (2, 8), (2, 16), (3, 1), (3, 2), (3, 4), (3, 8), (4, 8), (4, 16), (6, 8), (6, 16)])
    w, h, woven = r.randrange(1, 40), r.randrange(1, 40), r.random() < .3
    bits = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[kind] * depth
    raw = b""
    for x, y, dx, dy in [(0, 0, 8, 8), (4, 0, 8, 8), (0, 4, 4, 8), (2, 0, 4, 4), (0, 2, 2, 4), (1, 0, 2, 2), (0, 1, 1, 2)] if woven else [(0, 0, 1, 1)]:
        a, b = -(-max(w - x, 0) // dx), -(-max(h - y, 0) // dy)
        if a: raw += b"".join(bytes([r.randrange(5)]) + bytes(r.choice([0, 1, 7, 255, r.randrange(256)]) for _ in range((a * bits + 7) // 8)) for _ in range(b))
    part = lambda n, d: struct.pack(">I", len(d)) + n + d + struct.pack(">I", zlib.crc32(n + d))
    z = zlib.compress(raw, r.randrange(10))
    if r.random() < .1: z += b"more"
    if r.random() < .05: z = zlib.compress(raw[:-1])
    k = r.randrange(len(z))
    out = b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", w, h, depth, kind, 0, 0, woven))
    if kind == 3: out += part(b"PLTE", bytes(r.randrange(256) for _ in range(3 * r.choice([1 << depth, 1 << depth, 1]))))
    if r.random() < .4: out += part(b"tRNS", {0: struct.pack(">H", r.choice([0, 1, 255])), 2: struct.pack(">HHH", *[r.choice([0, 1, 255])] * 3)}.get(kind, bytes(r.randrange(256) for _ in range(r.randrange(9)))))
    if r.random() < .2: out += part(r.choice([b"tEXt", b"gAMA", b"CgBI"]), b"some")
    return out + part(b"IDAT", z[:k]) + part(b"IDAT", z[k:]) + part(b"IEND", b"")

def jpeg(r):
    w, h = r.randrange(1, 70), r.randrange(1, 70)
    kind = r.choice(["RGB", "RGB", "RGB", "L", "CMYK"] if r.random() < .2 else ["RGB", "L"])
    small = Image.frombytes(kind, (4, 4), bytes(r.randrange(256) for _ in range(16 * len(kind) if kind != "L" else 16)))
    out = io.BytesIO()
    more = {} if kind != "RGB" else {"subsampling": r.choice(["4:4:4", "4:2:2", "4:2:0", "4:1:1"])}
    if r.random() < .3: more["restart_marker_blocks"] = r.randrange(1, 9)
    small.resize((w, h), Image.BICUBIC).save(out, "JPEG", quality=r.randrange(5, 100), progressive=r.random() < .5, optimize=r.random() < .3, **more)
    return out.getvalue()

def hdr(r):
    w, h = r.choice([r.randrange(1, 12), r.randrange(8, 300)]), r.randrange(1, 20)
    out = b"#?RADIANCE\n" + r.choice([b"", b"# by hand\n"]) + r.choice([b"FORMAT=32-bit_rle_rgbe\n"] * 9 + [b"FORMAT=32-bit_rle_xyze\n"]) + b"EXPOSURE=1\n\n" + r.choice([b"-Y %d +X %d\n"] * 9 + [b"+Y %d +X %d\n"]) % (h, w)
    how = r.randrange(3)
    for y in range(h):
        row = [bytes(r.randrange(2, 256) for _ in range(4))]
        while len(row) < w: row.append(row[-1] if r.random() < .8 else bytes(r.randrange(2, 256) for _ in range(4)))
        if how == 0 or how == 2 and w < 8: out += b"".join(row)
        elif how == 1:
            i = 0
            while i < w:
                n = 1
                while i + n < w and row[i + n] == row[i]: n += 1
                out += row[i]
                k = n - 1
                while k: out, k = out + bytes([1, 1, 1, k & 255]), k >> 8
                i += n
        else:
            out += bytes([2, 2, w >> 8, w & 255])
            for k in range(4):
                line, i = bytes(p[k] for p in row), 0
                while i < w:
                    n = 1
                    while i + n < w and n < 127 and line[i + n] == line[i]: n += 1
                    if n > 2: out += bytes([128 + n, line[i]])
                    else: n = min(w - i, r.randrange(1, 129)); out += bytes([n]) + line[i:i + n]
                    i += n
    return out

def exr(r):
    parts = []
    many = r.choice([1, 1, 1, 2, 3])
    for part in range(many):
        w, h = r.randrange(1, 90), r.randrange(1, 90)
        n = numpy.random.default_rng(r.randrange(1 << 30))
        names = r.choice([["R", "G", "B"]] * 4 + [["R", "G", "B", "A", "Z"], ["Y"], ["ViewLayer.Combined.R", "ViewLayer.Combined.G", "ViewLayer.Combined.B", "ViewLayer.Depth.Z"], ["a.r", "a.g", "a.b", "R", "G", "B"], ["Depth", "id"]])
        channels = {}
        smooth = r.random() < .6
        for name in names:
            kind = r.choice([numpy.float16] * 3 + [numpy.float32] * 2 + [numpy.uint32]) if r.random() < .3 else (numpy.float16 if part % 2 == 0 else numpy.float32)
            y, x = numpy.mgrid[0:h, 0:w]
            v = numpy.sin(x * n.uniform(0, .3) + n.uniform(0, 6)) * numpy.cos(y * n.uniform(0, .3)) + 1 if smooth else n.random((h, w)) * 10.0 ** n.integers(-3, 4)
            if r.random() < .2: v = v - 1
            v = numpy.array(v if kind != numpy.uint32 else abs(v) * 9, kind)
            if kind != numpy.uint32 and r.random() < .1: v[n.integers(h), n.integers(w)] = r.choice([numpy.inf, -numpy.inf, numpy.nan, 6e4, 1e-7])
            channels[name] = OpenEXR.Channel(name, v)
        pack = r.choice([OpenEXR.NO_COMPRESSION, OpenEXR.RLE_COMPRESSION, OpenEXR.ZIPS_COMPRESSION, OpenEXR.ZIP_COMPRESSION, OpenEXR.PIZ_COMPRESSION, OpenEXR.PIZ_COMPRESSION, OpenEXR.PXR24_COMPRESSION, OpenEXR.B44_COMPRESSION, OpenEXR.B44A_COMPRESSION, OpenEXR.DWAA_COMPRESSION, OpenEXR.DWAB_COMPRESSION])
        header = {"compression": pack, "type": OpenEXR.scanlineimage, "displayWindow": ((0, 0), (89, 89))}
        if r.random() < .3: header |= {"type": OpenEXR.tiledimage, "tiles": OpenEXR.TileDescription()}; header["tiles"].xSize, header["tiles"].ySize = r.randrange(1, 40), r.randrange(1, 40)
        if r.random() < .2:
            x, y = r.randrange(-50, 50), r.randrange(-50, 50)
            header["dataWindow"] = ((x, y), (x + w - 1, y + h - 1))
        if many > 1: header["name"] = f"part{part}"
        parts.append(OpenEXR.Part(header, channels, f"part{part}"))
    with tempfile.TemporaryDirectory() as t:
        OpenEXR.File(parts).write(t + "/a.exr")
        return open(t + "/a.exr", "rb").read()

def hurt(r, d):
    d = bytearray(d)
    for i in range(r.randrange(1, 6)):
        if not d: break
        a = r.randrange(len(d))
        k = r.randrange(5)
        if k == 0: d[a] = r.randrange(256)
        elif k == 1: del d[a:a + r.randrange(1, 9)]
        elif k == 2: d[a:a] = bytes(r.choice(b"/- \n\r\\f0123456789.e") for _ in range(r.randrange(1, 5)))
        elif k == 3 and r.random() < .3: del d[a:]
        else: d[a:a] = d[r.randrange(len(d)):][:20]
    return bytes(d)

def hurt_step(r, d):
    lines = d.split(b";\n")
    for _ in range(r.choice([1, 1, 2, 4, 12])):
        k, j = r.randrange(9), r.randrange(len(lines))
        l = lines[j]
        nums = [m.span() for m in re.finditer(rb"(?<=[(,])-?\d+\.\d*(E[-+]?\d+)?", l)]
        refs = [m.span() for m in re.finditer(rb"#\d+", l)][1:]
        if k == 0: l = b""
        if k == 1: p = r.randrange(len(l) + 1); l = l[:p] + bytes([r.randrange(256)]) + l[p + 1:]
        if k in (2, 3) and nums:
            a, b = r.choice(nums)
            l = l[:a] + r.choice([b"0.", b"-1.", b"1.E300", b"1.E-300", b"3.", b"1.E9", b"$", b"nan", b"-0.", b"2"]) + l[b:]
        if k in (4, 5) and refs:
            a, b = r.choice(refs)
            l = l[:a] + b"#%d" % r.randrange(1, len(lines)) + l[b:]
        if k == 6: l = l.replace(b".T.", b".F.", 1) if b".T." in l else l.replace(b".F.", b".T.", 1)
        if k == 7: l = l[:r.randrange(len(l) + 1)]
        if k == 8: l = l.replace(b",", r.choice([b"", b",,", b",(", b"),"]), 1)
        lines[j] = l
    return b";\n".join(lines)

def number(t): return struct.unpack("<f", struct.pack("<I", int(t)))[0]
def nearly(a, b):
    """The same but for the last bits of places in STEP: cosines and roots needn't be rounded alike."""
    a, b = a.decode("utf8", "replace").split("\n"), b.decode("utf8", "replace").split("\n")
    if ".step" not in a[0] or len(a) != len(b): return False
    for x, y in zip(a, b):
        p, q = x.split(" "), y.split(" ")
        if x == y: continue
        if p[0] not in ("points", "looks", "matrix") or len(p) != len(q): return False
        p, q = ([number(v) for v in l[1:]] for l in (p, q))
        most = max(map(abs, p))
        if not all(abs(u - v) <= most * 1e-5 for u, v in zip(p, q)): return False
    return True

if sys.argv[1] == "make":
    r = random.Random(5)
    for i in range(int(sys.argv[3])):
        for end, make in (("obj", obj), ("stl", stl), ("mtl", mtl)):
            whole = make(r)
            open(f"{sys.argv[2]}/{i:05}.{end}", "wb").write(whole)
            open(f"{sys.argv[2]}/{i:05} hurt.{end}", "wb").write(hurt(r, whole))
    p = random.Random(6)
    for i in range(int(sys.argv[3]) // 2):
        for make in [png, hdr] + [jpeg] * bool(Image) + [exr] * bool(OpenEXR):
            whole = make(p)
            open(f"{sys.argv[2]}/{i:05} {make.__name__}.pic", "wb").write(whole)
            open(f"{sys.argv[2]}/{i:05} {make.__name__} hurt.pic", "wb").write(hurt(p, whole))
    if not Image: print("no JPEG files: Python has no Pillow")
    if not OpenEXR: print("no EXR files: Python has no OpenEXR (pip install OpenEXR)")
    for name in sorted(os.listdir(sys.argv[4])):
        d = open(f"{sys.argv[4]}/{name}", "rb").read()
        end = b"END-ISO-10303-21;\n"
        for n, one in enumerate(f for f in d.split(end) if b"DATA;" in f):
            open(f"{sys.argv[2]}/{name[:-5]} {n}.step", "wb").write(one.lstrip() + end)
            for i in range(40): open(f"{sys.argv[2]}/{name[:-5]} {n} hurt {i}.step", "wb").write(hurt_step(r, one.lstrip() + end))
else:
    a, b = (open(p, "rb").read().split(b"== ")[1:] for p in sys.argv[2:4])
    bad = [i for i in range(min(len(a), len(b))) if a[i] != b[i]]
    near = [i for i in bad if nearly(a[i], b[i])]
    bad = [i for i in bad if i not in near]
    # A damaged STEP file can put a point just on the seam of a surface, where the last bit decides on which side it is, and with
    # it what becomes of the face, in both alike. So a few of them may differ.
    seam = [i for i in bad if re.match(rb"[^\n]* hurt \d+\.step\n", a[i])]
    few = sum(bool(re.match(rb"[^\n]* hurt \d+\.step\n", x)) for x in a) // 100
    if len(seam) <= few: bad = [i for i in bad if i not in seam]
    # Of a damaged EXR the packed bytes can end in the middle of the last number: beemodelrt gives those up, and here it is read.
    short = [i for i in bad if re.match(rb"[^\n]* exr hurt\.pic\n", a[i]) and b"\nno: " in a[i] and b"\nno: " not in b[i]]
    some = sum(bool(re.match(rb"[^\n]* exr hurt\.pic\n", x)) for x in a) // 200
    if len(short) <= some: bad = [i for i in bad if i not in short]
    read = sum(b"\nno: " not in x for x in a)
    print(f"{len(a)} files, {read} of them read, {len(bad)} differ, {len(near)} only in the last bits of a place, and {len(seam)} damaged STEP files (of which {few} may) and {len(short)} damaged EXR files (of which {some} may)")
    for i in bad[:5]: print(a[i][:600], b[i][:600], sep="\n  -- and --\n")
    sys.exit(len(a) != len(b) or bool(bad) or not a)
