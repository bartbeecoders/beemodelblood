#!/usr/bin/env bash
# Paints in BeeModel, by scripts without a window, and compares strokes with what beemodelrt makes of them.
#
#   tools/test_painting.sh [quick | BEEMODELRT]    beemodelrt's checkout (../beemodelrt); `quick`: without comparing
#
# beemodelrt's code is built by rustc, as its own `./run.sh rust` does, so this needs no Rattle, and proves nothing about it.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp"; unset XDG_CONFIG_HOME
do_it() { (cd "$tmp" && timeout 120 "$model" "$@" 2>&1) || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# How many pixels are another colour in two pictures of the window, beside its top, at the left (the UV editor) and right of it (the view).
differ() { python3 -I - "$tmp/$1.ppm" "$tmp/$2.ppm" <<'P'
import sys
a, b = (open(n, "rb").read()[-1280 * 800 * 3:] for n in sys.argv[1:3])
def part(x0, x1): return sum(a[(y * 1280 + x) * 3:(y * 1280 + x) * 3 + 3] != b[(y * 1280 + x) * 3:(y * 1280 + x) * 3 + 3] for y in range(60, 780) for x in range(x0, x1))
print(part(4, 476), part(484, 956))
P
}
# The mug's front in the view, and a place beside everything to leave the pointer.
stroke="move 700 440; press left; move 720 450; move 750 465; release left"
away="move 1100 720"

said="$(do_it paint --do "$away; shot a.ppm; run paint.brush radius=12; $stroke; $away; shot b.ppm; key ctrl+z; $away; shot c.ppm; key ctrl+shift+z; $away; shot d.ppm; key ctrl+z; move 700 440; press left; move 750 465; press right; release right; release left; $away; shot e.ppm; run select.object name=Mug; $away; shot f.ppm")"
read -r map view <<<"$(differ f b)"
((map > 100 && view > 100)) || fail "a stroke shows on $map pixels of the map and $view of the view: $said"
read -r map view <<<"$(differ b d)"; ((map == 0 && view == 0)) || fail "a stroke isn't back after doing it again: $map, $view"
read -r map view <<<"$(differ c f)"; ((map == 0 && view == 0)) || fail "undone it isn't gone: $map, $view"
read -r map view <<<"$(differ e f)"; ((map == 0 && view == 0)) || fail "the right button doesn't drop it: $map, $view"
echo "ok: a stroke in the view, undone, done again, and dropped"

# On the map: the mug's lower islands are at 20..460, 460..645.
said="$(do_it paint --do "run select.object name=Mug; run paint.brush radius=12; $away; shot a.ppm; move 350 580; press left; move 380 600; move 430 610; release left; $away; shot b.ppm; key ctrl+z; $away; shot c.ppm; run paint.brush kind=Fill; move 380 600; press left; release left; $away; shot d.ppm")"
read -r map view <<<"$(differ a b)"; ((map > 300 && view > 30)) || fail "painted on the map it shows on $map and $view pixels: $said"
read -r map view <<<"$(differ a c)"; ((map == 0 && view == 0)) || fail "undone on the map it isn't gone: $map, $view"
read -r map view <<<"$(differ a d)"; ((map > 5000 && view > 5000)) || fail "a filled side shows on $map and $view pixels: $said"
echo "ok: a stroke and a filled side on the map"

# F and Shift+F with the pointer, Escape puts it back; S takes a colour, X swaps, 2 is another brush; Properties show it.
said="$(do_it paint --do "move 700 700; key F; move 745 700; key Enter; dump; key F; move 800 700; key Escape; key shift+f; move 740 700; press left; release left; dump; move 600 300; key X; key 2; dump; key 1; move 380 600; key S; dump")"
has 'slider "Radius" 75.00'; has 'slider "Strength" 0.50'; hasnt 'slider "Radius" 130.00'; has 'tool "Soften" true'; has 'color "Colour" #ffffff'; has 'color "With Ctrl" #d9291a'
[[ "$(grep -F 'color "Colour"' <<<"$said" | tail -1)" != *"#ffffff"* ]] || fail "S takes no colour: $said"
said="$(do_it paint --do "key Tab; dump; key Tab; dump; key G; move 700 440; press right; release right; dump; click Stop painting; dump")"
has 'tab "Vertices" true'; has 'item "Swap colours"'; has 'tab "Tool Select" true'
[[ "$(grep -c 'tab "Brush tab"' <<<"$said")" == 3 ]] || fail "the brush should be in Properties while it is chosen: $said"
echo "ok: the brush's keys, its menu and its panel"

# What has no picture gets one of the chosen size, as a step of its own; and what is painted is saved.
said="$(do_it --do "run select.object name=Cube; run material.list; key shift+t; run paint.brush size=512 radius=20; move 480 400; press left; move 500 420; release left; run material.list; key ctrl+s; type ~/box; key Enter; move 100 790; shot a.ppm")"
has 'picture="Cube.png"'; has "wrap=Map"
said="$(do_it box.bee --do "run material.list; run view.shading kind=Material; run tool.paint; move 100 790; shot b.ppm")"
has "wrap=Map"
read -r _ view <<<"$(differ a b)"; ((view == 0)) || fail "opened again it looks different: $view pixels"
echo "ok: a picture to paint on, and the file"
[[ "${1:-}" != quick ]] || exit 0

rt="${1:-../beemodelrt}"
[[ -f "$rt/BeeModel/scene/src/brush.rt" ]] || { echo "test_painting.sh: no beemodelrt at $rt" >&2; exit 1; }
blood build bee_paint_interop.main -o "$tmp/blood"
libs=(-L "$tmp")
for c in BeeUi/calc BeeUi/wire BeeUi/commands BeeUi/mcp BeeModel/files BeeModel/exchange BeeModel/physics BeeModel/scene BeeModel/render BeeModel/ops; do
    n="bee_$(basename "$c")"; mkdir "$tmp/$n"
    for f in "$rt/$c"/src/*.rt; do sed '/^#!\[\(dialect(Rust)\|never_panics\)\]$/d' "$f" > "$tmp/$n/$(basename "$f" .rt).rs"; done
    if [[ -d "$rt/$c/plain" ]]; then cp "$rt/$c"/plain/*.rs "$tmp/$n/"; fi
    rustc --edition 2024 -O -Awarnings --crate-type rlib --crate-name "$n" "$tmp/$n/lib.rs" "${libs[@]}" -o "$tmp/lib$n.rlib"
    libs+=(--extern "$n=$tmp/lib$n.rlib")
done
rustc --edition 2024 -O BeeModel/paint_interop/rattle/run.rs "${libs[@]}" -o "$tmp/rattle"
cases="BeeModel/paint_interop/cases.py"
"$tmp/blood" scene "$tmp/things.bee"
python3 -I $cases make 300 "$tmp/cases"
"$tmp/rattle" "$tmp/things.bee" "$tmp/cases" "$tmp/by_rattle" & one=$!
"$tmp/blood" "$tmp/things.bee" "$tmp/cases" "$tmp/by_blood"
wait $one
python3 -I $cases compare "$tmp/cases" "$tmp/by_rattle" "$tmp/by_blood"
