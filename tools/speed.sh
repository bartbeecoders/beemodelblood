#!/usr/bin/env bash
# Measures how fast BeeModel is on this computer, scene by scene, without a window: how long a scene takes to open, a frame of the 3D view, a draft, and a final
# picture by the graphics card and by the processor.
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
printf '%-11s %9s %12s %9s %9s %11s\n' scene opens "3D view" draft "by card" "by processor"
card=""
for s in "${scenes[@]}"; do
    a=$(now); ask "$s" --do title >/dev/null; opens=$(( ($(now) - a) / 1000000 ))
    view="$(ask "$s" --do "bench 60")"
    frame="$(grep -o 'gpu [0-9.]* ms' <<<"$view" | cut -d' ' -f2- || true)"
    [ -n "$card" ] || card="$(grep -o 'shapes, .*' <<<"$view" | cut -d' ' -f2- || true)"
    draft="$(seconds "$(ask "$s" --do "$set_up samples=16; run render.start quality=Draft; run render.told")")"
    said="$(ask "$s" --do "$set_up samples=$samples; run render.start quality=Final device=GPU; run render.told")"
    by_card="$(seconds "$said")"; grep -q 'on the graphics card' <<<"$said" || by_card="-"
    by_hand="$(seconds "$(ask "$s" --do "$set_up samples=$samples; run render.start quality=Final device=CPU; run render.told")")"
    printf '%-11s %6d ms %12s %9s %9s %11s\n' "$s" "$opens" "${frame:--}" "$draft" "$by_card" "$by_hand"
done
echo "The graphics card: ${card:-none was found}. '-': that couldn't be measured."
