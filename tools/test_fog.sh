#!/usr/bin/env bash
# Tries fog, halos and beams of light by scripts, without a window: the panels, files, the 3D view, drafts and pictures by rays.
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

# The panels: fog from the menu, how thick it is, a shot without, and a file that keeps both.
said="$(do_it --size 1280x1400 --do 'wait 1; click Add; wait 1; click Sky and weather; click Fog; wait 1; click How thick; wait 1; click Thick fog; wait 1; dump; run app.tab name=Render; wait 1; dump; run render.told')"
has 'menu "How thick" Thick fog'; has 'number "Amount" 0.150'; has 'checkbox "Fog over the scene" true'
said="$(do_it fog --size 1280x1100 --do 'wait 1; run shot.go name="Mist rises"; wait 1; reveal Fog; click Fog; wait 1; click None; wait 1; dump; key ctrl+s; type ~/mist; key Enter; wait 1')"
has 'menu "Fog" None'
said="$(do_it mist.bee --do 'run shot.list; run key.list name=Fog')"
has 'camera="Street_corner" who="Mika, Pip" fog=0'; has 'fog=0.07'; has 'Amount'
echo "ok: fog comes from the menu Add, a shot can be without, and a file keeps it"

# The 3D view: what is far gets lighter.
said="$(do_it sky --size 900x700 --do 'wait 1; run shot.go name=Noon; bench 2; shot without.ppm; run render.fog amount=0.1 height=0; bench 2; shot with.ppm')"
! cmp -s without.ppm with.ppm || fail "the view shows no fog: $said"
echo "ok: the 3D view shows it"

if command -v ffmpeg >/dev/null; then
    small='run render.set width=320 height=180 samples=32 noise=0'
    # The lamp at night: with and without fog by rays, and as a draft.
    said="$(do_it fog --do "$small; run shot.go name=\"A lamp at night\"; run render.start device=CPU; run render.save path=~/a.png; run render.start quality=Draft; run render.save path=~/b.png; run render.fog off=true; run render.start device=CPU; run render.save path=~/c.png")"
    for f in a b c; do [[ -s $f.png ]] || fail "there is no $f.png: $said"; ffmpeg -v error -y -i $f.png $f.ppm; done
    # Beside the lamp, and as far up at the other side of the picture.
    near="$(light a.ppm 0.2 0.15 0.28 0.3)"; was="$(light c.ppm 0.2 0.15 0.28 0.3)"
    ((near > was + 60)) || fail "the lamp has no halo: $near, and $was without fog"
    db="$(psnr a.png b.png)"; awk "BEGIN { exit !($db > 22) }" || fail "a draft has another fog: $db dB"
    echo "ok: a lamp has a halo ($near, and $was without), and a draft is like it ($db dB)"
    # The attic: where the sun comes through the window, and above that.
    said="$(do_it fog --do "$small; run shot.go name=\"In the attic\"; run time.go to=240; run render.start device=CPU; run render.save path=~/d.png; run object.hide name=\"Attic Bar\"")"
    ffmpeg -v error -y -i d.png d.ppm
    beam="$(light d.ppm 0.45 0.62 0.55 0.7)"; dark="$(light d.ppm 0.62 0.25 0.8 0.35)"
    ((beam > dark + 40)) || fail "the sun has no beam: $beam, and $dark beside it"
    echo "ok: the sun comes through the window in a beam ($beam, and $dark beside it)"
fi
