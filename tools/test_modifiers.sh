#!/usr/bin/env bash
# Whether modifiers make the same of a mesh as they do in beemodelrt: both run a few thousand stacks on the same meshes, sound
# ones and broken ones, and the results are compared.
#
#   tools/test_modifiers.sh [BEEMODELRT]    beemodelrt's checkout (../beemodelrt)
#
# beemodelrt's code is built by rustc, as its own `./run.sh rust` does, so this needs no Rattle, and proves nothing about it.
set -euo pipefail
cd "$(dirname "$0")/.."
rt="${1:-../beemodelrt}"
[[ -f "$rt/BeeModel/scene/src/modify.rt" ]] || { echo "test_modifiers.sh: no beemodelrt at $rt" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
blood build bee_modify_interop.main -o "$tmp/blood"
libs=(-L "$tmp")
for c in BeeUi/calc BeeUi/wire BeeModel/files BeeModel/physics BeeModel/scene; do
    n="bee_$(basename "$c")"; mkdir "$tmp/$n"
    for f in "$rt/$c"/src/*.rt; do sed '/^#!\[\(dialect(Rust)\|never_panics\)\]$/d' "$f" > "$tmp/$n/$(basename "$f" .rt).rs"; done
    if [[ -d "$rt/$c/plain" ]]; then cp "$rt/$c"/plain/*.rs "$tmp/$n/"; fi
    # The two round the last bit of atan2 differently in 32 bits, and a bevel may take another of two edges for that.
    if [[ $n == bee_scene ]]; then sed -i 's/p\.cross(q)\.length()\.atan2(p\.dot(q))/((p.cross(q).length() as f64).atan2(p.dot(q) as f64) as f32)/' "$tmp/$n/tools.rs"; fi
    rustc --edition 2024 -O -Awarnings --crate-type rlib --crate-name "$n" "$tmp/$n/lib.rs" "${libs[@]}" -o "$tmp/lib$n.rlib"
    libs+=(--extern "$n=$tmp/lib$n.rlib")
done
rustc --edition 2024 -O BeeModel/modify_interop/rattle/run.rs "${libs[@]}" -o "$tmp/rattle"
python3 -I BeeModel/modify_interop/cases.py make "$tmp/cases"
"$tmp/rattle" "$tmp/cases" "$tmp/by_rattle" & one=$!
"$tmp/blood" "$tmp/cases" "$tmp/by_blood"
wait $one
python3 -I BeeModel/modify_interop/cases.py compare "$tmp/cases" "$tmp/by_rattle" "$tmp/by_blood"
