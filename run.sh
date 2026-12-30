#!/usr/bin/env bash
# Build and run. Needs Blood (README.md) and what tools/deps_ubuntu.sh installs.
#
#   ./run.sh                    the first window
#   ./run.sh first --shot OUT.ppm   the same as a picture, without a window
#   ./run.sh build              only build, into build/
#   ./run.sh test               the packages' tests
#   ./run.sh window             test the window itself, without a screen (tools/test_window.sh)
#   ./run.sh files              compare .bee files with what beemodelrt makes of them (tools/test_files.sh)
set -euo pipefail
from="$PWD"
cd "$(dirname "$0")"
command -v blood >/dev/null || { echo "run.sh: no blood on PATH; see README.md" >&2; exit 1; }
# The C has #embed, which clang knows from 19 on.
if [[ -z "${BLOOD_CC:-}" ]]; then
    for cc in clang-22 clang-21 clang-20 clang-19 clang; do command -v $cc >/dev/null && { BLOOD_CC="$cc"; break; }; done
fi
export BLOOD_CC="${BLOOD_CC:-clang}"
what="${1:-first}"; shift || true
# What the C includes, made anew if a source of it changed.
gen=BeeUi/window/gen/window
if [[ ! -e "$gen/ui.frag.inc" || -n "$(find BeeUi/window/c BeeUi/window/shaders tools/gen_window.sh -newer "$gen/ui.frag.inc" -print -quit)" ]]; then tools/gen_window.sh; fi
mkdir -p build
build() { blood build first.main -o build/first; }
case "$what" in
    first) build; exe="$PWD/build/first"; cd "$from"; exec "$exe" "$@" ;;
    build) build ;;
    test) blood check; blood lint; blood test "$@" ;;
    window) build; tools/test_window.sh ;;
    files) exec tools/test_files.sh "$@" ;;
    *) echo "run.sh: what is $what? See the top of this file." >&2; exit 2 ;;
esac
