#!/usr/bin/env bash
# Whether meshes are laid flat as beemodelrt does it: both unwrap and pack the same meshes with random seams, sound ones and broken
# ones, in every way, and the maps are compared. And how long that takes with many faces.
#
#   tools/test_unwrapping.sh [BEEMODELRT]    beemodelrt's checkout (../beemodelrt)
#
# beemodelrt's code is built by rustc, as its own `./run.sh rust` does, so this needs no Rattle, and proves nothing about it.
set -euo pipefail
cd "$(dirname "$0")/.."
rt="${1:-../beemodelrt}"
[[ -f "$rt/BeeModel/scene/src/unwrap.rt" ]] || { echo "test_unwrapping.sh: no beemodelrt at $rt" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
blood build bee_uv_interop.main -o "$tmp/blood"
libs=(-L "$tmp")
for c in BeeUi/calc BeeUi/wire BeeModel/files BeeModel/physics BeeModel/scene; do
    n="bee_$(basename "$c")"; mkdir "$tmp/$n"
    for f in "$rt/$c"/src/*.rt; do sed '/^#!\[\(dialect(Rust)\|never_panics\)\]$/d' "$f" > "$tmp/$n/$(basename "$f" .rt).rs"; done
    if [[ -d "$rt/$c/plain" ]]; then cp "$rt/$c"/plain/*.rs "$tmp/$n/"; fi
    # The two round the last bit of these differently in 32 bits, and a face may go to the other end of the picture for that.
    if [[ $n == bee_scene ]]; then sed -i 's/p\.y\.atan2(p\.x)/((p.y as f64).atan2(p.x as f64) as f32)/; s/p\.unit()\.z\.max(-1\.0)\.min(1\.0)\.asin()/((p.unit().z.max(-1.0).min(1.0) as f64).asin() as f32)/; s/(most\.max(1\.0)\.min(89\.0) \* 0\.017453292)\.cos()/((most.max(1.0).min(89.0) * 0.017453292) as f64).cos() as f32/' "$tmp/$n/unwrap.rs"; fi
    rustc --edition 2024 -O -Awarnings --crate-type rlib --crate-name "$n" "$tmp/$n/lib.rs" "${libs[@]}" -o "$tmp/lib$n.rlib"
    libs+=(--extern "$n=$tmp/lib$n.rlib")
done
rustc --edition 2024 -O BeeModel/uv_interop/rattle/run.rs "${libs[@]}" -o "$tmp/rattle"
cases="BeeModel/uv_interop/cases.py"
python3 -I $cases make "$tmp/cases"
"$tmp/rattle" "$tmp/cases" "$tmp/by_rattle" & one=$!
"$tmp/blood" "$tmp/cases" "$tmp/by_blood"
wait $one
python3 -I $cases compare "$tmp/cases" "$tmp/by_rattle" "$tmp/by_blood"
# One after the other, or they would slow each other down. beemodelrt lays islands out side by side; here there are one or two.
python3 -I $cases large "$tmp/large"
"$tmp/rattle" "$tmp/large" "$tmp/by_rattle"
"$tmp/blood" "$tmp/large" "$tmp/by_blood"
python3 -I $cases times "$tmp/by_rattle" "$tmp/by_blood"
