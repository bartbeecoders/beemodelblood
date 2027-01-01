#!/usr/bin/env bash
# Whether BeeModel finds the same in Blender and glTF files as beemodelrt does, and makes the same scene of it: both read the
# samples, random glTF files and some thousand damaged ones, and what they found and made is compared. Then both write some of
# those scenes as GLB, OBJ, STL and STEP files, which have to be the same. Numbers may differ by rounding (a hundred thousandth), and
# 1 in 50 of the damaged ones otherwise: where beemodelrt keeps nonsense, or what this version doesn't have; and but for glTF files with several
# movements, of which beemodelrt takes only the first. And random skeletons bend
# random shapes in both.
#
#   tools/test_blender.sh [BEEMODELRT [FOLDER]]    beemodelrt's checkout (../beemodelrt), and a folder of more .blend, .glb and .gltf files to try
#
# beemodelrt's code is built by rustc, as its own `./run.sh rust` does, so this needs no Rattle, and proves nothing about it.
# BeeModel/blend_interop/make.py makes more files, with the `bpy` that Blender has on PyPI.
set -euo pipefail
cd "$(dirname "$0")/.."
rt="${1:-../beemodelrt}"; more="${2:-}"
[[ -f "$rt/BeeModel/ops/src/world.rt" ]] || { echo "test_blender.sh: no beemodelrt at $rt" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
blood build bee_blend_interop.main -o "$tmp/blood" & one=$!
libs=(-L "$tmp")
for c in BeeUi/calc BeeUi/wire BeeUi/commands BeeUi/mcp BeeModel/files BeeModel/exchange BeeModel/physics BeeModel/scene BeeModel/render BeeModel/ops; do
    n="bee_$(basename "$c")"; mkdir "$tmp/$n"
    for f in "$rt/$c"/src/*.rt; do sed '/^#!\[\(dialect(Rust)\|never_panics\)\]$/d' "$f" > "$tmp/$n/$(basename "$f" .rt).rs"; done
    if [[ -d "$rt/$c/plain" ]]; then cp "$rt/$c"/plain/*.rs "$tmp/$n/"; fi
    rustc --edition 2024 -O -Awarnings --crate-type rlib --crate-name "$n" "$tmp/$n/lib.rs" "${libs[@]}" -o "$tmp/lib$n.rlib"
    libs+=(--extern "$n=$tmp/lib$n.rlib")
done
for r in run bring; do rustc --edition 2024 -O -Awarnings "BeeModel/blend_interop/rattle/$r.rs" "${libs[@]}" -o "$tmp/$r"; done
wait $one
cases="BeeModel/blend_interop/cases.py"
# What they read, and what they make of it. The third word: how many of a hundred may differ.
both() {
    "$tmp/run" "$1" "$tmp/read_rattle" & one=$!; "$tmp/blood" "$1" "$tmp/read_blood"; wait $one
    python3 -I $cases compare "$tmp/read_rattle" "$tmp/read_blood" "$2"
    rm -rf "$tmp"/made_*; mkdir "$tmp/made_rattle" "$tmp/made_blood"
    "$tmp/bring" scenes "$1" "$tmp/made_rattle" & one=$!; "$tmp/blood" scenes "$1" "$tmp/made_blood"; wait $one
    for by in rattle blood; do "$tmp/bring" told "$tmp/made_$by" "$tmp/scenes_$by"; done
    python3 -I $cases compare "$tmp/scenes_rattle" "$tmp/scenes_blood" "$2" "$tmp/read_blood.more"
}
mkdir -p "$tmp/files/beside" "$tmp/open" "$tmp/harm"
cp BeeModel/blend/samples/*.blend "$tmp/files/"; cp BeeModel/blend/samples/scene_53.blend "$tmp/files/beside/b.blend"
echo "samples:"; both "$tmp/files" 0; cp -r "$tmp/made_rattle" "$tmp/samples_rattle"
if [[ -n "$more" ]]; then echo "more:"; both "$more" 0; fi
"$tmp/blood" unpack "$tmp/files" "$tmp/open"
python3 -I $cases harm "$tmp/open" "$tmp/harm" 80
echo "damaged:"; both "$tmp/harm" 2
made="BeeModel/blend_interop/gltf.py"
mkdir "$tmp/gltf" "$tmp/gltf_harm"; python3 -I $made make "$tmp/gltf" 400; cp BeeModel/gltf/samples/toys.glb "$tmp/gltf/"
# One in some hundred stands between two turns that are as near.
echo "glTF:"; both "$tmp/gltf" 1
mkdir "$tmp/scenes" "$tmp/out_rattle" "$tmp/out_blood"; cp "$tmp"/made_rattle/g_0[01]*.bee "$tmp"/made_rattle/toys* "$tmp/scenes/"
echo "exported:"
"$tmp/bring" exports "$tmp/scenes" "$tmp/out_rattle" & one=$!; "$tmp/blood" exports "$tmp/scenes" "$tmp/out_blood"; wait $one
python3 -I $cases exports "$tmp/out_rattle" "$tmp/out_blood"
# Random skeletons that bend random shapes. In beemodelrt too some of them jump when a bone is longer by its last bit.
mkdir "$tmp/skeletons" "$tmp/bent_rattle" "$tmp/bent_blood"; "$tmp/blood" skeletons "$tmp/skeletons"
cp "$tmp"/samples_rattle/bo[un]*.bee "$tmp/skeletons/"
echo "bent by bones:"
"$tmp/bring" exports "$tmp/skeletons" "$tmp/bent_rattle" & one=$!; "$tmp/blood" exports "$tmp/skeletons" "$tmp/bent_blood"; wait $one
python3 -I $cases exports "$tmp/bent_rattle" "$tmp/bent_blood" 10 boned
python3 -I $made harm "$tmp/gltf" "$tmp/gltf_harm" 10
echo "damaged glTF:"; both "$tmp/gltf_harm" 2
