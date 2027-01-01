#!/usr/bin/env bash
# Tries footsteps, bumps and music that makes room, by scripts, without a window: what is heard is measured in the sound of a film. Needs ffmpeg and python3.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
export BEE_VOICES="$HOME/none"
do_it() { timeout 150 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
size=(--size 1600x1024)

# The panels and the blocks.
said="$(do_it effects "${size[@]}" --do 'wait 1; run app.layout kind=Actions; wait 1; run app.tab name=Film; wait 1; dump; reveal Feet; click Feet; wait 1; click Boots; wait 1; run sound.list; key ctrl+z; wait 1; run sound.list; run select.object name=Lawn; run app.tab name=Object; wait 1; dump; reveal Sounds like; click Sounds like; wait 1; click Snow; wait 1; run sound.list')"
has 'slider "Footsteps" 1.00'; has 'slider "Bumps" 1.00'; has 'place "Taps" '; has 'menu "Feet" Shoes'; has 'as="Boots"'; has 'menu "Sounds like" As it looks: grass'; has 'name="Lawn" as="Snow"'
[[ "$(grep -c 'as="Boots"' <<<"$said")" == 1 ]] || fail "undo keeps the boots: $said"
said="$(do_it effects "${size[@]}" --do 'wait 1; run app.tab name=Film; wait 1; move 500 815; press left; release left; wait 1; dump; reveal Footsteps; click Footsteps; key ctrl+a; type 0.5; key Enter; wait 1; run sound.list')"
has 'slider "Makes room" 0.60'; has 'steps=0.5 bumps=1'
echo "ok: footsteps, bumps and room are in the panels, and can be undone"

# What is heard. The same film once whole, and once without this and without that.
do_it effects --do "run render.film path=$HOME/all.wav" >"$HOME/1" &
do_it effects --do "run sound.remove all=true; run sound.effects bumps=0; run render.film path=$HOME/steps.wav" >"$HOME/2" &
do_it effects --do "run sound.remove all=true; run sound.effects steps=0; run render.film path=$HOME/bumps.wav" >"$HOME/3" &
do_it effects --do "run sound.effects steps=0 bumps=0; run sound.set id=3 room=1; run render.film path=$HOME/room.wav; run sound.remove id=3; run render.film path=$HOME/talk.wav" >"$HOME/4" &
wait
do_it effects "${size[@]}" --do "wait 1; key ctrl+s; type $HOME/kept; key Enter; wait 1" >/dev/null
do_it "$HOME/kept.bee" --do "wait 1; run render.film path=$HOME/kept.wav" >/dev/null
cmp "$HOME/all.wav" "$HOME/kept.wav" || fail "its file doesn't sound the same: $(cat "$HOME/1")"
python3 -I - "$HOME" <<'P' || fail "what is heard isn't right"
import array, sys, wave
def heard(n):
    f = wave.open(f"{sys.argv[1]}/{n}.wav"); a = array.array("h", f.readframes(f.getnframes())); return a[::2]
def most(v, a, b): return max((abs(x) for x in v[int(a * 48000):int(b * 48000)]), default=0) / 32768
def begins(v, a, b, least=0.03):
    # When something begins after a silence of a tenth of a second.
    out, last = [], -1.0
    for i in range(int(a * 48000), int(b * 48000)):
        if abs(v[i]) > least * 32768:
            if i / 48000 - last > 0.1: out.append(i / 48000)
            last = i / 48000
    return out
steps, bumps, room, talk = heard("steps"), heard("bumps"), heard("room"), heard("talk")
n = begins(steps, 0, 8)
assert 20 <= len(n) <= 32, f"{len(n)} steps: {n}"
gaps = sorted(b - a for a, b in zip(n, n[1:]))
assert 0.2 < gaps[len(gaps) // 2] < 0.4, gaps
assert most(steps, 9.6, 14.3) == 0, "steps while nobody is in the picture"
# Each is let go after the frame that it is told, and falls 1.7 metres or so: that takes 0.6 seconds.
for name, frame in ("ball", 236), ("crate", 252), ("pot", 268), ("vase", 300):
    at = (frame - 1) / 24
    # Before the ball nothing was heard, and what fell before the others still bounces a little.
    if name == "ball": assert most(bumps, 0, at + 0.45) == 0, name
    assert most(bumps, at + 0.5, at + 0.72) > 0.1, f"the {name} isn't heard"
# Music that makes all the room is silent while somebody speaks.
a, b = 0.6, 2.0
off = max(abs(x - y) for x, y in zip(room[int(a * 48000):int(b * 48000)], talk[int(a * 48000):int(b * 48000)])) / 32768
assert off < 0.001, f"music under what is said: {off}"
assert most(room, 4, 9) > 0.1
P
echo "ok: each step and each fall is heard in its time, and music makes room"
said="$(do_it effects --do 'run sound.like name=Lawn as=Cheese')"; has 'Cardboard'
said="$(do_it effects --do 'run sound.effects steps=9')"; has 'from 0 to 4'
echo "ok: what can't be is refused"
