#!/usr/bin/env bash
# Tries ways of modelling by scripts, without a window: bending whole things, cages, shapes that flow together, gears, threads, and copies all over a hill.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 170 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
# Whether two pictures of the window are the same in the 3D view: without the bar at the top and the one below.
same() { python3 -I - "$1" "$2" <<'P'
import sys
def part(n):
    a = open(n, 'rb').read().split(b'\n', 3); w, h = map(int, a[1].split())
    return b''.join(a[3][(y * w + 60) * 3:(y * w + w // 2) * 3] for y in range(90, h * 5 // 9))
sys.exit(part(sys.argv[1]) != part(sys.argv[2]))
P
}

# Bending, in the panel and by the menu, and a file that keeps it.
said="$(do_it --size 1280x1100 --do 'wait 1; run object.add kind=Cube name=Tower at=0,0,2; run object.set size=1,1,4; wait 1; click Object; wait 1; click Bend and combine; click Bend all of it; wait 1; run app.tab name=Modifiers; wait 1; dump; click Way; wait 1; click Twist; wait 1; click Key of Bend; wait 1; run time.go to=20; wait 1; drag Angle 60; wait 1; click Key of Bend; wait 1; dump; run key.list name=Tower; key ctrl+s; type ~/tower; key Enter; wait 1')"
has 'menu "Way" Bend'; has 'menu "Way" Twist'; has 'number "Angle"'; has 'number "Slices"'; has 'Bend'
[[ -s tower.bee ]] || fail "there is no file: $said"
said="$(do_it tower.bee --do 'run modifier.set name=Tower index=1 angle=77; run select.object name=Tower; run app.tab name=Modifiers; wait 1; dump')"
has 'menu "Way" Twist'; has 'number "Angle" 77'
echo "ok: the menu Object bends, Properties has its values, and a file keeps them"

# The house: it is bent otherwise at another frame, and the same again when that comes again.
said="$(do_it bend --size 1280x900 --do 'wait 1; run select.none; bench 2; shot a.ppm; run time.go to=25; bench 2; shot b.ppm; run time.go to=49; bench 2; shot c.ppm')"
same a.ppm c.ppm || fail "a frame that comes again is another: $said"
! same a.ppm b.ppm || fail "nothing moves: $said"
echo "ok: keys bend a house with all that hangs on it"

# A cage, by hand: its points, all of them, are pulled up with what is in it, and that is one step back.
said="$(do_it --size 1280x1100 --do 'wait 1; run object.add kind=Cylinder name=Mug at=0,0,1; wait 1; click Object; wait 1; click Bend and combine; click Put a cage around it; wait 1; dump; run select.object name="Mug cage"; bench 2; shot d.ppm; key Tab; wait 1; move 400 300; key a; key g; wait 1; move 400 240; wait 1; click; wait 1; key Tab; run select.object name="Mug cage"; bench 2; shot e.ppm; dump; run scene.list')"
has 'Points along X'; has 'In it" Mug'; has 'dragged'
! same d.ppm e.ppm || fail "the cage does nothing: $said"
echo "ok: a cage is put around a thing, and its points are dragged in the view"

# Shapes that flow together: by the menu, and the skin follows a part while it is dragged.
said="$(do_it --size 1280x1100 --do 'wait 1; run object.add kind=Sphere name=Body at=0,0,1; run object.add kind=Sphere name=Head at=0,0,2.1; run object.set size=1.2,1.2,1.2; run select.object name=Head; run select.object name=Body extend=true; wait 1; click Object; wait 1; click Bend and combine; reveal Flow together; click Flow together; wait 1; run app.tab name=Modifiers; wait 1; dump; run select.object name=Head; wait 1; bench 2; shot f.ppm; move 400 300; key g; move 460 300; bench 2; shot g.ppm; key Escape; bench 2; shot h.ppm')"
has 'number "Flows over"'; has 'menu "With" Head'
! same f.ppm g.ppm || fail "the skin doesn't follow: $said"
same f.ppm h.ppm || fail "Escape doesn't bring it back: $said"
# One that is made so walks.
said="$(do_it flow --size 1000x800 --do 'wait 1; run action.list who=Walker; run time.go to=1; bench 2; shot i.ppm; run time.go to=40; bench 2; shot j.ppm; run object.flow name=Skin')"
has 'act=Walk'
! same i.ppm j.ppm || fail "nobody walks: $said"
echo "ok: shapes flow into one skin that follows them, and a figure of it walks"

# Gears by the menu: the second one fits the first, and the teeth are in Properties.
said="$(do_it --size 1280x1100 --do 'wait 1; click Add; wait 1; click Machine part; wait 1; click Gear; wait 1; run app.tab name=Modifiers; wait 1; dump; click Add; wait 1; click Machine part; wait 1; click Gear that fits the selected one; wait 1; run scene.list; click Add; wait 1; click Machine part; wait 1; click Bolt; wait 1; click Add; wait 1; click Machine part; wait 1; click Nut for the selected bolt; wait 1; run scene.list')"
has 'number "Teeth" 24'; has 'number "Module"'; has '0.048'; has 'Nut'; has 'Bolt'
# A motor turns the last of four gears.
said="$(do_it gears --size 1000x800 --do 'wait 1; run time.go to=1; bench 2; shot k.ppm; run time.go to=60; bench 2; shot l.ppm')"
! same k.ppm l.ppm || fail "nothing turns: $said"
echo "ok: gears come from the menu and fit, and turn each other"

# Copies by the menu, as many as Properties says, and a small file.
said="$(do_it --size 1280x1100 --do 'wait 1; run select.all; run object.delete; run object.add kind=Plane name=Field; run object.set size=30,30,1; wait 1; click Object; wait 1; click Scatter on it; wait 1; click Grass; wait 1; run app.tab name=Modifiers; wait 1; dump; bench 2; shot m.ppm; run object.scatter on=Field count=10000; wait 1; bench 2; shot n.ppm; run object.scatter on=Field; key ctrl+s; type ~/field; key Enter; wait 1')"
has 'number "Copies" 2000'; has 'menu "Copies of" Tall grass'; has '10000 copies of Tall grass'
! same m.ppm n.ppm || fail "more copies look the same: $said"
[[ "$(stat -c %s field.bee)" -lt 100000 ]] || fail "the file is large: $(stat -c %s field.bee)"
said="$(do_it field.bee --do 'run object.scatter on=Field; run render.set width=160 height=90 samples=2; run render.start device=CPU; run render.save path=~/field.png')"
has '10000 copies'; [[ -s field.png ]] || fail "no picture: $said"
echo "ok: copies come from the menu, 10,000 of them fit in a small file, and a picture shows them"
