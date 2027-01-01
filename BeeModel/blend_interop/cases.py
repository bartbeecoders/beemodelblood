# For tools/test_blender.sh:
#   cases.py harm IN OUT N       copies of the unpacked Blender files in IN, damaged in N ways each
#   cases.py exports A B [MOST]  whether two folders of files for other programs are the same, but for rounding and MOST in a hundred
#   cases.py compare A B MOST    whether two dumps say the same, but for MOST in a hundred files: words exactly, numbers to a
#                                hundred thousandth
import array
import bisect
import json
import math
import os
import random
import re
import struct
import sys


def harm(source, out, n):
    r = random.Random(7)
    for name in sorted(os.listdir(source)):
        if not name.endswith(".blend"):
            continue
        d = open(os.path.join(source, name), "rb").read()
        # Where blocks begin and end, and where the layouts are, is what damage tries most.
        head = 17 if d[7:8] != b"-" else 12
        size = 32 if head == 17 else 24
        blocks, at, end = [], head, len(d)
        while at + size <= len(d):
            long = struct.unpack_from("<q" if size == 32 else "<i", d, at + (16 if size == 32 else 4))[0]
            blocks.append(at)
            if d[at:at + 4] == b"DNA1":
                end = at
            if d[at:at + 4] == b"ENDB" or long < 0:
                break
            at += size + long
        for i in range(n):
            e = bytearray(d)
            if i % 6 == 0:
                del e[r.randrange(len(e)):]
            # Mostly only what is in the blocks, or else hardly any could be read any more.
            rough = r.random() < 0.15
            last = len(e) if rough else min(end, len(e))
            for _ in range(r.choice([1, 2, 5, 20, 200, 1000])):
                if last < 64:
                    break
                near = r.choice(blocks) + r.randrange(size) if rough and r.random() < 0.15 else r.randrange(last - 8)
                if not rough:
                    k = bisect.bisect_right(blocks, near + 8) - 1
                    if near < blocks[max(k, 0)] + size:
                        continue
                a, b = min(near, len(e) - 9), r.randrange(len(e) - 8)
                if i % 3 == 0:
                    e[a & ~7:(a & ~7) + 8] = e[b & ~7:(b & ~7) + 8]
                elif i % 3 == 1:
                    e[a] = r.randrange(256)
                else:
                    e[a & ~3:(a & ~3) + 4] = r.choice([b"\0\0\0\0", b"\xff\xff\xff\xff", b"\0\0\x80\x3f", b"\1\0\0\0", b"\0\0\xc0\x7f", b"\xff\xff\xff\x7f", struct.pack("<i", r.randrange(12))])
            open(os.path.join(out, "%s_%04d.blend" % (name[:-6], i)), "wb").write(e)


def value(word):
    return struct.unpack("<f", struct.pack("<I", int(word[1:])))[0]


def alike(a, b):
    if a == b:
        return True
    x, y = a.split(" "), b.split(" ")
    if len(x) != len(y):
        return False
    # Numbers of one line are as exact as the largest of them.
    most = 1e-3
    for p, q in zip(x, y):
        if p == q:
            continue
        if not (p.startswith("~") and q.startswith("~")):
            return False
        for w in (p, q):
            v = value(w)
            if math.isfinite(v):
                most = max(most, abs(v))
    for w in x:
        if w.startswith("~") and w[1:].isdigit() and math.isfinite(value(w)):
            most = max(most, abs(value(w)))
    return all(p == q or abs(value(p) - value(q)) <= 1e-5 * most for p, q in zip(x, y))


def parts(path):
    out, name = {}, ""
    for line in open(path, encoding="utf-8", errors="replace", newline="\n").read().split("\n"):
        if line.startswith("== "):
            name = line
            out[name] = []
        elif name:
            out[name].append(line)
    return out


def compare(a, b, known=None):
    a, b = parts(a), parts(b)
    # beemodelrt takes only the first of several movements of the same things; BeeModel all of them, one after another, so those have nothing to be compared with.
    more = [n for n in a if any("other movements of the same things" in l for l in a[n]) and not any("other movements of the same things" in l for l in b.get(n, []))]
    # Their scenes differ for the same reason: which ones those are is kept beside what was read.
    if known:
        names = {l.split()[1] for l in open(known, encoding="utf-8") if l.strip()}
        more = [n for n in a if n.split()[1].removesuffix(".bee") in names]
    for n in more:
        a.pop(n), b.pop(n, None)
    # One that only the other could make something of is another result.
    for x, y in ((a, b), (b, a)):
        for name in x:
            y.setdefault(name, ["not there"])
    exact = near = refused = 0
    bad = []
    for n in a:
        refused += any(l.startswith("no: ") for l in a[n])
        if a[n] == b[n]:
            exact += 1
        elif len(a[n]) == len(b[n]) and all(alike(x, y) for x, y in zip(a[n], b[n])):
            near += 1
        else:
            bad.append((n, next(((x, y) for x, y in zip(a[n], b[n]) if not alike(x, y)), ("%d lines" % len(a[n]), "%d lines" % len(b[n])))))
    print("%d files: %d the same to the last bit, %d but for rounding, %d otherwise; %d of them can't be read%s" % (len(a), exact, near, len(bad), refused, "; and %d with several movements" % len(more) if more else ""))
    for n, (x, y) in bad[:12]:
        print("%s\n  rattle: %s\n  blood:  %s" % (n, x[:300], y[:300]))
    return bad, more


