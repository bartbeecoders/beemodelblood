#!/usr/bin/env bash
# Build and run. It says what is missing, and how to install that.
#
#   ./run.sh                    the widgets, in a window
#   ./run.sh widgets --do "click File; shot OUT.ppm"   without a window, by a script (BeeUi/shell/src/script.blood)
#   ./run.sh build              only build, into build/
#   ./run.sh test               the packages' tests
#   ./run.sh window             test the window itself, without a screen (tools/test_window.sh)
#   ./run.sh files              compare .bee files with what beemodelrt makes of them (tools/test_files.sh)
set -euo pipefail
from="$PWD"
cd "$(dirname "$0")"
# Where Blood's installer puts it, if the shell doesn't know that yet.
command -v blood >/dev/null || PATH="$HOME/.blood/bin:$PATH"
# The C has #embed, which clang knows from 19 on.
if [[ -z "${BLOOD_CC:-}" ]]; then
    for cc in clang-22 clang-21 clang-20 clang-19 clang; do command -v $cc >/dev/null && { BLOOD_CC="$cc"; break; }; done
fi
export BLOOD_CC="${BLOOD_CC:-clang}"
missing=()
for tool in "$BLOOD_CC" glslc wayland-scanner; do command -v "$tool" >/dev/null || missing+=("$tool"); done
if ((${#missing[@]})); then
    echo "run.sh: not found: ${missing[*]}. To install what the build needs:" >&2
    echo "  Arch, Omarchy:  sudo pacman -S --needed clang lld shaderc wayland libxkbcommon fontconfig vulkan-headers vulkan-icd-loader" >&2
    echo "  Ubuntu 24.04:   sudo tools/deps_ubuntu.sh" >&2
    exit 1
fi
if ! command -v blood >/dev/null; then
    echo "run.sh: Blood isn't installed. Get its installer, read it, and run it:" >&2
    echo "  curl -fsSL https://blood-lang.org/install.sh -o /tmp/blood-install.sh" >&2
    echo "  sh /tmp/blood-install.sh --version 0.0.27" >&2
    exit 1
fi
what="${1:-widgets}"; shift || true
# What the C includes, made anew if a source of it changed.
gen=BeeUi/window/gen/window
if [[ ! -e "$gen/ui.frag.inc" || -n "$(find BeeUi/window/c BeeUi/window/shaders tools/gen_window.sh -newer "$gen/ui.frag.inc" -print -quit)" ]]; then tools/gen_window.sh; fi
mkdir -p build
build() { blood build widgets.main -o build/widgets; }
case "$what" in
    widgets) build; exe="$PWD/build/widgets"; cd "$from"; exec "$exe" "$@" ;;
    build) build ;;
    test) blood check; blood lint; blood test "$@" ;;
    window) build; tools/test_window.sh ;;
    files) exec tools/test_files.sh "$@" ;;
    *) echo "run.sh: what is $what? See the top of this file." >&2; exit 2 ;;
esac
