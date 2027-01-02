#!/usr/bin/env bash
# Unwraps in BeeModel by scripts, without a window: seams, the menus, and the UV editor.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
# As high as the places in the scripts below are for, with the line at the bottom of the window.
do_it() { local s=(--size 1280x824); [[ " $* " != *" --size "* ]] || s=(); timeout 120 "$model" "$@" "${s[@]}" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
is() { [[ "$2" == "$3" ]] || fail "$1: '$2' and not '$3' in: $said"; }
# What the N-th uv.told says; and the N-th place of a name, as in `place Picture 2`: x y w h.
told() { grep -E '^Cube: ' <<<"$said" | sed -n "${1}p"; }
place() { grep -F "place \"$1\"" <<<"$said" | sed -n "${2}p" | sed 's/.*\[\(.*\)\]/\1/'; }
same() { cmp -s "$1" "$2"; }
# The UV editor is at the left, with the picture from 20, 208 to 459, 646; the cube's six islands fill the lower two thirds of it.
begin="run app.layout kind=UV; run select.object name=Cube"
six="$begin; run uv.seams_sharp; run uv.unwrap"

# Without a map it says how to get one; and U asks in the view.
said="$(do_it --do "$begin; dump; click As a box; run uv.told; key ctrl+z; run uv.told; move 700 600; key U; dump; click Unwrap in patches; run uv.told; key ctrl+z; click Object; click Unwrap; dump")"
has 'button "Unwrap"'
is "as a box" "$(told 1)" "Cube: 0 seams, 6 islands, 65% of the picture is used, angles are off by 0.0°, sizes by 0%"
is "undone" "$(told 2)" "Cube: no map, 0 seams"
has 'item "Seams where it bends"'; has 'submenu "Unwrap"'
is "in patches" "$(told 3)" "$(told 1)"
echo "ok: a mesh is unwrapped from the editor and by U"

# A click takes an island; G with a click or a number, or a drag with a tool, moves it, and the view follows; Escape leaves it.
flat="Cube: 12 seams, 6 islands, 65% of the picture is used, angles are off by 0.0°, sizes by 0%"
pick="move 90 430; press left; release left"
said="$(do_it --do "$six; run uv.told; $pick; key G; move 236 430; key Enter; run uv.told; key ctrl+z; run uv.told; key G; move 90 300; key Escape; run uv.told; key G; key X; key 0; key .; key 5; key Enter; run uv.told; key ctrl+z; run tool.move; wait 1; move 90 430; press left; move 160 430; move 236 430; release left; run uv.told; key ctrl+z; wait 1; move 90 430; press left; move 160 430; press right; release right; release left; run uv.told")"
is "at first" "$(told 1)" "$flat"
[[ "$(told 2)" == *"lies over something else"* ]] || fail "G and a click: $said"
is "undone" "$(told 3)" "$flat"
is "Escape" "$(told 4)" "$flat"
[[ "$(told 5)" == *"lies over something else"* ]] || fail "typed: $said"
is "a drag with the tool" "$(told 6)" "$(told 2)"
is "the right button drops it" "$(told 7)" "$flat"
do_it --do "$six; run uv.squares; $pick; move 700 700; shot a.ppm; move 90 430; key G; move 130 390; shot b.ppm; key Escape; move 700 700; shot c.ppm" >/dev/null
same a.ppm c.ppm || fail "Escape doesn't put it back"
python3 - <<'P' || fail "the picture on the cube doesn't follow the map"
def right(n):
    d = open(n, "rb").read(); i = len(d) - 1280 * 824 * 3
    return [d[i + (y * 1280 + 485) * 3:i + (y * 1280 + 955) * 3] for y in range(60, 790)]
a, b, c = right("a.ppm"), right("b.ppm"), right("c.ppm")
raise SystemExit(0 if a != b and a == c else 1)
P
echo "ok: islands are chosen and moved, and the view follows"

# A box of places, more with Shift, all of the island with Ctrl+L; corners are joined, and islands packed again.
said="$(do_it --do "$six; move 100 700; key 1; move 10 340; press left; move 60 380; release left; key S; key 0; key Enter; run uv.told; key ctrl+l; key G; key X; key 2; key Enter; run uv.told; key P; run uv.told; key 4; key A; key W; run uv.told; key alt+a; key G; dump")"
is "one place alone has nothing to scale" "$(told 1)" "$flat"
[[ "$(told 2)" == *"55% of the picture"* || "$(told 2)" == *"54% of the picture"* ]] || fail "the whole island moved out: $said"
is "packed" "$(told 3)" "$flat"
[[ "$(told 4)" == "Cube: 12 seams, 1 island,"* ]] || fail "joined: $said"
echo "ok: places, islands and packing by keys"

# Seams in edit mode, by keys and the menu; what is selected there is what the editor is about.
said="$(do_it --do "$begin; key Tab; move 700 600; key 2; key A; key shift+s; run uv.told; key ctrl+z; run mesh.select_none; key 3; run mesh.select_facing way=0,0,1; key 2; click Mesh; click Seams and sharp edges; click Mark as seam; run uv.told; key U; click Unwrap along the seams; run uv.told; key 3; dump; key alt+s; run uv.told; shot a.ppm; key ctrl+z; shot b.ppm")"
is "all edges" "$(told 1)" "Cube: no map, 12 seams"
is "four of them" "$(told 2)" "Cube: no map, 4 seams"
[[ "$(told 3)" == "Cube: 4 seams, 2 islands,"* || "$(told 3)" == "Cube: 4 seams, "* ]] || fail "along them: $said"
is "none" "$(told 4 | cut -d, -f1)" "Cube: 0 seams"
! same a.ppm b.ppm || fail "seams aren't shown"
echo "ok: seams"

# The wheel zooms about the pointer, the middle button moves the picture, and Home shows all of it.
said="$(do_it --do "$six; move 240 427; wheel -2; dump; press middle; move 260 447; release middle; dump; key Home; dump; run app.areas")"
read -r _ _ w0 _ <<<"$(place Picture 1)"; read -r x1 y1 _ _ <<<"$(place Picture 1)"; read -r x2 y2 _ _ <<<"$(place Picture 2)"
(( w0 > 500 )) || fail "the wheel: $said"
is "moved by 20, 20" "$((x2 - x1)) $((y2 - y1))" "20 20"
is "Home" "$(place Picture 3)" "20 208 439 439"
has "UV_editor"
echo "ok: looking around"

# How far it is stretched, in colours; test squares, which come and go; and all of it is saved.
do_it --do "$begin; run uv.project from=Ball; move 700 700; shot a.ppm; click Stretch; move 700 700; shot b.ppm; click Stretch; move 700 700; shot c.ppm" >/dev/null
same a.ppm c.ppm || fail "the colours don't go away"
! same a.ppm b.ppm || fail "no colours show the stretch"
said="$(do_it --do "$six; click Test squares; run material.list; key ctrl+s; type ~/box; key Enter; click Test squares; run material.list")"
is "the squares come and go" "$(grep -c 'wrap=Map' <<<"$said")" "1"
said="$(do_it box.bee --do "run select.object name=Cube; run uv.told; run material.list")"
is "saved" "$(told 1)" "$flat"
has "Squares.png"; has "wrap=Map"
echo "ok: stretch, squares, and the file"
