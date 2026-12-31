#!/usr/bin/env bash
# Whether things fall as they do in beemodelrt: both let the same worlds go, heaps, walls, slopes, chains, lifts, what breaks, cloth, soft things, wind, and
# where everything is has to be the same to the last bit after each frame.
#
#   tools/test_physics.sh [BEEMODELRT]    beemodelrt's checkout (../beemodelrt)
#
# beemodelrt's code is built by rustc, as its own `./run.sh rust` does, so this needs no Rattle, and proves nothing about it.
set -euo pipefail
cd "$(dirname "$0")/.."
rt="${1:-../beemodelrt}"
[[ -f "$rt/BeeModel/physics/src/world.rt" ]] || { echo "test_physics.sh: no beemodelrt at $rt" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/src"
for f in "$rt"/BeeModel/physics/src/*.rt; do
    # The two round the last bit of these differently in 32 bits; worked out in 64 bits they agree.
    sed -E '/^#!\[(dialect\(Rust\)|never_panics)\]$/d' "$f" > "$tmp/src/$(basename "$f" .rt).rs"
done
cp "$rt"/BeeModel/physics/plain/*.rs "$tmp/src/"
python3 -I - "$tmp/src" <<'P'
import pathlib, re, sys
d = pathlib.Path(sys.argv[1])
for n in ("vector.rs", "joint.rs", "touch.rs", "world.rs", "field.rs", "sheet.rs", "drape.rs", "spray.rs", "pool.rs", "parts.rs"):
    s = (d / n).read_text()
    if n != "parts.rs":
        s = re.sub(r"\.(sin|cos)\(\)", r".\1_64()", s)
        s = re.sub(r"\.(exp|cbrt)\(\)", r".\1_64()", s)
        s = re.sub(r"\.(atan2|powf)\(", r".\1_64(", s)
        s = s.replace("use crate::", "use crate::vector::In64;\nuse crate::", 1) if n != "vector.rs" else s + """
pub trait In64 { fn sin_64(self) -> f32; fn cos_64(self) -> f32; fn atan2_64(self, o: f32) -> f32; fn powf_64(self, o: f32) -> f32; fn exp_64(self) -> f32; fn cbrt_64(self) -> f32; }
impl In64 for f32 { fn sin_64(self) -> f32 { (self as f64).sin() as f32 } fn cos_64(self) -> f32 { (self as f64).cos() as f32 } fn atan2_64(self, o: f32) -> f32 { (self as f64).atan2(o as f64) as f32 } fn powf_64(self, o: f32) -> f32 { (self as f64).powf(o as f64) as f32 } fn exp_64(self) -> f32 { (self as f64).exp() as f32 } fn cbrt_64(self) -> f32 { (self as f64).cbrt() as f32 } }
"""
    (d / n).write_text(s)
P
rustc --edition 2024 -O -Awarnings --crate-type rlib --crate-name bee_physics "$tmp/src/lib.rs" -o "$tmp/libbee_physics.rlib" & one=$!
blood build bee_physics_interop.main -o "$tmp/blood"
wait $one
rustc --edition 2024 -O BeeModel/physics_interop/rattle/run.rs --extern "bee_physics=$tmp/libbee_physics.rlib" -o "$tmp/rattle"
python3 -I BeeModel/physics_interop/cases.py make "$tmp/worlds"
# Its one and Blood's three: one contact after the other, in lots of many at once, and those with many threads. The last one
# alone, since it takes all threads.
for k in 0 1 2; do mkdir "$tmp/$k"; ln -s "$tmp"/worlds/*.world "$tmp/$k/"; done
"$tmp/rattle" "$tmp/worlds" 1 & a=$!
"$tmp/blood" "$tmp/0" 0 & b=$!
"$tmp/blood" "$tmp/1" 1 & c=$!
wait $a; wait $b; wait $c
"$tmp/blood" "$tmp/2" 2
bad=0
for k in 0 1 2; do
    case $k in 0) echo "One contact after the other:" ;; 1) echo "In lots:" ;; 2) echo "In lots, with many threads:" ;; esac
    cp "$tmp"/worlds/*.rattle "$tmp/$k/"
    python3 -I BeeModel/physics_interop/cases.py compare "$tmp/$k" || bad=1
done
exit $bad
