#!/usr/bin/env bash
# Measures how fast BeeModel is on this computer, scene by scene, without a window: how long a scene takes to open, a frame of the 3D view, what
# the processor does for the next frame while it plays, a draft, and a final picture by the graphics card and by the processor. By the card it makes two: the first has to bring it all there is of the scene. Then how long it takes for a frame of a film,
# and how long it needs to get ready, at the very first start of a version and at every one after that.
#   tools/speed.sh                       the scenes below, by build/beemodel
#   tools/speed.sh fur trees             only these
#   BEEMODEL=../old/build/beemodel tools/speed.sh      another version, to compare
# SIZE=640x360 and SAMPLES=8 make the pictures smaller and with fewer samples.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$(realpath "${BEEMODEL:-build/beemodel}")"
[ -x "$model" ] || { echo "speed.sh: $model isn't there: ./run.sh build makes it" >&2; exit 1; }
size="${SIZE:-1280x720}"; samples="${SAMPLES:-32}"
scenes=("$@"); [ $# -gt 0 ] || scenes=(cartoon sets fur fog buildings trees meadow weather)
home="$(mktemp -d)"; trap 'rm -rf "$home"' EXIT
# Nothing that is set in the person's own BeeModel counts.
ask() { HOME="$home" XDG_CONFIG_HOME= XDG_DATA_HOME= timeout 600 "$model" "$@" 2>&1 || true; }
now() { date +%s%N; }
version="$(ask --version | head -n 1)"
set_up="run render.set width=${size%x*} height=${size#*x} noise=0"
seconds() { local s; s="$(grep -o 'samples, [0-9.]* s' <<<"$1" | tail -n 1 | grep -o '[0-9.]* s$' || true)"; echo "${s:--}"; }
echo "$version: pictures of $size with $samples samples, drafts with 16"
# What BeeModel said last where something couldn't be measured: shown below the table.
why() { printf '%s: %s\n' "$1" "$(grep -v '^ *$' <<<"$2" | tail -n 1 | cut -c1-200)" >>"$home/why"; }
ready() { local said ms; said="$(ask "${scenes[0]}" --do "bench 1")"; ms="$(grep -o 'first frame: cpu [0-9.]*' <<<"$said" | grep -o '[0-9.]*$' || true)"; [ -n "$ms" ] || why "ready" "$said"; echo "${ms:--}"; }
# Other programs that fill the card's memory, as an AI model does, make its pictures slow or impossible.
if command -v nvidia-smi >/dev/null; then free="$(nvidia-smi --query-gpu=memory.free,memory.total --format=csv,noheader 2>/dev/null | head -n 1 || true)"; [ -z "$free" ] || echo "Memory of the graphics card that is free, and all of it: $free"; fi
new="$(ready)"; old="$(ready)"
echo "The graphics card is ready after $new ms the first time, after $old ms from then on"
steps=""; for k in $(seq 2 49); do steps="$steps; run time.go to=$k"; done
printf '%-11s %9s %12s %9s %9s %9s %9s %12s %11s\n' scene opens "3D view" playing draft "by card" "the next" "by processor" "film frame"
card=""
# How many ms a frame of a film takes, final and by the card, once the first is there: the film of 21 frames less that of one.
film() { local a b c; a=$(now); ask "$1" --do "$set_up samples=$samples; run render.film path=$home/f.mp4 start=1 end=1 quality=Final device=GPU replace=true" >/dev/null; b=$(now)
    ask "$1" --do "$set_up samples=$samples; run render.film path=$home/f.mp4 start=1 end=21 quality=Final device=GPU replace=true" >/dev/null; c=$(now); echo "$(((c - b - b + a) / 20000000)) ms"; }
for s in "${scenes[@]}"; do
    a=$(now); ask "$s" --do title >/dev/null; opens=$(( ($(now) - a) / 1000000 ))
    a=$(now); ask "$s" --do "title$steps" >/dev/null; plays=$(( (($(now) - a) / 10000 - opens * 100) / 48 )); ((plays > 0)) || plays=0
    view="$(ask "$s" --do "bench 60")"
    frame="$(grep -o 'gpu [0-9.]* ms' <<<"$view" | cut -d' ' -f2- || true)"
    [ -n "$card" ] || card="$(grep -o 'shapes, .*' <<<"$view" | cut -d' ' -f2- || true)"
    said="$(ask "$s" --do "$set_up samples=16; run render.start quality=Draft; run render.told")"; draft="$(seconds "$said")"
    [ "$draft" != - ] || why "$s, draft" "$said"
    said="$(ask "$s" --do "$set_up samples=$samples; run render.start quality=Final device=GPU; run render.told; run render.start quality=Final device=GPU; run render.told")"
    by_card="-"; next="-"
    if [ "$(grep -c 'on the graphics card' <<<"$said")" = 2 ]; then by_card="$(seconds "$(grep 'on the graphics card' <<<"$said" | head -n 1)")"; next="$(seconds "$said")"; else why "$s, by card" "$said"; fi
    by_hand="$(seconds "$(ask "$s" --do "$set_up samples=$samples; run render.start quality=Final device=CPU; run render.told")")"
    if [ "$by_card" != - ] && command -v ffmpeg >/dev/null; then frames="$(film "$s")"; else frames="-"; fi
    printf '%-11s %6d ms %12s %6s ms %9s %9s %9s %12s %11s\n' "$s" "$opens" "${frame:--}" "$((plays / 100)).$(printf %02d $((plays % 100)))" "$draft" "$by_card" "$next" "$by_hand" "$frames"
done
echo "The graphics card: ${card:-none was found}. '-': that couldn't be measured."
if [ -s "$home/why" ]; then echo "What BeeModel said there:"; sed 's/^/  /' "$home/why"; fi
