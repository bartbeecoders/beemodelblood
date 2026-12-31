# For tools/test_blender.sh:
#   cases.py harm IN OUT N       copies of the unpacked Blender files in IN, damaged in N ways each
#   cases.py compare A B MOST    whether two dumps say the same, but for MOST in a hundred files: words exactly, numbers to a
#                                hundred thousandth
import bisect
import math
import os
import random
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


def compare(a, b):
    a, b = parts(a), parts(b)
    if list(a) != list(b):
        sys.exit("not the same files")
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
    print("%d files: %d the same to the last bit, %d but for rounding, %d otherwise; %d of them can't be read" % (len(a), exact, near, len(bad), refused))
    for n, (x, y) in bad[:12]:
        print("%s\n  rattle: %s\n  blood:  %s" % (n, x[:300], y[:300]))
    return bad


if __name__ == "__main__":
    if sys.argv[1] == "harm":
        harm(sys.argv[2], sys.argv[3], int(sys.argv[4]))
    else:
        bad = compare(sys.argv[2], sys.argv[3])
        sys.exit(1 if len(bad) > int(sys.argv[4]) * 0.01 * len(parts(sys.argv[2])) else 0)
