#!/usr/bin/env bash
# Sculpts and paints bone weights in BeeModel, by scripts without a window, and compares strokes with what beemodelrt makes of them.
#
#   tools/test_sculpting.sh [quick | BEEMODELRT]    beemodelrt's checkout (../beemodelrt); `quick`: without comparing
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
# How many pixels of the view are another colour in two pictures of the window.
differ() { python3 -I - "$tmp/$1.ppm" "$tmp/$2.ppm" <<'P'
import sys
a, b = (open(n, "rb").read()[-1280 * 800 * 3:] for n in sys.argv[1:3])
print(sum(a[(y * 1280 + x) * 3:(y * 1280 + x) * 3 + 3] != b[(y * 1280 + x) * 3:(y * 1280 + x) * 3 + 3] for y in range(60, 540) for x in range(100, 950)))
P
}
away="move 1100 790"

# The ball of clay is around 680, 440. A stroke that adds detail, and one that only moves what is there.
for detail in "" "key D;"; do
    said="$(do_it sculpt --do "$away; shot a.ppm; move 640 400; $detail press left; move 660 390; move 690 380; release left; $away; shot b.ppm; key ctrl+z; $away; shot c.ppm; key ctrl+shift+z; $away; shot d.ppm; key ctrl+z; move 640 400; press left; move 690 380; press right; release right; release left; $away; shot e.ppm; dump")"
    n="$(differ a b)"; ((n > 1000)) || fail "a stroke shows on $n pixels: $said"
    n="$(differ b d)"; ((n == 0)) || fail "a stroke isn't back after doing it again: $n"
    n="$(differ a c)"; ((n == 0)) || fail "undone it isn't gone: $n"
    n="$(differ a e)"; ((n == 0)) || fail "the right button doesn't drop it: $n"
    has 'tab "Tool Sculpt" true'
done
has 'checkbox "Add where I sculpt" false'
echo "ok: a stroke, undone, done again and dropped, with and without detail"

# A mask is seen, keeps its part as it is, and goes; it isn't a step.
said="$(do_it sculpt --do "$away; shot a.ppm; run sculpt.brush kind=Mask strength=1 falloff=Even radius=80; move 640 400; press left; move 660 410; move 640 400; release left; $away; shot b.ppm; run sculpt.brush kind=Draw radius=40; move 640 400; press left; move 650 405; release left; $away; shot c.ppm; key ctrl+z; move 640 400; key alt+M; $away; shot d.ppm; move 640 400; press left; move 650 405; release left; $away; shot e.ppm")"
n="$(differ a b)"; ((n > 3000)) || fail "the mask shows on $n pixels: $said"
n="$(differ b c)"; ((n == 0)) || fail "what is masked was sculpted: $n"
n="$(differ a d)"; ((n == 0)) || fail "the mask isn't gone: $n"
n="$(differ a e)"; ((n > 1000)) || fail "without the mask it can't be sculpted: $n"
echo "ok: a mask"

# Its keys, its menu, its panel and its buttons; Ctrl+Tab puts it away, and a file that is saved has the shape.
said="$(do_it sculpt --do "move 700 700; key F; move 745 700; key Enter; key shift+f; move 805 700; press left; release left; dump; key P; key D; dump; press right; release right; dump; click Hook; click Mirror Y; dump; key ctrl+Tab; dump")"
has 'slider "Radius" 95.00'; has 'slider "Strength" 1.00'; has 'tool "Pinch" true'; has 'item "Mask the other way around"'; has 'tool "Hook" true'; has 'checkbox "Y" true'; has 'tab "Tool Select" true'
said="$(do_it sculpt --do "move 640 400; press left; move 690 380; release left; key ctrl+s; type ~/clay; key Enter; $away; shot a.ppm")"
said="$(do_it clay.bee --do "run view.shading kind=Material; run tool.sculpt; $away; shot b.ppm")"
n="$(differ a b)"; ((n == 0)) || fail "opened again it looks different: $n pixels: $said"
said="$(do_it sculpt --do "key ctrl+Tab; key Tab; move 700 400; key ctrl+Tab; dump")"
has 'tab "Edit mode" false'; has 'tab "Tool Sculpt" true'
echo "ok: the brush's keys, menu and panel, and the file"

