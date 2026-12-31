#!/usr/bin/env bash
# Changes materials in BeeModel, by scripts without a window: from the panel and by commands, on whole objects and on faces, with
# pictures from files, undo, and saving.
#
#   tools/test_materials.sh [KEEP]    KEEP: a folder for pictures of the window, to look at
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
samples="$PWD/BeeModel/exchange/samples"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp"; unset XDG_CONFIG_HOME
cd "$tmp"; mkdir "My pictures"; cp "$samples/crate.jpg" "My pictures/"; cp "$samples"/{tiles,lattice}.png "My pictures/"; printf 'no picture' > "My pictures/bad.png"
do_it() { timeout 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# The Nth line that was printed about a slot of an object.
slot() { grep "^\"$1\" slot=$2 " <<<"$said" | sed -n "${3}p"; }
tall="--size 1000x1200"
both="run select.object name=Torus; run select.object name=Cube extend=true"

# A drag in the panel is one step, for all that is of the material.
said="$(do_it $tall --do "run app.tab name=Material; $both; click Made of; click New material; run material.list; drag Roughness 60; run material.list; key ctrl+z; run material.list; key ctrl+z; run material.list; title")"
[[ "$(slot Torus 1 1)" == *'material="Material"'*roughness=0.450* && "$(slot Torus 1 2)" != "$(slot Torus 1 1)" ]] || fail "a new material: $said"
[[ "$(slot Torus 1 2 | cut -d' ' -f4-)" == "$(slot Cube 1 2 | cut -d' ' -f4-)" && "$(slot Torus 1 3)" == "$(slot Torus 1 1)" && "$(slot Torus 1 4)" == *'material=""'*roughness=0.300* ]] || fail "it isn't shared, or not undone: $said"
hasnt "* Untitled"
echo "ok: a material is shared, changed for all, and undone"

# The colour from its menu; another name; and a material of its own again.
said="$(do_it $tall --do "run app.tab name=Material; $both; click Made of; click New material; click Colour; click Hex; key ctrl+a; type #ff0000; key Enter; key Escape; click Its name; key ctrl+a; type Red \"paint\"; key Enter; dump; run material.list; run select.object name=Cone; click Made of; click Red \"paint\"; run material.list; click Made of; click Its own; drag Metallic -200; run material.list")"
has 'color "Colour" #ff0000'; has 'menu "Made of" Red "paint"'
[[ "$(slot Torus 1 1)" == *'material="Red \"paint\"" color=1.000,0.000,0.000'* && "$(slot Cone 1 1)" == *'color=1.000,0.000,0.000'* && "$(slot Cone 1 2)" == *'material="" color=1.000,0.000,0.000 metallic=0.000'* ]] || fail "colour and name: $said"
echo "ok: its colour and its name"

# One that isn't selected, but shown in the panel, is changed alone.
said="$(do_it $tall --do "run app.tab name=Material; run select.object name=Torus; try select.object name=Drill; click Drill; click Made of; click New material; run select.none; run object.show_all; run material.list; run select.object name=Torus; run material.list")"
[[ "$(slot Drill 1 1)" == *'material="Material"'* && "$(slot Torus 1 1)" == *'material=""'* ]] || fail "of a hidden one: $said"
echo "ok: only what the panel shows"

# In edit mode: faces of their own, and back. What was made is in the file.
box="run select.all; run object.delete; run object.add kind=Cube name=Box; key Tab; key 3; run mesh.select_none; run mesh.select_facing way=0,0,1"
said="$(do_it $tall --do "run app.tab name=Material; $box; click New material for these faces; dump; click Made of; click New material; try object.group; run mesh.select_none; run mesh.select_facing way=1,0,0; click Slot 2; click Put faces on it; click Slot 1; click Select its faces; run mesh.delete what=Faces; run scene.list; key ctrl+z; dump; key Tab; run object.set color=0,0,1 slot=2; run material.list; run view.all; shot faces.ppm; key ctrl+s; type ~/box; key Enter; title")"
has 'choice "Slot 2" true'; has '"Box" at=0.000,0.000,0.000 turn=0.000,0.000,0.000 scale=1.000,1.000,1.000 faces=2'; has "box.bee - BeeModel"
[[ "$(slot Box 1 1)" == *'faces=4 '* && "$(slot Box 2 1)" == *'faces=2 material="Material" color=0.000,0.000,1.000'* ]] || fail "faces on slots: $said"
was="$(slot Box 2 1)"
said="$(do_it box.bee $tall --do "run app.tab name=Material; run select.object name=Box; run material.list; click Slot 2; click Remove slot; run material.list; key ctrl+z; run material.list; title")"
[[ "$(slot Box 2 1)" == "$was" && "$(slot Box 2 2)" == "$was" && "$(slot Box 1 2)" == *'faces=6 '* ]] || fail "saved, removed and undone: $said"
hasnt "* box.bee"
echo "ok: faces have their own material, also from the file"

# A picture from the page: only pictures are there. It is seen, turns, comes off, and is in the file.
said="$(do_it $tall --preferences "$HOME/likes" --do "run app.tab name=Material; run select.object name=Cube; shot bare.ppm; click Picture; click Open a picture…; type ~/My pictures/; key Enter; dump; type crate; key Enter; dump; shot wood.ppm; click Lies; click Ball; run object.set picture_turn=90; run material.list; key ctrl+z; key ctrl+z; click Picture; click None; run material.list; shot off.ppm; key ctrl+z; key ctrl+s; type ~/wood; key Enter; title")"
has 'choice "crate.jpg"'; hasnt 'choice "box.bee"'; has 'menu "Picture" crate.jpg'; has "wood.bee - BeeModel"
grep -qxF "pictures $HOME/My pictures" likes || fail "the folder isn't kept: $(cat likes)"
[[ "$(slot Cube 1 1)" == *'color=1.000,1.000,1.000'*'picture="crate.jpg" wrap=Ball picture_size=1.000 picture_turn=90.000' && "$(slot Cube 1 2)" == *'color=0.850,0.450,0.200'* && "$(slot Cube 1 2)" != *picture* ]] || fail "the picture's values: $said"
said="$(do_it wood.bee $tall --do "run app.tab name=Material; run view.shading kind=Material; shot again.ppm; run file.texture have=1 slot=1; try file.texture have=2; try file.texture slot=2; try file.texture path=box.bee; run select.object name=Torus; click Picture; click crate.jpg; run material.list; run file.texture path=\"My pictures/tiles.png\"; run material.list; key ctrl+s; title")"
has 'no such picture'; has 'has a slot 2'; has "wood.bee - BeeModel"
[[ "$(slot Torus 1 1)" == *'picture="crate.jpg" wrap=Box'* && "$(slot Torus 1 2)" == *'picture="tiles.png"'* ]] || fail "one that is there, and another: $said"
python3 -I - bare.ppm wood.ppm off.ppm again.ppm <<'P' || fail "the picture isn't seen, or not after saving"
import sys
def view(p):
    d = open(p, 'rb').read(); w, h = 1000, 1200; d = d[-w * h * 3:]
    return [d[(y * w + x) * 3:(y * w + x) * 3 + 3] for y in range(60, h - 30) for x in range(100, 670)]