def numbers_near(p, q, most):
    return len(p) == len(q) and all(x == y or abs(x - y) <= 2e-5 * most for x, y in zip(p, q))


def same_json(a, b):
    if isinstance(a, dict):
        return isinstance(b, dict) and list(a) == list(b) and all(same_json(a[k], b[k]) for k in a)
    if isinstance(a, list):
        return isinstance(b, list) and len(a) == len(b) and all(same_json(x, y) for x, y in zip(a, b))
    if isinstance(a, (int, float)) and isinstance(b, (int, float)) and not isinstance(a, bool):
        return numbers_near([a], [b], max(1, abs(a)))
    return a == b


def same_file(a, b, end):
    # Numbers to about a hundred thousandth, all else as it is.
    if end in ("obj", "mtl", "step"):
        n = re.compile(rb"-?\d+\.?\d*(?:[eE]-?\d+)?")
        if n.sub(b"0", a) != n.sub(b"0", b):
            return False
        for x, y in zip(a.split(b"\n"), b.split(b"\n")):
            if x.startswith(b"FILE_NAME"):  # When it was written.
                continue
            if x != y:
                p, q = [[float(v) for v in n.findall(l)] for l in (x, y)]
                if not numbers_near(p, q, max([1e-3 if end != "step" else 1.0] + [abs(v) for v in p])):
                    return False
        return True
    if end == "stl":
        if len(a) != len(b):
            return False
        rows = [[struct.unpack_from("<12f", d, k) for k in range(84, len(d), 50)] for d in (a, b)]
        # A triangle with hardly an area looks anywhere.
        return all(numbers_near(p[3:], q[3:], max([1e-3] + [abs(v) for v in p[3:]])) for p, q in zip(*rows))
    (j, x), (k, y) = [(json.loads(d[20:20 + struct.unpack_from("<I", d, 12)[0]]), d[28 + struct.unpack_from("<I", d, 12)[0]:]) for d in (a, b)]
    p, q = in_order(j, x), in_order(k, y)
    if not same_json(j, k) or len(p) != len(q):
        return False
    for (kind, v), (_, w) in zip(p, q):
        if kind != 5126:
            if v != w:
                return False
            continue
        v, w = array.array("f", v), array.array("f", w)
        if v != w and not numbers_near(v, w, max([1.0] + [abs(n) for n in v])):
            return False
    return True


def in_order(j, x):
    # Where the numbers lie in a GLB is nobody's business: they get their places by who asks for them first. Gives them, with what kind they are.
    lists, views, out, seen = j.pop("accessors"), j.pop("bufferViews"), [], {}

    def view(k):
        return x[views[k]["byteOffset"]:views[k]["byteOffset"] + views[k]["byteLength"]]

    def taken(at, key):
        k = at[key]
        if k not in seen:
            seen[k] = len(out)
            out.append((lists[k]["componentType"], view(lists[k]["bufferView"])))
            j.setdefault("lists", []).append({n: v for n, v in lists[k].items() if n != "bufferView"})
        at[key] = seen[k]

    for m in j.get("meshes", []):
        for r in m["primitives"]:
            for key in r["attributes"]:
                taken(r["attributes"], key)
            taken(r, "indices")
    for m in j.get("animations", []):
        for r in m["samplers"]:
            taken(r, "input"), taken(r, "output")
    for i in j.get("images", []):
        out.append((0, view(i.pop("bufferView"))))
    return out


def exports(a, b, more, boned=False):
    told = [open(os.path.join(d, "told"), encoding="utf-8").read() for d in (a, b)]
    names = [sorted(set(os.listdir(d)) - {"told"}) for d in (a, b)]
    # With bones BeeModel's GLB has those and how they bend it, and beemodelrt's only how it is bent at one moment.
    if boned:
        told = [re.sub(r"(?m)^(== .* glb\n).*$", r"\1", t) for t in told]
        names = [[n for n in l if not n.endswith(".glb")] for l in names]
    bad = [x for x in zip(*[t.split("\n") for t in told]) if x[0] != x[1]]
    if names[0] != names[1]:
        bad += [("files", n) for n in set(names[0]) ^ set(names[1])]
    exact = near = 0
    for n in set(names[0]) & set(names[1]):
        x, y = [open(os.path.join(d, n), "rb").read() for d in (a, b)]
        if x == y:
            exact += 1
        elif same_file(x, y, n.rsplit(".", 1)[1]):
            near += 1
        else:
            bad.append((n, "%d and %d bytes" % (len(x), len(y))))
    print("%d files: %d the same to the last bit, %d but for rounding, %d otherwise" % (len(names[0]), exact, near, len(bad)))
    for x in bad[:more]:
        print("  %s\n    %s" % (x[0][:300], x[1][:300]))
    return bad


if __name__ == "__main__":
    if sys.argv[1] == "exports":
        most = float(sys.argv[4]) if len(sys.argv) > 4 else 0
        sys.exit(1 if len(exports(sys.argv[2], sys.argv[3], 12, len(sys.argv) > 5)) > most * 0.01 * len(os.listdir(sys.argv[2])) else 0)
    if sys.argv[1] == "harm":
        harm(sys.argv[2], sys.argv[3], int(sys.argv[4]))
    else:
        known = sys.argv[5] if len(sys.argv) > 5 else None
        bad, more = compare(sys.argv[2], sys.argv[3], known)
        if not known:
            open(sys.argv[3] + ".more", "w", encoding="utf-8").write("\n".join(more))
        sys.exit(1 if len(bad) > int(sys.argv[4]) * 0.01 * len(parts(sys.argv[2])) else 0)