# How much a bone pulls: the figure's chest is around 480, 250, and its left lower arm around 557, 190.
said="$(do_it weights --do "$away; shot a.ppm; move 480 170; press left; move 485 160; release left; $away; shot b.ppm; key ctrl+z; $away; shot c.ppm; move 480 170; press left; move 485 160; key Escape; release left; $away; shot d.ppm; move 480 245; press shift+left; release shift+left; $away; shot e.ppm; dump; move 556 190; press alt+left; release alt+left; $away; shot f.ppm; dump")"
n="$(differ a b)"; ((n > 300)) || fail "a stroke of weights shows on $n pixels: $said"
n="$(differ a c)"; ((n == 0)) || fail "undone it isn't gone: $n"
n="$(differ a d)"; ((n == 0)) || fail "Escape doesn't drop it: $n"
n="$(differ a f)"; ((n > 3000)) || fail "another bone looks the same: $n"
has 'menu "Bone" Chest'; has 'menu "Bone" Forearm.L'
said="$(do_it weights --do "move 480 170; press right; release right; dump; click Work out again; dump; click Both sides; click Head; dump;")"
has 'item "Bone under the pointer"'; has 'menu "Bone" Head'; has 'tab "Both sides" true'
said="$(do_it --do "run select.object name=Cube; run tool.weigh")"
has "bound"
echo "ok: painting bone weights"
[[ "${1:-}" != quick ]] || exit 0

rt="${1:-../beemodelrt}"
[[ -f "$rt/BeeModel/scene/src/sculpt.rt" ]] || { echo "test_sculpting.sh: no beemodelrt at $rt" >&2; exit 1; }
blood build bee_clay_interop.main -o "$tmp/blood"
libs=(-L "$tmp")
for c in BeeUi/calc BeeUi/wire BeeUi/commands BeeUi/mcp BeeModel/files BeeModel/exchange BeeModel/physics BeeModel/scene BeeModel/render BeeModel/ops; do
    n="bee_$(basename "$c")"; mkdir "$tmp/$n"
    for f in "$rt/$c"/src/*.rt; do sed '/^#!\[\(dialect(Rust)\|never_panics\)\]$/d' "$f" > "$tmp/$n/$(basename "$f" .rt).rs"; done
    if [[ -d "$rt/$c/plain" ]]; then cp "$rt/$c"/plain/*.rs "$tmp/$n/"; fi
    if [[ $n == bee_scene ]]; then
        # Both the same, but rounded in another order: which of two points with one height comes first, and the size of a pixel.
        sed -i 's/all\[from\.\.to\]\.select_nth_unstable_by(half, .*/halve(\&mut all[from..to], half, \&|i| place(i).get(axis));/' "$tmp/$n/sculpt.rs"
        cat BeeModel/clay_interop/rattle/halve.rs >> "$tmp/$n/sculpt.rs"
        sed -i 's|depth / self.distance \* self.half() \* 2.0 / h.max(1.0)|depth / self.distance * (self.half() * 2.0 / h.max(1.0))|' "$tmp/$n/camera.rs"
    fi
    rustc --edition 2024 -O -Awarnings --crate-type rlib --crate-name "$n" "$tmp/$n/lib.rs" "${libs[@]}" -o "$tmp/lib$n.rlib"
    libs+=(--extern "$n=$tmp/lib$n.rlib")
done
rustc --edition 2024 -O BeeModel/clay_interop/rattle/run.rs "${libs[@]}" -o "$tmp/rattle"
cases="BeeModel/clay_interop/cases.py"
"$tmp/blood" scene "$tmp/things.bee"
python3 -I $cases make 300 "$tmp/cases"
"$tmp/rattle" "$tmp/things.bee" "$tmp/cases" "$tmp/by_rattle" & one=$!
"$tmp/blood" "$tmp/things.bee" "$tmp/cases" "$tmp/by_blood"
wait $one
python3 -I $cases compare "$tmp/cases" "$tmp/by_rattle" "$tmp/by_blood"
