#!/usr/bin/env bash
# Whether what BeeModel can do works together, by scripts without a window: a file of another program is imported, its mesh
# edited, let fall and rendered; and all of that is undone, saved and opened again.
#
#   tools/test_together.sh [KEEP]    KEEP: a folder for pictures of the window, to look at
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp"; unset XDG_CONFIG_HOME
do_it() { (cd "$tmp" && timeout 120 "$model" "$@" 2>&1) || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# Of the Nth list in what was said: where an object is, and how many faces it has.
line() { grep "^\"$1\" at=" <<<"$said" | sed -n "${2}p"; }
at() { line "$1" "$2" | sed 's/.* at=\([^ ]*\).*/\1/'; }
faces() { line "$1" "$2" | sed 's/.* faces=\([0-9]*\).*/\1/'; }
cp BeeModel/step/samples/every_kind.step "$tmp/parts.step"
printf 'o Block\nv -1 0 -1\nv 1 0 -1\nv 1 0 1\nv -1 0 1\nv -1 2 -1\nv 1 2 -1\nv 1 2 1\nv -1 2 1\nvt 0 0\nvt 1 0\nvt 1 1\nvt 0 1\nf 1/1 2/2 3/3 4/4\nf 8/1 7/2 6/3 5/4\nf 1/1 5/2 6/3 2/4\nf 2/1 6/2 7/3 3/4\nf 3/1 7/2 8/3 4/4\nf 4/1 8/2 5/3 1/4\n' > "$tmp/block.obj"

clear="run select.all; run object.delete"
small="run render.set width=96 height=64 samples=4"
# Imported, edited and let fall on a floor, and saved. Nothing that falls is written into the file.
said="$(do_it --size 1400x1100 --do "run app.tab name=Physics; $clear; run object.add kind=Plane name=Floor; run physics.add kind=Passive; run file.import path=block.obj; run object.move by=0,0,3; key Tab; run mesh.level kind=Faces; run mesh.select_none; run mesh.select_facing way=0,0,1; run mesh.extrude along=0.5; key Tab; run physics.add shape=Hull; run scene.list; run view.all; run time.go to=60; dump; shot fallen.ppm; $small; run render.start; run render.save path=fallen.png; key Escape; dump; run render.told; key ctrl+s; type ~/all; key Enter; title")"
[[ "$(faces Block 1)" == 10 ]] || fail "an imported mesh isn't edited: $said"
has 'number "Frame" 60 '; has "Saved"; has "all.bee"; has "96 × 64"
[[ -s "$tmp/fallen.png" ]] || fail "no picture: $said"
before="$(at Block 1)"
said="$(do_it all.bee --do "run app.tab name=Physics; run scene.list; run time.go to=60; dump; $small; run render.start; run render.save path=again.png")"
[[ "$(faces Block 1)" == 10 && "$(at Block 1)" == "$before" ]] || fail "it isn't saved as it was ($before): $said"
has 'number "Frame" 60 '
cmp "$tmp/fallen.png" "$tmp/again.png" || fail "what was saved falls or looks different"
echo "ok: imported, edited, let fall, rendered, saved, and the same again from the file"

# Undo goes back through all of it, and forward again.
said="$(do_it --do "run app.tab name=Physics; $clear; run file.import path=block.obj; key Tab; run mesh.select_all; run mesh.inset thickness=0.1 each=true; key Tab; run physics.add; run render.set samples=9; run scene.list; key ctrl+z; key ctrl+z; key ctrl+z; key ctrl+z; run scene.list; key ctrl+z; key ctrl+z; key ctrl+z; run scene.list; $(printf 'key ctrl+shift+z; %.0s' {1..7}) run scene.list")"
[[ "$(faces Block 1)" == 30 && "$(faces Block 2)" == 6 && -z "$(line Block 4)" && "$(faces Block 3)" == 30 ]] || fail "undo of all of it: $said"
echo "ok: undo and redo go through all of it"

# Edit mode shows nothing falling, and keys that play do nothing to it. The frame stays.
said="$(do_it falling --size 1280x1200 --do "run app.tab name=Physics; run time.go to=40; dump; run select.object name=Domino.003; key Tab; key Space; key Right; dump; title; key Tab; dump; key Right; dump")"
has 'number "Frame" 40 '; has 'number "Frame" 41 '; hasnt 'number "Frame" 1 '; has 'tab "Vertices"'
[[ "$(grep -c 'number "Frame"' <<<"$said")" == 3 ]] || fail "in edit mode nothing plays: $said"
echo "ok: nothing falls in edit mode"

# An import that comes in edit mode, or behind the page of a picture; and playing stops behind that.
said="$(do_it --do "run app.tab name=Physics; $clear; run object.add kind=Cube; key Tab; run file.import path=parts.step; dump; run scene.list; $small; key F12; run file.import path=block.obj; dump; key Escape; run scene.list; shot parts.ppm")"
[[ -n "$(line Ring 1)" && -n "$(line Block 1)" ]] || fail "imports beside edit mode and pictures: $said"
hasnt 'tab "Vertices"'
said="$(do_it falling --do "run app.tab name=Physics; key Space; $small; key F12; key Escape; dump")"
has 'button "Play"'
echo "ok: imports beside edit mode and pictures"
if [[ -n "${1:-}" ]]; then cp "$tmp"/*.ppm "$tmp"/*.png "$1/"; fi

# What breaks and hangs on a joint is saved, and falls the same way from the file.
said="$(do_it --size 1280x1200 --do "run app.tab name=Physics; $clear; run object.add kind=Plane name=Floor; run physics.add kind=Passive; run file.import path=block.obj; run object.move by=0,0,4; run physics.add; run physics.shatter count=12; run object.add kind=Cube name=Weight at=5,0,4; run physics.add; run joint.add kind=Rope; run select.object name=Block; run time.go to=60; dump; run view.all; shot apart.ppm; run time.go to=1; key ctrl+s; type ~/apart; key Enter; title")"
has "apart.bee"; parts="$(grep '^fact "Parts"' <<<"$said")"
[[ "$parts" =~ ,\ [1-9][0-9]*\ loose ]] || fail "it doesn't break: $said"
said="$(do_it apart.bee --size 1280x1200 --do "run app.tab name=Physics; run select.object name=Block; run time.go to=60; dump; run view.all; shot again.ppm; click Rope Weight; dump")"
[[ "$(grep '^fact "Parts"' <<<"$said")" == "$parts" ]] || fail "from the file it breaks differently ($parts): $said"
has 'menu "Joint" Rope'; has 'menu "Holds" Weight'
# The bar at the top has the name of the file.
cmp -i $((30 * 1280 * 3 + 17)) -n $((1140 * 1280 * 3)) "$tmp/apart.ppm" "$tmp/again.ppm" || fail "from the file it falls differently"
echo "ok: pieces and joints are saved, and fall the same"

# A crate with pictures looks the same when it is cut into pieces; with a joint beside it, all of that comes back after a crash.
view() { python3 -I - "$tmp/$1" "$tmp/$2" "$3" <<'P'
import sys
def view(p):
    d = open(p, 'rb').read(); w, h = 1280, 1200; d = d[-w * h * 3:]
    return [d[(y * w + x) * 3:(y * w + x) * 3 + 3] for y in range(60, h - 30) for x in range(100, 950)]
a, b = view(sys.argv[1]), view(sys.argv[2]); off = sum(1 for p, q in zip(a, b) if max(abs(i - j) for i, j in zip(p, q)) > 3)
wood = sum(1 for p in a if p[0] > p[2] + 40 and p[0] > 80)
assert wood > 3000 and (off < 200 if sys.argv[3] == "same" else off > 2000), (wood, off)
P
}
crates="$PWD/BeeModel/exchange/samples/crates.obj"
said="$(do_it "$crates" --size 1280x1200 --do "run view.all; run select.none; shot whole.ppm; run select.object name=Floor; run physics.add kind=Passive; run select.object name=Crate; run object.move by=0,0,2; run physics.shatter count=15; run object.add kind=Cube name=Weight at=3,0,3; run physics.add; run joint.add kind=Rope; key ctrl+s; type ~/crates; key Enter; title")"
has "crates.bee"
said="$(do_it "$crates" --size 1280x1200 --do "run view.all; run select.object name=Crate; run physics.shatter count=15; run select.none; shot cut.ppm")"
view whole.ppm cut.ppm same || fail "the pictures aren't where they were on the pieces"
export BEE_COPIES="$tmp/copies"
sum="$(md5sum "$tmp/crates.bee")"
look="run app.tab name=Physics; run view.all; run select.object name=Crate; run time.go to=1; run select.none; shot %s1.ppm; run time.go to=60; shot %s60.ppm; run view.shading kind=Rendered; shot %sr.ppm; run view.shading kind=Material; run select.object name=Crate; dump; run scene.list"
# The first copy is made at the first change, and the next one half a minute later.
change="run object.add kind=Torus at=-3,0,1"
before="$(do_it "$tmp/crates.bee" --size 1280x1200 --do "$change; ${look//%s/was}")"
rm -f "$tmp"/copies/*
(cd "$tmp" && exec "$model" crates.bee --size 1280x1200 --do "$change; bench 100000") >/dev/null 2>&1 & pid=$!
for _ in $(seq 200); do ls "$tmp"/copies/*.copy >/dev/null 2>&1 && break; sleep 0.05; done
kill -9 $pid 2>/dev/null || fail "it ended before it was killed"
wait $pid 2>/dev/null || true
[[ "$sum" == "$(md5sum "$tmp/crates.bee")" ]] || fail "the crash changed the user's file"
said="$(do_it --size 1280x1200 --do "click Bring back crates.bee; ${look//%s/now}; title")"
unset BEE_COPIES
has "* Untitled - BeeModel"; [[ -n "$(line "Rope Weight" 1)" ]] || fail "the joint isn't back: $said"
said="${said//(out of view) /}"; before="${before//(out of view) /}"  # The panel is longer than the window.
[[ "$(grep -E '^("|fact "Parts")' <<<"$said" | grep -v 'title')" == "$(grep -E '^("|fact "Parts")' <<<"$before")" ]] || fail "not all is back: $before --- $said"
[[ "$(grep '^fact "Parts"' <<<"$said")" =~ ,\ [1-9][0-9]*\ loose ]] || fail "the crate doesn't break: $said"
for k in 1 60 r; do view was$k.ppm now$k.ppm same || fail "it looks different after a crash (now$k.ppm)"; done
view now1.ppm now60.ppm other || fail "nothing falls after a crash"
echo "ok: pictures stay on the pieces, and all comes back after a crash"
if [[ -n "${1:-}" ]]; then cp "$tmp"/*.ppm "$1/"; fi
