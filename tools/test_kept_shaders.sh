#!/usr/bin/env bash
# What a driver makes of the shaders is kept from one start to the next, and only what is whole and of the same driver is given back to it. Without a window.
#   tools/test_kept_shaders.sh
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { echo "FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CACHE_HOME XDG_CONFIG_HOME XDG_DATA_HOME
trap 'chmod -R u+w "$HOME"; rm -rf "$HOME"' EXIT
cc="$(command -v clang clang-19 gcc cc | head -n 1 || true)"; [[ -n "$cc" ]] || { echo "test_kept_shaders: this needs a C compiler" >&2; exit 1; }
"$cc" -shared -fPIC -O1 -o "$HOME/card.so" tools/card_stand_in.c -ldl
cd "$HOME"
export STAND_IN_LOG="$HOME/log"
start() { : > log; LD_PRELOAD="$HOME/card.so" timeout -k 5 100 "$model" --do "bench 1" >said 2>&1 || fail "it doesn't start: $(head -c 3000 said)"; }
first() { [[ "$(head -n 1 log)" == "$1" ]] || fail "$2: $(head -n 3 log)"; }

start; first "nothing 0" "the first start brings something"
[[ "$(grep -c '^kept' log)" -ge 18 ]] && ! grep -q '^lost' log || fail "not all pipelines are kept: $(cat log)"
[[ "$(nproc)" == 1 || "$(grep '^kept' log | sort -u | wc -l)" -ge 2 ]] || fail "all on one thread"
kept=(.cache/beemodel-blood/*); [[ ${#kept[@]} == 1 && -s "${kept[0]}" ]] || fail "one file, not: ${kept[*]}"
was="$(stat -c %i "$kept")"; cp "$kept" good
start; first "brought 5000" "the second start brings nothing"
[[ "$(stat -c %i "$kept")" == "$was" ]] || fail "it was written again with nothing new in it"
# Cut off, damaged, empty, or something else: as if it weren't there, and then it is whole again.
again() { start; first "nothing 0" "$1 was given to the driver"; cmp -s "$kept" good || fail "$1 wasn't made whole again"; }
head -c 3000 good > "$kept"; again "a file that is cut off"
printf 'x' | dd of="$kept" bs=1 seek=4000 conv=notrunc 2>/dev/null; again "a damaged file"
: > "$kept"; again "an empty file"
head -c 9000 /dev/urandom > "$kept"; again "another file"
# A new driver.
STAND_IN_DRIVER=7 start; first "nothing 0" "another driver's"
STAND_IN_DRIVER=7 start; first "brought 5000" "the new driver's own wasn't kept"
# No place for it.
rm -rf .cache; echo "no folder" > .cache; start; first "nothing 0" "without a place"
XDG_CACHE_HOME="$HOME/other" start; [[ -s "$(echo other/beemodel-blood/*)" ]] || fail "XDG_CACHE_HOME doesn't count"
echo "ok: test_kept_shaders"
