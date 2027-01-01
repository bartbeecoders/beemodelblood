#!/usr/bin/env python3
"""Stands in for kmd-generate in the tests: it answers as that does with --server, and its person walks ahead and lifts an arm.

Put as engine/bin/kmd-generate into a folder that BEE_MOTION names. What it was asked goes into asked.txt of that folder."""
import os, struct, sys, time

def main():
    assert sys.argv[1] == "--server" and len(sys.argv) == 4, sys.argv
    assert os.path.isfile(sys.argv[2]) and os.path.isfile(sys.argv[3]), sys.argv
    home = os.path.dirname(sys.argv[2])
    log = open(os.path.join(home, "asked.txt"), "a")
    print("started", file=log, flush=True)
    for line in sys.stdin:
        f = line.rstrip("\n").split("\t")
        assert len(f) >= 6 and len(f) % 2 == 0, f
        parts = [(int(f[i]), open(f[i + 1]).read()) for i in range(4, len(f), 2)]
        print(f[0], f[1], f[2], " | ".join(f"{n} {t}" for n, t in parts), file=log, flush=True)
        words = " ".join(t for _, t in parts)
        if "refuses" in words:
            print("ERR\tit doesn't want to", flush=True)
            continue
        if "dies" in words: sys.exit("out of memory")
        time.sleep(1)
        n = sum(k for k, _ in parts)
        os.makedirs(f[3], exist_ok=True)
        with open(os.path.join(f[3], "root_positions.f32"), "wb") as o:
            for t in range(n): o.write(struct.pack("<3f", 0.0, 1.006, t / 30.0))
        with open(os.path.join(f[3], "local_rotations_xyzw.f32"), "wb") as o:
            for t in range(n):
                for j in range(30): o.write(struct.pack("<4f", *((0.0, 0.0, 0.7071, 0.7071) if j == 11 else (0.0, 0.0, 0.0, 1.0))))
        print(f"OK\t{n}\t30", flush=True)
main()
