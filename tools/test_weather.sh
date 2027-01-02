#!/usr/bin/env bash
# Tries rain, snow and storms by scripts, without a window: the panels, files, the 3D view, drafts, pictures by rays and the sound.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 170 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
# How bright a part of a PPM is, of 255 three times: from x, y to x, y, as parts of it.
light() { python3 -I - "$@" <<'P'
import sys
d = open(sys.argv[1], 'rb').read(); a = d.split(b'\n', 3); w, h = map(int, a[1].split()); p = a[3]
x0, y0, x1, y1 = [float(v) for v in sys.argv[2:6]]; s = n = 0
for y in range(int(y0 * h), int(y1 * h)):
    for x in range(int(x0 * w), int(x1 * w)): i = (y * w + x) * 3; s += p[i] + p[i + 1] + p[i + 2]; n += 1
print(s // n)
P
}
psnr() { ffmpeg -hide_banner -i "$1" -i "$2" -lavfi psnr -f null - 2>&1 | grep -o 'average:[a-z0-9.]*' | cut -d: -f2; }

# The panels: weather from the menu, another kind, a shot with its own, and a file that keeps both.
said="$(do_it --size 1280x1400 --do 'wait 1; click Add; wait 1; click Sky and weather; click Weather; wait 1; click What falls; wait 1; click Storm; wait 1; dump; run app.tab name=Render; wait 1; dump')"
has 'menu "What falls" Storm'; has 'Wet ground'; has 'checkbox "Weather over the scene" true'
said="$(do_it weather --size 1280x1100 --do 'wait 1; run shot.go name=Rain; wait 1; reveal Weather; click Weather; wait 1; click None; wait 1; dump; key ctrl+s; type ~/rain; key Enter; wait 1')"
has 'menu "Weather" None'
said="$(do_it rain.bee --size 1280x1400 --do 'wait 1; run shot.list; run app.tab name=Render; wait 1; dump')"
has 'weather=None'; has 'weather=Snow'; has 'time=23:00 weather=Storm'; has 'menu "What falls" Rain'
echo "ok: weather comes from the menu Add, a shot has its own, and a file keeps it"

# The 3D view, from a camera and from anywhere: it changes with the weather and from frame to frame, and nothing falls in the kitchen.
see='wait 1; run shot.go name=Snow; run shot.set weather=None; bench 2; shot dry.ppm; run shot.set weather=Snow; bench 2; shot snow.ppm; run time.go to=80; bench 2; shot later.ppm'
said="$(do_it weather --size 900x700 --do "$see")"
! cmp -s dry.ppm snow.ppm && ! cmp -s snow.ppm later.ppm || fail "the view shows no snow: $said"
road=(0.1 0.52 0.5 0.55)
white="$(light snow.ppm "${road[@]}")"; grey="$(light dry.ppm "${road[@]}")"
((white > grey + 60)) || fail "the road isn't white: $white, and $grey without snow"
echo "ok: the 3D view shows it, and the road gets white ($white, and $grey without)"

# What is heard: rain in the street, more in the storm, and less in the kitchen.
said="$(do_it weather --do "run render.film path=$HOME/all.wav")"
loud() { python3 -I - "$HOME/all.wav" "$@" <<'P'
import sys, wave, array
w = wave.open(sys.argv[1]); r = w.getframerate(); w.setpos(int(float(sys.argv[2]) * r))
a = array.array('h', w.readframes(int(2 * r))); print(int((sum(x * x for x in a) / len(a)) ** 0.5))
P
}
rain="$(loud 0.5)"; snow="$(loud 3.5)"; storm="$(loud 6.5)"; room="$(loud 9.5)"
((storm > rain && rain > room * 5 / 4 && room > 100 && snow < rain)) || fail "it sounds wrong: $rain rain, $snow snow, $storm storm, $room in the kitchen"
echo "ok: rain is heard ($rain), a storm more ($storm), and less in the kitchen ($room)"

# Lightning: from the panel and by a command, a flash in the view for a moment, and thunder after it, the same each time.
said="$(do_it --size 1280x1500 --do 'wait 1; run render.weather kind=Storm; run render.lightning amount=0; run time.go to=30; run app.tab name=Render; wait 1; reveal Strike at this frame; wait 1; click Strike at this frame; wait 1; dump; click Without the one at 30; wait 1; run render.lightning')"
has 'slider "Lightning"'; has 'button "Without the one at 30"'; has 'No lightning strikes'
said="$(do_it storm --size 900x700 --do 'wait 1; run shot.go name=Lightning; run time.go to=35; bench 2; shot before.ppm; run time.go to=36; bench 2; shot flash.ppm; run time.go to=70; bench 2; shot after.ppm')"
all=(0.1 0.35 0.6 0.7)
before="$(light before.ppm "${all[@]}")"; flash="$(light flash.ppm "${all[@]}")"; after="$(light after.ppm "${all[@]}")"
((flash > before * 3 / 2 && flash > after * 3 / 2)) || fail "no flash: $before, $flash and then $after"
said="$(do_it storm --do "run render.film path=$HOME/one.wav")"; mv one.wav all.wav
quiet="$(loud 0.4)"; roll="$(loud 2.9)"
((roll > quiet * 5 / 4)) || fail "no thunder: $quiet, and then $roll"
echo "ok: lightning lights the view ($before, $flash, $after), and thunder follows ($quiet, $roll)"

# Prints in the snow: as many at a frame however it is reached. And drops that run down the window of the kitchen.
said="$(do_it storm --size 900x700 --do 'wait 1; run shot.go name=Snow; run time.go to=340; bench 2; shot p1.ppm; run time.go to=180; bench 2; shot p2.ppm; run time.go to=340; bench 2; shot p3.ppm')"
cmp -s p1.ppm p3.ppm || fail "frame 340 has other prints the second time: $said"
! cmp -s p1.ppm p2.ppm || fail "nobody walks in the snow: $said"
said="$(do_it weather --size 900x700 --do 'wait 1; run shot.go name="In the kitchen"; run time.go to=220; bench 2; shot k1.ppm; run time.go to=280; bench 2; shot k2.ppm')"
! cmp -s k1.ppm k2.ppm || fail "nothing runs down the window: $said"
echo "ok: feet leave the same prints each time, and drops run down a window"

if command -v ffmpeg >/dev/null; then
    small='run render.set width=320 height=180 samples=16 noise=0'
    go='run shot.go name=Snow; run time.go to=100'
    do_it weather --do "$small; $go; run render.start device=CPU; run render.save path=~/a.png; run render.start quality=Draft; run render.save path=~/b.png; run shot.set weather=None; run render.start device=CPU; run render.save path=~/c.png" >1 &
    do_it weather --do "$small; $go; run render.start device=GPU; run render.save path=~/d.png" >2 &
    wait
    for f in a b c d; do [[ -s $f.png ]] || fail "there is no $f.png: $(cat 1 2)"; ffmpeg -v error -y -i $f.png $f.ppm; done
    white="$(light a.ppm 0.1 0.8 0.5 0.85)"; grey="$(light c.ppm 0.1 0.8 0.5 0.85)"
    ((white > grey + 60)) || fail "the road isn't white in a picture: $white, and $grey without snow"
    db="$(psnr a.png b.png)"; awk "BEGIN { exit !($db > 20) }" || fail "a draft has another snow: $db dB"
    both="$(psnr a.png d.png)"; [[ $both == inf ]] || awk "BEGIN { exit !($both > 40) }" || fail "the graphics card has another snow: $both dB"
    echo "ok: the road is white by rays ($white, and $grey without), in a draft ($db dB) and by the graphics card ($both dB)"
fi
