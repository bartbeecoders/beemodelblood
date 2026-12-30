#!/usr/bin/env bash
# Whether BeeModel/files reads and writes .bee files as beemodelrt does: both read the same files, whole and damaged ones,
# and write them again, and then each reads what the other wrote.
#
#   tools/test_files.sh [BEEMODELRT [FOLDER]]    beemodelrt's checkout (../beemodelrt), and more .bee files to try
#
# beemodelrt's code is built by rustc, as its own `./run.sh rust` does, so this needs no Rattle, and proves nothing about it.
set -euo pipefail
cd "$(dirname "$0")/.."
rt="${1:-../beemodelrt}"; more="${2:-}"
[[ -f "$rt/BeeModel/files/src/lib.rt" ]] || { echo "test_files.sh: no beemodelrt at $rt" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp"/{src,whole,damaged}
for f in "$rt"/BeeModel/files/src/*.rt; do sed '/^#!\[\(dialect(Rust)\|never_panics\)\]$/d' "$f" > "$tmp/src/$(basename "$f" .rt).rs"; done
rustc --edition 2024 -O -Awarnings --crate-type rlib --crate-name bee_files "$tmp/src/lib.rs" -o "$tmp/libbee_files.rlib"
rustc --edition 2024 -O BeeModel/files_interop/rattle/convert.rs --extern bee_files="$tmp/libbee_files.rlib" -o "$tmp/rattle"
blood build bee_files_interop.main -o "$tmp/blood"
cp BeeModel/files/samples/*.bee "$tmp/whole"
if [[ -n "$more" ]]; then cp "$more"/*.bee "$tmp/whole"; fi
"$tmp/rattle" make "$tmp/whole" "$tmp/damaged" 500
both() { # NAME: a folder that both read
    mkdir "$tmp/$1.rattle" "$tmp/$1.blood"
    "$tmp/rattle" convert "$tmp/$1" "$tmp/$1.rattle" & local a=$!
    "$tmp/blood" "$tmp/$1" "$tmp/$1.blood" || { echo "test_files.sh: the Blood version stopped at a file of $1" >&2; exit 1; }
    wait $a
    echo -n "$1: "; python3 -I BeeModel/files_interop/compare.py "$tmp/$1.rattle" "$tmp/$1.blood"
}
both whole
both damaged
# What each wrote, whole or from a damaged one, the other reads.
for by in rattle blood; do
    mkdir "$tmp/by_$by"
    find "$tmp/whole.$by" "$tmp/damaged.$by" -name '*.bee' -exec cp -t "$tmp/by_$by" {} +
    both "by_$by"
    # And all of it: none of them is refused.
    [[ $(ls "$tmp/by_$by" | wc -l) == $(ls "$tmp/by_$by.rattle"/*.bee | wc -l) ]] || { echo "test_files.sh: some that $by wrote can't be read" >&2; exit 1; }
done
