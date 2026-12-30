#!/usr/bin/env bash
# Builds both programs into out/, and records the steps. Needs rustc 1.89 or later, Python 3 and Blood 0.0.27.
#   ./build.sh PATH/TO/beemodelrt        (commit a4b5208)
set -euo pipefail
rt="$(realpath "$1")"
cd "$(dirname "$0")"
rm -rf out && mkdir -p out/src out/rec
for f in "$rt"/BeeModel/physics/src/*.rt; do sed '/^#!\[\(dialect(Rust)\|never_panics\)\]$/d' "$f" > "out/src/$(basename "$f" .rt).rs"; done
(cd out/src && patch -p1 --quiet < ../../reference/hooks.patch)
cp reference/replay.rs out/src/
sed '/^#!\[dialect(Rust)\]$/d; /^fn main() {$/,$d' "$rt/BeeModel/physbench/src/main.rt" > out/replaybench.rs
cat reference/replaybench.rs >> out/replaybench.rs
# The same source as Rattle's, with its own file for eight numbers at once (std::simd), which stable rustc only takes with this.
export RUSTC_BOOTSTRAP=1
o=(--edition 2024 -C opt-level=3 -C target-cpu=x86-64-v3 -Awarnings)
rustc "${o[@]}" --crate-type rlib --crate-name bee_physics out/src/lib.rs -o out/libbee_physics.rlib
rustc "${o[@]}" out/replaybench.rs --extern bee_physics=out/libbee_physics.rlib -o out/reference
python3 blood/gen.py
(cd blood && blood build --opt 3 -o ../out/blood)
out/reference out/rec 1 write > /dev/null
echo "built; now ./measure.py"
