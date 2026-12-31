#!/usr/bin/env bash
# Whether BeeModel/exchange and BeeModel/step find the same in OBJ, STL, MTL, STEP, PNG, JPEG, HDR and EXR files as beemodelrt does: both read some
# thousands of made ones, whole and damaged, and the results are compared to the last bit; of STEP to a hundred thousandth, as
# cosines and roots aren't rounded alike everywhere (for the same reason 1 in 100 of the damaged STEP files may differ more).
#
#   tools/test_exchange.sh [BEEMODELRT [FOLDER]]    beemodelrt's checkout (../beemodelrt), and more files to try
#
# beemodelrt's code is built by rustc, as its own `./run.sh rust` does, so this needs no Rattle, and proves nothing about it.
set -euo pipefail
cd "$(dirname "$0")/.."
rt="${1:-../beemodelrt}"; more="${2:-}"
[[ -f "$rt/BeeModel/exchange/src/obj.rt" ]] || { echo "test_exchange.sh: no beemodelrt at $rt" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/files"
blood build bee_exchange_interop.main -o "$tmp/blood" & one=$!
libs=(-L "$tmp")
for c in BeeUi/wire BeeModel/exchange; do
    n="bee_$(basename "$c")"; mkdir "$tmp/$n"
    for f in "$rt/$c"/src/*.rt; do sed '/^#!\[\(dialect(Rust)\|never_panics\)\]$/d' "$f" > "$tmp/$n/$(basename "$f" .rt).rs"; done
    if [[ -d "$rt/$c/plain" ]]; then cp "$rt/$c"/plain/*.rs "$tmp/$n/"; fi
    rustc --edition 2024 -O -Awarnings --crate-type rlib --crate-name "$n" "$tmp/$n/lib.rs" "${libs[@]}" -o "$tmp/lib$n.rlib"
    libs+=(--extern "$n=$tmp/lib$n.rlib")
done
rustc --edition 2024 -O BeeModel/exchange_interop/rattle/run.rs "${libs[@]}" -o "$tmp/rattle"
wait $one
"${PYTHON:-python3}" -I BeeModel/exchange_interop/cases.py make "$tmp/files" 3000 BeeModel/step/samples
if [[ -n "$more" ]]; then find "$more" -type f \( -name '*.obj' -o -name '*.stl' -o -name '*.mtl' -o -name '*.step' \) -exec cp -t "$tmp/files" {} +; fi
"$tmp/rattle" "$tmp/files" "$tmp/by_rattle" & one=$!
"$tmp/blood" "$tmp/files" "$tmp/by_blood"
wait $one
"${PYTHON:-python3}" -I BeeModel/exchange_interop/cases.py compare "$tmp/by_rattle" "$tmp/by_blood"
