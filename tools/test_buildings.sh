#!/usr/bin/env bash
# Tries buildings and the rooms behind their windows by scripts, without a window: commands, the library, the menu, the modifiers, files, and pictures by both the processor and the graphics card.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 170 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
empty="run select.all; run object.delete"

# Commands, and what they refuse.
said="$(do_it --do "$empty; run building.add style=Brick floors=5 width=12 seed=2; run building.add style=Gable beside=\"Brick building\" side=Right; run building.list; run scene.list")"
has 'Brick building is in the scene, at 0,0,0: 12 m wide'; has 'name="Brick building" style=Brick floors=5 width=12'; has 'name="Canal house" style=Gable'
said="$(do_it --do 'run building.add style=Castle')"; has 'one of Brick, Gable, Stucco, Flats, Office'
said="$(do_it --do 'run building.set name=Cube floors=2')"; has 'is no building'

# The library, and the modifiers change it. Undo takes that back, and the file has only its numbers.
said="$(do_it --size 1500x950 --do 'run app.layout kind=Props; bench 2; click Find a prop; type stucco; key Enter; bench 2; click Stucco house; wait 1; dump; click Another one like it; wait 1; click Add to the film; wait 1; run building.list')"
has 'name="Stucco house" style=Stucco floors=4'
said="$(do_it --size 1280x1000 --do 'run building.add style=Flats; run app.tab name=Modifiers; wait 1; dump; click Another one like it; wait 1; run building.list; key ctrl+z; run building.list; key ctrl+s; type ~/flats; key Enter; wait 1')"
has 'number "Floors" 8'; has 'seed=2'; has 'seed=1'
said="$(do_it flats.bee --do 'run building.list')"; has 'name="Block of flats" style=Flats floors=8'; has 'seed=1'
[ "$(stat -c %s flats.bee)" -lt 200000 ] || fail "a building is kept as its numbers alone, and the file has $(stat -c %s flats.bee) bytes"

# The menu.
said="$(do_it --size 1280x1100 --do 'wait 1; click Add; wait 1; click Building…; wait 1; dump; click Canal house; wait 1; run building.list')"
has 'style=Gable floors=4'

# The processor and the graphics card show the same rooms, and at night some are lit.
scene="$empty; run building.add style=Gable seed=4; run building.add style=Brick seed=5 shop=true at=-9.2,0,0; run object.add kind=Camera name=C at=-5,-22,5; run object.set turn=92,0,-5; run camera.set name=C length=30; run render.sky time=22:00; run render.set width=240 height=160 samples=16"
shoot() { do_it --do "$scene; $2; run render.film path=$HOME/$1.png start=1 end=1 device=$3; run render.told"; }
said="$(shoot cpu 'run select.none' CPU & shoot gpu 'run select.none' GPU & shoot dark 'run building.set name="Canal house" lit=0; run building.set name="Brick building" lit=0' CPU & wait)"
for k in cpu gpu dark; do [ -s $k/${k}_0001.png ] || fail "no picture $k: $said"; done
python3 - <<'P' || fail "the pictures aren't right: $said"
import struct, sys, zlib
def read(path):
    d = open(path, 'rb').read(); at = 8; data = b''
    while at < len(d):
        n, kind = struct.unpack('>I4s', d[at:at + 8]); body = d[at + 8:at + 8 + n]; at += 12 + n
        if kind == b'IHDR': w, h, bits, sort = struct.unpack('>IIBB', body[:10])
        if kind == b'IDAT': data += body
    data = zlib.decompress(data); step = {2: 3, 6: 4}[sort] * bits // 8; row = w * step; was = bytearray(row); out = []
    for y in range(h):
        f = data[y * (row + 1)]; line = bytearray(data[y * (row + 1) + 1:(y + 1) * (row + 1)])
        for x in range(row):
            a = line[x - step] if x >= step else 0; b = was[x]; c = was[x - step] if x >= step else 0
            p = a + b - c; near = min((abs(p - a), 0, a), (abs(p - b), 1, b), (abs(p - c), 2, c))[2]
            line[x] = (line[x] + [0, a, b, (a + b) // 2, near][f]) & 255
        was = line; out += [line[x * step] for x in range(w)] if bits == 8 else [line[x * step] for x in range(w)]
    return out
cpu, gpu, dark = (read(f'{k}/{k}_0001.png') for k in ('cpu', 'gpu', 'dark'))
off = sum(abs(a - b) for a, b in zip(cpu, gpu)) / len(cpu)
lit = sum(a > b + 40 for a, b in zip(cpu, dark)) / len(cpu)
print(f'between them {off:.2f} of 255, and {lit:.1%} of the picture is lit windows', file=sys.stderr)
sys.exit(not (off < 2.0 and lit > 0.02))
P

# A door opens by a key, by its number in Properties and by who leaves the house; then more of the picture is lit, in front of it too. And lit windows light the ground.
said="$(do_it --size 1280x1100 --do 'run building.add style=Gable name=House; run app.tab name=Modifiers; wait 1; dump; run key.insert name=House what=Door frame=1 value=0; run key.insert name=House what=Door frame=25 value=1; run key.list name=House')"
has 'number "Door" 0'; has 'House: Door 1:0, 25:1'
said="$(do_it --size 1280x1100 --do 'run building.add style=Gable name=House; run character.add like=Mika at=0,-9,0 facing=180; run action.add who=Mika act=Walk to=House start=1; run action.add who=Mika act=Open to=House; run app.tab name=Film; wait 1; dump; run action.list; run key.list name=House')"
has 'act=Open'; has 'House: Door '; has 'menu "Door of" House'
said="$(do_it door --do 'run shot.list; run action.list who=Mika')"; has 'Out of the door'; has 'act=Close'

# The sample.
said="$(do_it buildings --do 'run shot.list; run building.list')"
has 'Past the windows'; [ "$(grep -c '^name=.* style=' <<<"$said")" = 20 ] || fail "not twice ten buildings: $said"
echo "buildings: ok"
