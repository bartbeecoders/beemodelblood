#!/usr/bin/env bash
# Sketches in BeeModel, by scripts without a window, and compares them with what beemodelrt makes of the same ones.
#
#   tools/test_sketching.sh [quick | BEEMODELRT]    beemodelrt's checkout (../beemodelrt); `quick`: without comparing
#
# beemodelrt's code is built by rustc, as its own `./run.sh rust` does, so this needs no Rattle, and proves nothing about it.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp"; unset XDG_CONFIG_HOME
# As high as the places in the scripts below are for, with the line at the bottom of the window.
do_it() { local s=(--size 1280x824); [[ " $* " != *" --size "* ]] || s=(); (cd "$tmp" && timeout 120 "$model" "$@" "${s[@]}" 2>&1) || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# How many pixels of the view are another colour in two pictures of the window.
differ() { python3 -I - "$tmp/$1.ppm" "$tmp/$2.ppm" <<'P'
import sys
a, b = (open(n, "rb").read()[-1280 * 824 * 3:-1280 * 24 * 3] for n in sys.argv[1:3])
print(sum(a[(y * 1280 + x) * 3:(y * 1280 + x) * 3 + 3] != b[(y * 1280 + x) * 3:(y * 1280 + x) * 3 + 3] for y in range(100, 780) for x in range(100, 950)))
P
}
away="move 1100 790"
empty="run select.all; run object.delete"

# A rectangle of typed sizes with a hole in it, by the menu, keys and clicks; each is a step to undo.
said="$(do_it --do "$empty; click Add; click Sketch; click Sketch, flat; dump; key R; move 300 600; press left; release left; move 600 300; key 3; key .; key 5; key Tab; key 2; key Enter; key C; move 450 480; press left; release left; move 480 480; key .; key 2; key 5; key Enter; key Escape; run sketch.list; dump; key ctrl+z; run sketch.list")"
has 'tool "Line" true'; has 'button "Leave the sketch"'; has 'rule 5: Long trait 1 = 3.5'; has 'rule 6: Long trait 2 = 2'; has 'radius 0.25'; has 'Extrude, 1 m'; has 'It can still be moved in 4 ways'; has 'number "Radius 5" 0.25'
[[ "$(grep -c 'trait 5: circle' <<<"$said")" == 1 ]] || fail "the circle isn't undone: $said"
[[ "$(grep -c "No solid: " <<<"$said")" == 1 ]] || fail "there is no solid: $said"
echo "ok: a rectangle of typed sizes and a circle, with undo"

# The bracket: a line pulled by hand, a size by a click on it, a corner; and Escape while something is pulled.
look="$away; wait 1; shot"
said="$(do_it sketch --do "$look a.ppm; move 712 540; press left; move 740 540; move 780 540; release left; move 500 730; press left; release left; $look b.ppm; click Size 12; key 4; key Enter; $look d.ppm; run sketch.list; key ctrl+z; $look e.ppm; dump")"
n="$(differ a b)"; ((n == 0)) || fail "a line that can't move was moved: $n"
n="$(differ a d)"; ((n > 1000)) || fail "another size shows on $n pixels: $said"
n="$(differ a e)"; ((n == 0)) || fail "undone it isn't gone: $n"
has '= 4'
# A metre is 233 points there: the upper line is pulled up by half of one; and then not, by Escape.
pull="move 600 310; press left; move 600 260; move 600 193.5"
said="$(do_it --do "$empty; run app.sketch; run sketch.rectangle from=0,0 to=2,1; run app.sketch_look; key Escape; $look a.ppm; $pull; key Escape; release left; move 500 700; wait 1; press left; release left; $look b.ppm; $pull; release left; run sketch.list; key ctrl+z; move 500 700; wait 1; press left; release left; $look c.ppm")"
n="$(differ a b)"; ((n == 0)) || fail "Escape doesn't drop a pull: $n: $said"
n="$(differ a c)"; ((n == 0)) || fail "undone a pull isn't gone: $n: $said"
grep -qE '^point 3: 2,1\.(49|50)' <<<"$said" || fail "the line isn't pulled up: $said"
echo "ok: sizes by clicks, and pulling"

# The panel, the right button's menu, corners and rules by keys, a pull with Escape, and a file.
said="$(do_it sketch --do "key B; dump; key Escape; move 500 700; press right; release right; dump; key Escape; click Done; dump; $away")"
has 'item "Look straight at it"'; has 'item "Chamfer…"'; has 'tab "Edit mode" true'
said="$(do_it sketch --do "key Tab; dump; key Tab; dump")"
[[ "$(grep -c 'tab "Edit mode" false' <<<"$said")" == 1 && "$(grep -c 'tab "Edit mode" true' <<<"$said")" == 1 ]] || fail "Tab doesn't leave the sketch and go back: $said"
said="$(do_it sketch --do "key Tab; key ctrl+s; type ~/part; key Enter; $look a.ppm; run sketch.list")"
said="$(do_it part.bee --do "run view.shading kind=Material; $look b.ppm; run sketch.list; run select.object name=Foot; run sculpt.refine; run sketch.list")"
n="$(differ a b)"; ((n == 0)) || fail "opened again it looks different: $n pixels: $said"
has 'rule 1: Fixed point 1'; has "isn't made of a sketch"
echo "ok: the menu, Tab and the file"

# On a face of something; and a sketch without a solid shows its lines.
said="$(do_it --do "$empty; run object.add kind=Cube; key Tab; key 3; run mesh.select_facing way=0,0,1; run app.sketch plane=Face; run sketch.circle at=0,0 radius=0.3; run sketch.body depth=0.5; key Tab; run scene.list; run sketch.list")"
has 'Extrude, 0.5 m'; has 'Sketch'
said="$(do_it --do "$empty; run view.top; $look a.ppm; run sketch.new; run sketch.line from=-1,0 to=1,0.5; $look b.ppm")"
n="$(differ a b)"; ((n > 200)) || fail "a sketch without a solid isn't seen: $n"
echo "ok: on a face, and without a solid"
# Round edges of cuts: set in the panel, undone, saved; and why there are none if they are too large.
set_to() { echo "click Round edges; key ctrl+a; type $1; key Enter; $look $2.ppm"; }
said="$(do_it rounds --do "run select.object name=Block; run app.tab name=Modifiers; $look a.ppm; $(set_to 0.3 b); wait 1; key ctrl+z; $look c.ppm; click Cut off straight; $look d.ppm; key ctrl+s; type ~/rounds; key Enter; wait 1; $(set_to 5 e); dump; $(set_to 0 f)")"
n="$(differ a b)"; ((n > 300)) || fail "another radius shows on $n pixels: $said"
n="$(differ a c)"; ((n == 0)) || fail "undone it isn't gone: $n: $said"
n="$(differ a d)"; ((n > 300)) || fail "cut off straight shows on $n pixels: $said"
n="$(differ e f)"; ((n == 0)) || fail "with no room the edges aren't sharp: $n: $said"
has "Done, but its edges stay sharp: there is no room"
said="$(do_it rounds.bee --do "run view.shading kind=Material; $look g.ppm; dump")"
n="$(differ d g)"; ((n == 0)) || fail "opened again it looks different: $n pixels: $said"
echo "ok: round edges in the panel, with undo and the file"
[[ "${1:-}" != quick ]] || exit 0

rt="${1:-../beemodelrt}"
[[ -f "$rt/BeeModel/scene/src/exact.rt" ]] || { echo "test_sketching.sh: no beemodelrt at $rt" >&2; exit 1; }
blood build bee_sketch_interop.main -o "$tmp/blood"
libs=(-L "$tmp")
for c in BeeUi/calc BeeUi/wire BeeUi/commands BeeUi/mcp BeeModel/files BeeModel/exchange BeeModel/physics BeeModel/scene BeeModel/render BeeModel/ops; do
    n="bee_$(basename "$c")"; mkdir "$tmp/$n"
    for f in "$rt/$c"/src/*.rt; do sed '/^#!\[\(dialect(Rust)\|never_panics\)\]$/d' "$f" > "$tmp/$n/$(basename "$f" .rt).rs"; done
    if [[ -d "$rt/$c/plain" ]]; then cp "$rt/$c"/plain/*.rs "$tmp/$n/"; fi
    rustc --edition 2024 -O -Awarnings --crate-type rlib --crate-name "$n" "$tmp/$n/lib.rs" "${libs[@]}" -o "$tmp/lib$n.rlib"
    libs+=(--extern "$n=$tmp/lib$n.rlib")
done
rustc --edition 2024 -O BeeModel/sketch_interop/rattle/run.rs "${libs[@]}" -o "$tmp/rattle"
cases="BeeModel/sketch_interop/cases.py"
# Those with round edges take longer: fewer of them, beside the others.
python3 -I $cases make 600 "$tmp/cases"
python3 -I $cases rounds 200 "$tmp/rounds"
all=()
for of in cases rounds; do
    "$tmp/rattle" "$tmp/$of" "$tmp/$of.rattle" & all+=($!)
    "$tmp/blood" "$tmp/$of" "$tmp/$of.blood" & all+=($!)
done
for one in "${all[@]}"; do wait "$one"; done
python3 -I $cases compare "$tmp/cases" "$tmp/cases.rattle" "$tmp/cases.blood"
python3 -I $cases compare "$tmp/rounds" "$tmp/rounds.rattle" "$tmp/rounds.blood"
