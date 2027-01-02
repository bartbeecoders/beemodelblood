#!/usr/bin/env bash
# Tries the sky by the time of day by scripts, without a window: the panels, files, the 3D view, drafts and pictures by rays.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 170 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
# The mean red, green and blue of a part of a PPM: from x, y to x, y, as parts of it.
mean() { python3 -I - "$@" <<'P'
import sys
d = open(sys.argv[1], 'rb').read(); a = d.split(b'\n', 3); w, h = map(int, a[1].split()); p = a[3]
x0, y0, x1, y1 = [float(v) for v in sys.argv[2:6]]; s = [0, 0, 0]; n = 0
for y in range(int(y0 * h), int(y1 * h), 2):
    for x in range(int(x0 * w), int(x1 * w), 2):
        i = (y * w + x) * 3; n += 1
        for k in range(3): s[k] += p[i + k]
print(*[v // n for v in s])
P
}
# A PPM of the 3D view has the sky of the street at its top, in the middle.
look() { read -r r g b <<<"$(mean "$1" 0.15 0.12 0.5 0.2)"; }

# The panels: a sky from the menu, its hour, and the sky of one colour again.
said="$(do_it --size 1280x1100 --do 'wait 1; click Add; wait 1; click Sky and weather; click Sky; wait 1; click Hour; wait 1; click Evening; wait 1; run app.tab name=Render; wait 1; dump; run select.none; run render.sky off=true; wait 1; dump; click Sky; wait 1; click By the time of day; wait 1; dump')"
has 'menu "Hour" Evening, 17:00'; has 'menu "Sky" By the time of day'; has 'menu "Sky" One colour'
echo "ok: a sky comes from the menu Add, has an hour in Properties, and goes again"

# Shots with times of their own, in a file too, and lamps that say when they shine.
said="$(do_it sky --size 1280x1100 --do 'wait 1; run shot.go name=Noon; wait 1; reveal Hour; click Hour; wait 1; click Sunset; wait 1; dump; key ctrl+s; type ~/day; key Enter; wait 1')"
has 'menu "Hour" Sunset, 18:30'
said="$(do_it day.bee --do 'run shot.list; run render.told; run light.set name="Street lamp light" shines=By_day; run scene.list')"
has '"Noon" start=49 end=96'; [[ "$(grep -c 'time=18:30' <<<"$said")" == 2 ]] || fail "the time of a shot isn't in the file: $said"
echo "ok: a shot has a time of its own, which a file keeps"

# The 3D view: blue at noon, red at sunset, dark at night, real and drawn.
for word in sky cartoonsky; do
    said="$(do_it $word --size 900x700 --do 'wait 1; run shot.go name=Noon; bench 2; shot noon.ppm; run shot.go name=Sunset; bench 2; shot late.ppm; run shot.go name=Night; bench 2; shot dark.ppm')"
    look noon.ppm; ((b > 150 && b > r)) || fail "$word: noon isn't blue: $r $g $b"; cold=$((b - r))
    look late.ppm; ((b - r < cold - 40 && r > 90)) || fail "$word: sunset isn't warm: $r $g $b"
    look dark.ppm; ((r < 90 && b > r)) || fail "$word: night isn't dark: $r $g $b"
done
echo "ok: the 3D view shows the sky of the hour, real and drawn"

# Pictures: a draft and one by rays have the same sky, and another time is another picture.
if command -v ffmpeg >/dev/null; then
    small='run render.set width=320 height=180 samples=16 noise=0'
    said="$(do_it cartoonsky --do "$small; run render.film path=~/a.png start=72 end=72 quality=Draft; run render.film path=~/b.png start=72 end=72 device=CPU; run render.film path=~/c.png start=216 end=216 quality=Draft; run render.film path=~/d.png start=216 end=216 device=CPU")"
    for p in "a_0072 b_0072 24" "c_0216 d_0216 24"; do
        read -r x y least <<<"$p"
        psnr="$(ffmpeg -hide_banner -i "${x%_*}/$x.png" -i "${y%_*}/$y.png" -lavfi psnr -f null - 2>&1 | grep -o 'average:[a-z0-9.]*' | cut -d: -f2)"
        awk "BEGIN { exit !($psnr > $least) }" || fail "a draft has another sky than rays: $psnr dB. $said"
        echo "ok: a draft under this sky looks as rays make it ($psnr dB)"
    done
    for f in a b c d; do ffmpeg -v error -y -i $f/*.png $f.ppm; done
    look b.ppm; was=$b; look d.ppm; ((was > b + 60)) || fail "night is as light as noon: $was $b"
    # A film makes only the shots anew whose time is another.
    tiny='run render.set width=64 height=36 samples=2 noise=0 quality=Draft; run shot.remove name="A whole day"; run time.set end=240'
    said="$(do_it sky --do "$tiny; run render.film path=~/f.mp4; run shot.set name=Noon time=10:00; run render.film path=~/f.mp4 replace=true; run render.told")"
    has '4 of 5'
    echo "ok: a film makes only the shots anew whose time is another"
fi