def off(a, b): return sum(1 for p, q in zip(a, b) if max(abs(i - j) for i, j in zip(p, q)) > 3)
bare, wood, without, again = map(view, sys.argv[1:])
assert off(bare, wood) > 5000 and off(bare, without) < 50 and off(wood, again) < 50, (off(bare, wood), off(bare, without), off(wood, again))
P
said="$(do_it $tall --do "run app.tab name=Material; run select.object name=Cube; click Picture; click Open a picture…; type ~/My pictures/bad.png; key Enter; dump; key Escape; title")"
has "bad.png can't be shown: it is no HDR, EXR, PNG or JPEG"; hasnt "* Untitled"
echo "ok: a picture is put on, taken off, and saved"

# Its light is in the view that follows light, at once.
glow="run select.object name=Torus; run object.set color=0,1,0 glow=0,1,0 strength=5"
said="$(do_it $tall --do "run app.tab name=Material; run view.shading kind=Rendered; run select.none; bench 4; shot dark.ppm; $glow; run select.none; bench 4; shot light.ppm; dump")"
if grep -q "can't follow light" <<<"$said"; then echo "not tested: Rendered, as this graphics card can't follow light"; else
    python3 -I - dark.ppm light.ppm <<'P' || fail "a glow isn't seen in Rendered"
import sys
def green(p):
    d = open(p, 'rb').read()[-1000 * 1200 * 3:]
    return sum(1 for y in range(60, 1170, 2) for x in range(100, 670, 2) for o in [(y * 1000 + x) * 3] if d[o + 1] > d[o] + 30 and d[o + 1] > d[o + 2] + 30)
a, b = green(sys.argv[1]), green(sys.argv[2]); assert b > a + 2000, (a, b)
P
    echo "ok: what glows is seen in Rendered"
fi
if [[ -n "${1:-}" ]]; then cp ./*.ppm "$1/"; fi
