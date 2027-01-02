#!/usr/bin/env bash
# Cloth, soft bodies, wind, particles and liquid in BeeModel by scripts, without a window: the Physics tab, the menus, undo, saving and pictures.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 1500 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# How many of 255 two pictures differ on average in the view, below the top bar and above the line at the bottom.
apart() { python3 -I - "$1" "$2" <<'P'
import sys
def read(p):
    b = open(p, "rb").read(); h, s, m, d = b.split(b"\n", 3); return int(s.split()[0]), d
w, a = read(sys.argv[1]); _, b = read(sys.argv[2])
n = 0; k = 0
for i in range(w * 3 * 60, len(a) - w * 3 * 24, 3):
    if i // 3 % w < w * 0.6: n += abs(a[i] - b[i]) + abs(a[i + 1] - b[i + 1]) + abs(a[i + 2] - b[i + 2]); k += 3
print(f"{n / k:.4f}")
P
}
same() { [[ "$(apart "$2" "$3")" == 0.0000 ]] || fail "$1: the pictures differ by $(apart "$2" "$3")"; }
differ() { [[ "$(apart "$2" "$3")" != 0.0000 ]] || fail "$1: the pictures are the same"; }

# A plane over a cube becomes cloth in the Physics tab, falls, and is undone.
cloth="run app.tab name=Physics; run object.add kind=Plane name=Sheet at=-3,0,4; run object.scale by=2,2,1; run physics.add kind=Passive name=Cube"
said="$(do_it --do "$cloth; click Cloth; dump; run time.go to=30; shot a.ppm; run time.go to=1; click Held at; click Corners; run time.go to=30; shot b.ppm; click No physics; dump; shot c.ppm; key ctrl+z; key ctrl+z; run time.go to=30; shot d.ppm")"
has 'menu "Held at"'; has 'button "Keep this shape"'; has 'button "Cloth"'
differ "held at its corners" a.ppm b.ppm; differ "no cloth" b.ppm c.ppm; same "undone twice" a.ppm d.ppm
echo "ok: cloth in the Physics tab, and undone"

# What it is at a frame becomes its mesh, and no command of what is solid goes with cloth.
said="$(do_it --do "$cloth; run physics.cloth; try physics.add; run time.go to=30; shot a.ppm; click Keep this shape; shot b.ppm; run time.go to=1; shot c.ppm; dump")"
has "is cloth: physics.remove first"; has 'button "Soft body"'
same "kept" a.ppm b.ppm; differ "and stays" a.ppm c.ppm
echo "ok: a shape is kept"

# From the menu Add: what is chosen there opens the Physics tab.
said="$(do_it --size 1280x1100 --do 'click Add; click Wind and forces; click Fan; dump; drag Strength 100; dump; click Add; click Particles; click Snow; dump; click Add; click Liquid; click Tap; dump; click Add; click Wind and forces; click Magnet; click Kind; click Whirl; dump; run scene.list')"
has 'menu "Kind" Wind'; has 'number "Width" 1.000'; has 'menu "Looks like" None'; has 'menu "Part of" None'; has 'menu "Kind" Whirl'; has 'number "Inward"'
grep -q '^number "Strength" 10.000' <<<"$said" || fail "the strength didn't change: $said"
echo "ok: wind, particles and a tap from the menu"

# A saved scene goes on as it did.
for k in wind rain float; do
    said="$(do_it $k --size 700x500 --do "run time.go to=12; shot $k-a.ppm; key ctrl+s; type ~/$k; key Enter")"
    said="$said$(do_it $k.bee --size 700x500 --do "run time.go to=12; shot $k-b.ppm; run time.go to=1; shot $k-c.ppm")"
    same "$k saved" $k-a.ppm $k-b.ppm; differ "$k plays" $k-b.ppm $k-c.ppm
done
echo "ok: saved, and the same when it is opened"

# F12 makes a picture of water where it is at that frame.
said="$(do_it water --size 700x500 --do 'run time.go to=10; run render.set width=200 height=140 samples=4; key F12; run render.save path=~/a.png; key Escape; run time.go to=20; key F12; run render.save path=~/b.png; run render.told')"
[[ -s a.png && -s b.png ]] || fail "no pictures: $said"
! cmp -s a.png b.png || fail "the water stands still in pictures"
echo "ok: pictures of water"

# Gravity as on the moon in the Physics tab; and what falls moves the same by keys.
said="$(do_it falling --do 'run app.tab name=Physics; run time.go to=20; shot a.ppm; run physics.world gravity=0,0,-1.62; run time.go to=20; dump; shot b.ppm; key ctrl+z; run time.go to=20; shot c.ppm; run select.all; run physics.bake; run select.none; run time.go to=1; run time.go to=20; shot d.ppm')"
has "move by keys now, from frame 1 to 250"; has '-1.62'
differ "on the moon" a.ppm b.ppm; same "on Earth again" a.ppm c.ppm; [[ "$(apart c.ppm d.ppm)" == 0.0* ]] || fail "by keys it goes elsewhere: $(apart c.ppm d.ppm)"
echo "ok: gravity, and keys in place of physics"
