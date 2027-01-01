#!/usr/bin/env bash
# Tries what makes pictures look more real by scripts, without a window: skin and wax, worn things, clear backgrounds, and glow, grain and the rest of a
# photograph, in the panels, in files, in pictures and in films.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"; bars="$PWD/BeeModel/blend/samples/skin/bars_45.blend"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 170 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
# A PNG as it is, four bytes for each pixel: how red, green, blue and solid a part of it is on average, from x, y to x, y, as parts of it.
part() { python3 -I - "$@" <<'P'
import sys, zlib, struct
d = open(sys.argv[1], 'rb').read(); i = 8; z = b''
while i < len(d):
    n, k = struct.unpack('>I4s', d[i:i + 8]); b = d[i + 8:i + 8 + n]; i += 12 + n
    if k == b'IHDR': w, h, _, sort = struct.unpack('>IIBB', b[:10])
    if k == b'IDAT': z += b
c = {2: 3, 6: 4}[sort]; raw = zlib.decompress(z); rows = []; last = bytearray(w * c)
for y in range(h):
    f = raw[y * (w * c + 1)]; r = bytearray(raw[y * (w * c + 1) + 1:(y + 1) * (w * c + 1)])
    for x in range(w * c):
        a = r[x - c] if x >= c else 0; u = last[x]; q = last[x - c] if x >= c else 0
        if f == 1: r[x] = r[x] + a & 255
        elif f == 2: r[x] = r[x] + u & 255
        elif f == 3: r[x] = r[x] + (a + u) // 2 & 255
        elif f == 4:
            p = a + u - q; pa, pb, pc = abs(p - a), abs(p - u), abs(p - q)
            r[x] = r[x] + (a if pa <= pb and pa <= pc else u if pb <= pc else q) & 255
    rows.append(r); last = r
x0, y0, x1, y1 = [float(v) for v in sys.argv[2:6]]; s = [0] * 4; n = 0
for y in range(int(y0 * h), max(int(y1 * h), int(y0 * h) + 1)):
    for x in range(int(x0 * w), max(int(x1 * w), int(x0 * w) + 1)):
        for k in range(c): s[k] += rows[y][x * c + k]
        if c == 3: s[3] += 255
        n += 1
print(*[v // n for v in s])
P
}
small='run render.set width=320 height=180 samples=32 noise=0'

# The panels: a finish, a look, a clear background and a studio, and a file that keeps them.
said="$(do_it --size 1280x1500 --do 'wait 1; run select.object name=Cube; run app.tab name=Material; wait 1; click Like; wait 1; click Wax; wait 1; dump; run app.tab name=Render; wait 1; reveal Put in a studio; click Clear background; wait 1; reveal Dark corners; reveal Like; click Like; wait 1; click Dream; wait 1; dump; reveal Put in a studio; click Put in a studio; wait 1; dump; run scene.list; key ctrl+s; type ~/kept; key Enter; wait 1')"
has 'menu "Like" Wax'; has 'slider "Light goes in" 1.00'; has 'checkbox "Clear background" true'; has 'menu "Like" Dream'; has 'number "Glow" 1.000'; has 'button "Leave the studio"'; has '"Studio camera"'
said="$(do_it kept.bee --size 1280x1500 --do 'wait 1; run app.tab name=Render; wait 1; reveal Leave the studio; dump; click Leave the studio; wait 1; run scene.list')"
has 'checkbox "Clear background" true'; has 'menu "Like" Dream'
! grep -q '^"Studio' <<<"$said" || fail "the studio is still there: $said"
echo "ok: a finish, a look, a clear background and a studio from the panels, and a file keeps them"

# The ear of a boy with a lamp behind him: red with skin that lets light in, dark without.
ear='run select.all; run object.delete; run character.add like=Mika; run object.add kind=Light name=Back at=0.35,0.45,1.05 power=600; run object.add kind=Camera name=Eye at=0.2,-1,0.89 turn=90,0,0; run camera.set name=Eye length=90; run render.set sky=0,0,0'
said="$(do_it --do "$ear; $small; run render.start device=CPU; run render.save path=~/skin.png; run select.object name=\"Mika Face\"; run material.finish kind=Clean; run render.start device=CPU; run render.save path=~/paint.png")"
read -r r g b _ <<<"$(part skin.png 0.47 0.48 0.51 0.64)"; read -r r0 _ _ _ <<<"$(part paint.png 0.47 0.48 0.51 0.64)"
((r > r0 + 30 && r > g * 2)) || fail "the ear doesn't glow: $r $g $b, and $r0 as paint: $said"
echo "ok: an ear with a lamp behind it glows red ($r $g $b, and $r0 as paint)"

# Four plates of Blender's with the light behind them, which goes through more of them the less deep they are for it: as Cycles of Blender 4.5 shows them,
# by 64 samples and without taking out the grain.
said="$(do_it "$bars" --do "run render.set width=480 height=170 samples=32; run render.start device=CPU; run render.save path=~/bars.png")"
at=(0.209 0.375 0.563 0.729); cycles=("76 122 131" "138 163 166" "184 194 195" "212 216 216")
for i in 0 1 2 3; do
    read -r r g b <<<"${cycles[i]}"; read -r r0 g0 b0 _ <<<"$(part bars.png "${at[i]}" 0.44 "0.$((10#${at[i]#0.} + 62))" 0.56)"
    for d in $((r - r0)) $((g - g0)) $((b - b0)); do ((d <= 4 && d >= -4)) || fail "plate $i is $r0 $g0 $b0, and in Cycles $r $g $b: $said"; done
done
echo "ok: light goes through Blender's plates as in Cycles"

# A ball that hangs in the air over nothing: whole in the middle, nothing in the corner, black shadow below it, and the same as a draft.
ball='run select.all; run object.delete; run object.add kind=Sphere name=Ball at=0,0,0.7 size=1,1,1 color=0.9,0.2,0.1 smooth=true; run object.add kind=Light name=Lamp at=0,0,4 power=500; run object.add kind=Camera name=Eye at=0,-5,1.6 turn=78,0,0; run render.set sky=0,0.2,1 clear=true'
for how in Final Draft; do
    said="$(do_it --do "$ball quality=$how; $small; run render.start device=CPU; run render.save path=~/$how.png; run render.set shadow=0; run render.start device=CPU; run render.save path=~/bare.png replace=true")"
    [[ "$(part $how.png 0 0 0.1 0.1)" == *" 0" && "$(part $how.png 0.49 0.42 0.51 0.46)" == *" 255" ]] || fail "$how: $(part $how.png 0 0 0.1 0.1), $(part $how.png 0.49 0.42 0.51 0.46)"
    read -r r _ _ a <<<"$(part $how.png 0.48 0.74 0.52 0.76)"; read -r _ _ _ none <<<"$(part bare.png 0.48 0.74 0.52 0.76)"
    ((r < 20 && a > 60 && none == 0)) || fail "$how: the shadow is $r and $a solid, and $none when there should be none"
done
echo "ok: the background is clear, with the shadow if asked, in a picture and in a draft"

if command -v ffmpeg >/dev/null; then
    tiny='run render.set width=160 height=90 samples=4 noise=0; run time.set start=1 end=4'
    for kind in webm mov; do
        said="$(do_it --do "$ball; $tiny; run render.film path=$HOME/clear.$kind device=CPU; run render.told")"; has 'with 4 frames'
        ffmpeg -v error -y $([[ $kind == webm ]] && echo "-c:v libvpx-vp9") -i clear.$kind -frames:v 1 -pix_fmt rgba $kind.png
        [[ "$(part $kind.png 0 0 0.1 0.1)" == *" 0" && "$(part $kind.png 0.49 0.42 0.51 0.46)" == *" 255" ]] || fail "the $kind isn't clear: $(part $kind.png 0 0 0.1 0.1)"
    done
    said="$(do_it --do "$ball; $tiny; run render.film path=$HOME/clear.mp4 device=CPU; run render.told")"; has "can't have a clear background"
    echo "ok: films have a clear background as .webm and .mov, and .mp4 says that it can't"

    # A neon sign: a film gets its glow without a shot being made again.
    sign='run select.all; run object.delete; run object.add kind=Cube name=Sign at=0,0,0 size=1,0.1,0.2 color=1,0.1,0.3 glow=1,0.05,0.2 strength=12; run object.add kind=Camera name=Eye at=0,-4,0 turn=90,0,0; run render.set sky=0,0,0; run shot.add name=One start=1 end=4'
    said="$(do_it --do "$sign; $tiny; run render.film path=$HOME/sign.mp4 device=CPU; run render.told; run render.start device=CPU; run render.save path=~/dull.png; run render.look glow=1; run render.start device=CPU; run render.save path=~/glows.png")"
    made="$(ls sign.parts/*.mp4)"; stamp="$(stat -c %Y.%i "$made")"; cp sign.mp4 dull.mp4
    # As much above the sign.
    read -r dull _ _ _ <<<"$(part dull.png 0.4 0.28 0.6 0.36)"; read -r glows _ blue _ <<<"$(part glows.png 0.4 0.28 0.6 0.36)"
    ((glows > dull + 6 && glows > blue)) || fail "the sign doesn't glow: $glows $blue, and $dull before: $said"
    said="$(do_it --do "$sign; $tiny; run render.look glow=1; run render.film path=$HOME/sign.mp4 device=CPU replace=true; run render.told")"; has 'with 4 frames'
    [[ -e "$made" && "$(stat -c %Y.%i "$made")" == "$stamp" ]] || fail "the shot was made again: $said"
    ffmpeg -v error -y -i sign.mp4 -frames:v 1 sign.png; read -r film _ _ _ <<<"$(part sign.png 0.4 0.28 0.6 0.36)"
    ((film > dull + 6)) || fail "the film doesn't glow: $film, and $dull before"
    echo "ok: a neon sign glows ($glows, and $dull without), and in a film too ($film), whose shot isn't made again"
fi

# The film of it all opens, and its crates differ.
said="$(do_it photo --do 'run shot.list; run time.go to=160; run render.told')"
has 'look="Old film'; has 'about="Six crates'
echo "ok: the film of photographs"
