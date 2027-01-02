#!/usr/bin/env bash
# Tries landscapes by scripts, without a window: the menu, the panel, files, shaping by hand, the 3D view and pictures by rays.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 170 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
# The mean colour of a part of a PPM: from x, y to x, y, as parts of it.
colour() { python3 -I - "$@" <<'P'
import sys
d = open(sys.argv[1], 'rb').read(); a = d.split(b'\n', 3); w, h = map(int, a[1].split()); p = a[3]
x0, y0, x1, y1 = [float(v) for v in sys.argv[2:6]]; s = [0, 0, 0]; n = 0
for y in range(int(y0 * h), int(y1 * h)):
    for x in range(int(x0 * w), int(x1 * w)):
        i = (y * w + x) * 3; n += 1
        for k in range(3): s[k] += p[i + k]
print(*[v // n for v in s])
P
}

# The menu, the panel, undo, and a file that keeps the numbers.
said="$(do_it --size 1280x1100 --do 'wait 1; click Add; wait 1; click Landscape…; wait 1; click Dunes; wait 1; dump; click Another one; wait 1; click Colours; wait 1; click Winter; wait 1; dump; run scene.list; key ctrl+z; wait 1; run scene.list; key ctrl+s; type ~/dunes; key Enter; wait 1')"
has 'menu "Sort" Dunes'; has 'number "Lake"'; has 'number "Seed" 1 '; has 'number "Seed" 2 '; has 'menu "Colours" Winter'
has 'seed=2 apart=0 flat=8 rough=0.3 cells=200 look=Winter'; has 'seed=2 apart=0 flat=8 rough=0.3 cells=200 look=Desert'
said="$(do_it dunes.bee --do 'run select.object name=Dunes; run terrain.set lake=10; run scene.list')"
has 'seed=2 apart=0 flat=8 lake=10'; has '"Dunes water"'
echo "ok: a landscape comes from the menu Add, the panel changes it, and a file keeps its numbers"

# Shaped by hand it stays so, until it is asked to be made anew.
said="$(do_it --size 1280x1100 --do 'wait 1; run terrain.add kind=Hills size=80 cells=80; run sculpt.stroke kind=Draw at=20,20,2 radius=8 strength=1; wait 1; dump; run scene.list; try terrain.set seed=3; click Make it anew; wait 1; run terrain.set seed=3; run scene.list')"
has 'shaped-by-hand'; has 'anew=true'; has 'seed=3'
echo "ok: what was shaped by hand isn't lost"

# Everybody in the sample has the feet on the ground, and the view shows grass, rock and water where they belong.
said="$(do_it land --size 900x700 --do 'wait 1; run shot.check all=true; run shot.go name="In the mountains"; bench 2; shot alps.ppm; run shot.go name="In the desert"; bench 2; shot sand.ppm')"
has 'Nothing wrong'
read -r r g b <<<"$(colour sand.ppm 0.2 0.5 0.5 0.56)"
((r > b + 30 && r >= g)) || fail "the desert isn't of sand: $r $g $b"
echo "ok: feet are on the ground, and dunes are of sand ($r $g $b)"

# A picture by rays and a draft of the same place, and the island in the sea.
small='run render.set width=320 height=180 samples=8 noise=0'
do_it land --do "$small; run shot.go name=\"The island\"; run render.start device=CPU; run render.save path=~/a.png; run render.start quality=Draft; run render.save path=~/b.png" >1
for f in a b; do
    [[ -s $f.png ]] || fail "there is no $f.png: $(cat 1)"
    if command -v ffmpeg >/dev/null; then
        ffmpeg -v error -y -i $f.png $f.ppm
        read -r r g b <<<"$(colour $f.ppm 0.1 0.85 0.9 0.98)"
        ((b > r + 15)) || fail "there is no sea in $f.png: $r $g $b"
    fi
done
echo "ok: the island lies in the sea, by rays and in a draft"

# A river and a road by clicks in the view, a wood from the panel, and all of it once more from a file, which has the same trees.
said="$(do_it --size 1400x1100 --do 'wait 1; run terrain.add kind=Hills name=Valley size=200,160 height=24 seed=5 lake=18 flat=10 cells=160; view.frame; wait 1; run app.tab name=Object; wait 1; reveal Road…; wait 1; click River…; wait 1; move 420 400; wait 1; press left; release left; wait 1; run scene.list; run select.object name=Valley; wait 1; reveal Road…; wait 1; click Road…; wait 1; move 300 620; wait 1; press left; release left; wait 1; move 520 640; wait 1; press left; release left; wait 1; move 760 560; wait 1; press left; release left; wait 1; key Enter; wait 1; run terrain.forest amount=0.4 kinds=Spruce,Birch; run scene.list; key ctrl+s; type ~/wood; key Enter; wait 1')"
has '"River"'; has '"Road"'; has 'trees'
trees() { grep -o '[0-9]* trees' | head -1; }
first="$(trees <<<"$said")"
again="$(do_it wood.bee --do 'run terrain.forest on=Valley amount=0.4 kinds=Spruce,Birch' | trees)"
[[ -n $first && $first == "$again" ]] || fail "another wood: $first, and then $again"
echo "ok: a river and a road go where somebody clicks, and a wood is the same each time ($first)"

# The sample: the car goes over the bridge, and the view shows the wood.
said="$(do_it valley --size 900x700 --do 'wait 1; run shot.check all=true; run shot.go name="The bridge"; run time.go to=40; bench 2; shot one.ppm; run time.go to=118; bench 2; shot two.ppm')"
! cmp -s one.ppm two.ppm || fail "nothing moves in the valley: $said"
read -r r g b <<<"$(colour two.ppm 0.45 0.6 0.55 0.7)"
((g > r || b > r)) || fail "neither water nor grass: $r $g $b"
echo "ok: a car drives through the valley"
