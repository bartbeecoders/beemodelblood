"""compare.py A B: whether two folders hold the same files. Turns and colours of the Zig version's files may differ in
their last bits, as each language has a sine of its own."""
import os
import sys


def nearly(x, y):
    # But for the sum, which is the last 8 bytes. A number's low byte comes first, so that one differs first.
    x, y, at = x[:-8], y[:-8], 0
    if len(x) != len(y): return False
    while at < len(x):
        if x[at] == y[at]: at += 1; continue
        if abs(int.from_bytes(x[at:at + 4], "little") - int.from_bytes(y[at:at + 4], "little")) > 4: return False
        at += 4
    return True


a, b = sys.argv[1:3]
if sorted(os.listdir(a)) != sorted(os.listdir(b)): sys.exit("they don't hold the same files")
same = close = bad = read = 0
for name in sorted(os.listdir(a)):
    x, y = (open(os.path.join(d, name), "rb").read() for d in (a, b))
    read += not name.endswith(".txt")
    if x == y: same += 1; continue
    said = os.path.join(a, name + ".txt")
    if os.path.exists(said) and open(said).read().startswith("old true") and nearly(x, y): close += 1; continue
    bad += 1
    if bad <= 10: print("differs:", name)
print(f"{read} files read and written: {same - (len(os.listdir(a)) - read)} the same, {close} but for last bits, {bad} differ")
sys.exit(bad != 0)
