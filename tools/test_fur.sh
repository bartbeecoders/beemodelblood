#!/usr/bin/env bash
# Tries fur, hair and grass by scripts, without a window: the panel, files, the 3D view, drafts, pictures by rays and cartoons.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 170 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
psnr() { ffmpeg -hide_banner -i "$1" -i "$2" -lavfi psnr -f null - 2>&1 | grep -o 'average:[a-z0-9.]*' | cut -d: -f2; }

# The panel: fur from the list of modifiers, another ready look, and a file that keeps it.
said="$(do_it --size 1280x1400 --do 'wait 1; run object.add kind=Sphere name=Ball; run app.tab name=Modifiers; wait 1; click Add modifier; wait 1; click Fur; wait 1; click Ready look; wait 1; click Plush; wait 1; dump; key ctrl+s; type ~/ball; key Enter; wait 1')"
has 'Ready look'; has 'menu "Grows" Every way'; has 'Colour of tips'
said="$(do_it ball.bee --do 'run object.tell name=Ball; run scene.list')"
[[ -s ball.bee ]] || fail "there is no file: $said"
(($(wc -c <ball.bee) < 400000)) || fail "the file keeps the strands: $(wc -c <ball.bee) bytes"
echo "ok: fur comes from the list of modifiers, has ready looks, and a file keeps it without its strands"

# The 3D view: with and without, and the same again when a frame comes again.
said="$(do_it fur --size 900x700 --do 'wait 1; run shot.go name="On the lawn"; run time.go to=60; bench 2; shot a.ppm; run time.go to=70; bench 2; shot b.ppm; run time.go to=60; bench 2; shot c.ppm; run fur.remove who=Bruno; bench 2; shot d.ppm')"
python3 -I - <<'P' || fail "the view isn't as it should be: $said"
def part(n):
    a = open(n, 'rb').read().split(b'\n', 3); w, h = map(int, a[1].split())
    # Without the bar at the top, which says what was done last, and only the left side, where no panel is.
    return b''.join(a[3][(y * w) * 3:(y * w + w // 2) * 3] for y in range(80, h // 2))
a, b, c, d = map(part, ('a.ppm', 'b.ppm', 'c.ppm', 'd.ppm'))
assert a == c, 'a frame that comes again has other strands'
assert a != b and a != d, 'nothing changed'
P
echo "ok: the 3D view shows it, and a frame that comes again is the same to the dot"

# The wind: a lawn goes with it, and keeps still at Sway 0.
wind='run object.add kind=Cube name=Lawn at=0,0,2.6; run fur.add name=Lawn look=Grass; run field.add kind=Wind name=Wind at=-4,0,3 direction=1,0,0 strength=7 gusts=0.5; run select.none'
said="$(do_it --size 900x700 --do "$wind; run time.go to=30; bench 2; shot w1.ppm; run time.go to=44; bench 2; shot w2.ppm; run time.go to=30; bench 2; shot w3.ppm; run fur.set name=Lawn sway=0; run select.none; run time.go to=30; bench 2; shot w4.ppm; run time.go to=44; bench 2; shot w5.ppm")"
python3 -I - <<'P' || fail "the wind isn't as it should be: $said"
def part(n):
    a = open(n, 'rb').read().split(b'\n', 3); w, h = map(int, a[1].split())
    # Without the line that says which frame it is.
    return b''.join(a[3][(y * w) * 3:(y * w + w // 2) * 3] for y in range(90, h - 40))
a, b, c, d, e = (part(f'w{k}.ppm') for k in range(1, 6))
assert a != b, 'nothing waves'
assert a == c, 'a frame that comes again waves otherwise'
assert d == e, 'it waves at Sway 0'
P
echo "ok: a lawn waves in the wind, a frame that comes again is the same, and Sway 0 keeps it still"

if command -v ffmpeg >/dev/null; then
    small='run render.set width=320 height=180 samples=16 noise=0; run shot.go name="On the carpet"; run time.go to=190'
    do_it fur --do "$small; run render.start device=CPU; run render.save path=~/cpu.png; run material.cartoon all=true ink=2; run render.start device=CPU; run render.save path=~/drawn.png" >cpu.txt &
    do_it fur --do "$small; run render.start device=GPU; run render.save path=~/gpu.png" >gpu.txt &
    do_it fur --do "$small; run render.start quality=Draft; run render.save path=~/draft.png; run fur.remove who=Mimi; run fur.remove name=Teddy; run render.start quality=Draft; run render.save path=~/bare.png" >draft.txt &
    wait
    said="$(cat cpu.txt gpu.txt draft.txt)"
    for f in cpu gpu draft bare drawn; do [[ -s $f.png ]] || fail "there is no $f.png: $said"; done
    db="$(psnr cpu.png gpu.png)"; awk "BEGIN { exit !($db > 34) }" || fail "the graphics card makes another picture: $db dB"
    dd="$(psnr cpu.png draft.png)"; awk "BEGIN { exit !($dd > 20) }" || fail "a draft has other fur: $dd dB"
    bare="$(psnr draft.png bare.png)"; awk "BEGIN { exit !($bare < 32) }" || fail "a draft is the same without fur: $bare dB"
    echo "ok: the processor and the graphics card grow the same strands ($db dB), and a draft is like them ($dd dB)"
    awk "BEGIN { exit !($(psnr cpu.png drawn.png) < 40) }" || fail "a cartoon looks the same"
    echo "ok: a cartoon has fur as well"
fi
