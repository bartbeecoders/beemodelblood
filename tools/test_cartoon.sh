#!/usr/bin/env bash
# Tries the cartoon look in BeeModel by scripts, without a window: the panel, the menu, files, the 3D view, and pictures.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# How many pixels of a part of a picture (from x, y to x, y) are nearly this colour; or how far two pictures are apart, of 255.
many() { python3 -I - "$@" <<'P'
import sys
d = open(sys.argv[1], 'rb').read(); a = d.split(b'\n', 3); w, h = map(int, a[1].split()); p = a[3]
x0, y0, x1, y1 = map(int, sys.argv[2:6]); c = [int(v) for v in sys.argv[6:9]]; n = 0
for y in range(y0, min(y1, h)):
    for x in range(x0, min(x1, w)):
        i = (y * w + x) * 3
        if all(abs(p[i + k] - c[k]) < 6 for k in range(3)): n += 1
print(n)
P
}
apart() { python3 -I - "$1" "$2" <<'P'
import sys, zlib, struct
def read(n):
    d = open(n, 'rb').read(); at = 8; z = b''
    while at < len(d):
        k, t = struct.unpack('>I4s', d[at:at + 8]); b = d[at + 8:at + 8 + k]; at += 12 + k
        if t == b'IHDR': w, h = struct.unpack('>II', b[:8])
        if t == b'IDAT': z += b
    z = zlib.decompress(z); out = []
    for y in range(h):
        r = z[y * (w * 3 + 1):(y + 1) * (w * 3 + 1)]; last = [0, 0, 0]
        for x in range(w * 3): last[x % 3] = (last[x % 3] + r[x + 1]) & 255; out.append(last[x % 3])
    return out
a, b = read(sys.argv[1]), read(sys.argv[2]); assert len(a) == len(b)
print(round(1000 * sum(abs(p - q) for p, q in zip(a, b)) / len(a)))
P
}

look='run select.object name=Sphere; run app.tab name=Material; wait 1'
said="$(do_it --size 1400x1100 --do "$look; dump; reveal Cartoon look; click Cartoon look; wait 1; dump; run material.list; click Steps; wait 1; click 5; wait 1; run material.list; click Not drawn; wait 1; run material.list; key ctrl+z; run material.list")"
has 'menu "Steps" None'; has 'menu "Steps" 3'; has 'slider "Darkest step" 0.35'; has 'number "Ink line" 4.000'
(( $(grep -c 'steps=5 darkest=0.350 ink=4.000' <<<"$said") == 2 )) || fail "no five steps, or undo doesn't bring them back: $said"
(( $(grep -c '^"Sphere".* steps=' <<<"$said") == 3 )) || fail "it stays drawn: $said"
said="$(do_it --size 1400x1100 --do "$look; run object.set steps=2 ink=7 ink_color=1,0,0; wait 1; reveal Like this for all; click Like this for all; wait 1; run select.all; run material.list; key ctrl+s; type ~/toon; key Enter; wait 1; click Render; wait 1; click Cartoon look for all; wait 1; run material.list")"
n="$(grep -c 'slot=1' <<<"$said")"
(( $(grep -c 'steps=2 darkest=0.350 ink=7.000 ink_color=1.000,0.000,0.000' <<<"$said") * 2 == n && n > 6 )) || fail "not all are drawn alike, or not lit again: $said"
said="$(do_it toon.bee --do "run select.all; run material.list")"
(( $(grep -c 'ink=7.000 ink_color=1.000,0.000,0.000' <<<"$said") * 2 == n )) || fail "the file doesn't keep it: $said"
echo "ok: the panel, the menu, undo and files"

# A white cube before nothing, from the front: a square of one colour with a red frame, a twelfth of it broad at most.
cube='run select.all; run object.delete; run object.add kind=Cube size=2,2,2 color=1,1,1; run object.set steps=3 darkest=0.5 ink=20 ink_color=1,0,0; run select.none; run app.fill; run view.grid; run view.front; run view.flat'
said="$(do_it --size 700x640 --do "$cube; run view.shading kind=Material; bench 2; shot a.ppm; run view.shading kind=Solid; bench 2; shot b.ppm; run view.shading kind=Material; run select.all; run object.set ink=0; run select.none; bench 2; shot c.ppm")"
red="$(many a.ppm 0 80 700 640 255 0 0)"; solid="$(many b.ppm 0 80 700 640 255 0 0)"; bare="$(many c.ppm 0 80 700 640 255 0 0)"
(( red > 600 && red < 1500 && solid == 0 && bare == 0 )) || fail "lines in the view: $red, in Solid $solid, without ink $bare; $said"
echo "ok: the 3D view shows steps and lines, and only where materials show"

{
    said="$(do_it --still --do "run material.cartoon all=true steps=4 ink=8; run render.set width=200 height=112 samples=16 film=Standard; run render.start device=CPU; run render.save path=~/cpu.png; run render.start device=GPU; run render.told; run render.save path=~/gpu.png; run render.set samples=4; run render.start device=CPU; run render.save path=~/few.png; run material.cartoon all=true off=true; run render.start device=CPU; run render.save path=~/lit.png")"
    few="$(apart cpu.png few.png)"; lit="$(apart cpu.png lit.png)"
    (( few < 1500 && lit > 8000 )) || fail "grain, or no cartoon: $few and $lit thousandths; $said"
    if grep -q "on the graphics card" <<<"$said"; then
        d="$(apart cpu.png gpu.png)"; (( d < 100 )) || fail "the graphics card draws otherwise: $d thousandths of 255"
        echo "ok: pictures are drawn, and the same on the graphics card and the processor"
    else echo "ok: pictures are drawn; this graphics card follows no rays"; fi
}

said="$(do_it cartoon --size 1400x1000 --do 'wait 1; run select.object name="Mika Face"; run material.list; run render.told')"
has 'steps=3 darkest=0.350 ink=4.000'
echo "ok: the sample is drawn"
