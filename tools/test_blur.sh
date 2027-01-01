#!/usr/bin/env bash
# Tries motion blur in pictures and films, by scripts, without a window.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
export BEE_CHARACTERS="$HOME/lib"
do_it() { timeout 170 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
same() { cmp -s "$1" "$2"; }
size() { stat -c %s "$1"; }

said="$(do_it blur --size 1500x1100 --do 'wait 1; run shot.list; run app.tab name=Film; wait 1; dump; click Motion blur; wait 1; click Strong; wait 1; dump; run edit.undo; run shot.go name="With motion blur"; wait 1; dump')"
has '"Without motion blur" start=14'; has 'menu "Motion blur" Usual'; has 'menu "Motion blur" Strong'
# Both are called so: the second one is the shot's.
at="$(grep 'menu "Motion blur" As in all of the film' <<<"$said" | tail -1 | sed 's/.*\[\([0-9]*\) \([0-9]*\) .*/\1 \2/')"; [[ -n "$at" ]] || fail "a shot has none of its own: $said"
set -- $at
said="$(do_it blur --size 1500x1100 --do "wait 1; run app.tab name=Film; run shot.go name=\"With motion blur\"; wait 1; move $(($1 + 9)) $(($2 + 9)); press left; release left; wait 1; click A little; wait 1; run shot.list")"
[[ "$(grep -c ' blur=0.5 ' <<<"$said")" == 1 ]] || fail "Properties doesn't take it from one shot: $said"
echo "ok: Properties shows it for the film and for a shot, and changes both"

# The frames 14 and 43 of the film are the same moment, without it and with it. From 112 on a drawing stays for two frames.
small='run render.set width=160 height=90 samples=8 noise=0 denoise=false'
do_it blur --do "$small; run render.film path=~/a.png start=14 end=14 device=CPU; run render.film path=~/b.png start=43 end=43 device=CPU; run render.film path=~/h.png start=112 end=114 device=CPU; run film.motion blur=0; run render.film path=~/c.png start=43 end=43 device=CPU; run film.motion blur=1; run render.film path=~/d.png start=43 end=43 device=CPU" >/dev/null
for f in a/a_0014 b/b_0043 c/c_0043 d/d_0043 h/h_0112 h/h_0113 h/h_0114; do [[ -s $f.png ]] || fail "there is no $f.png"; done
same a/a_0014.png c/c_0043.png || fail "a shot without it isn't as sharp as a film without it"
! same a/a_0014.png b/b_0043.png || fail "nothing is smeared"
same b/b_0043.png d/d_0043.png || fail "the same picture isn't the same twice"
same h/h_0112.png h/h_0113.png && ! same h/h_0113.png h/h_0114.png || fail "a drawing that stays isn't one picture"
echo "ok: a film is smeared where it is asked for, and a shot without it is sharp"

# Of a picture too, and nothing changes where nothing moves.
said="$(do_it --do "$small; run render.start device=CPU; run render.save path=~/p.png; run film.motion blur=2; run render.start device=CPU; run render.save path=~/q.png")"
[[ -s p.png && -s q.png ]] || fail "the pictures aren't saved: $said"
same p.png q.png || fail "what stands still is another picture with motion blur"
echo "ok: what stands still is the same picture with it"

# A whole film keeps the shots that it doesn't change.
if command -v ffmpeg >/dev/null; then
    tiny='run render.set width=64 height=36 samples=2 noise=0 denoise=false; run shot.remove name="Running along"; run shot.remove name="On every second frame"; run shot.remove name="Round to Mika"'
    said="$(do_it blur --do "$tiny; run render.film path=~/f.mp4 device=CPU; run render.told; run render.film path=~/f.mp4 device=CPU replace=true; run render.told; run film.motion blur=2; run render.film path=~/f.mp4 device=CPU replace=true; run render.told")"
    has 'with 58 frames'; has 'no shot looks otherwise than before'; has '1 of 2 shots were there already'
    echo "ok: a film makes only those shots again that it changes"
fi

# The graphics card, if it can follow rays, makes the same picture.
said="$(do_it blur --do "run render.set width=96 height=54 samples=16 noise=0 denoise=false; run render.film path=~/g.png start=82 end=82 device=GPU; run render.told; run render.film path=~/k.png start=82 end=82 device=CPU")"
if grep -q 'on the graphics card' <<<"$said" && command -v ffmpeg >/dev/null; then
    psnr="$(ffmpeg -hide_banner -i g/g_0082.png -i k/k_0082.png -lavfi psnr -f null - 2>&1 | grep -o 'average:[a-z0-9.]*' | cut -d: -f2)"
    [[ "$psnr" == inf ]] || awk "BEGIN { exit !($psnr > 40) }" || fail "the graphics card makes another picture: $psnr dB"
    echo "ok: the graphics card makes the same picture ($psnr dB)"
fi

said="$(do_it blur --do 'run film.motion blur=3')"; has 'blur is from 0 to 2'
do_it blur --do 'wait 1; run film.motion blur=0.7; key ctrl+s; type ~/s; key Enter; wait 1' >/dev/null
said="$(do_it s.bee --do 'wait 1; run shot.list; run app.tab name=Film; wait 1; dump')"
has ' blur=0 '; has 'menu "Motion blur" 0.7'
echo "ok: commands say what can't be, and a file keeps it"
