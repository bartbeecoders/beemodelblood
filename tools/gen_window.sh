#!/usr/bin/env bash
# Makes what the C of BeeUi/window includes: Wayland's protocols as C, and the shaders as numbers.
# Into BeeUi/window/gen, which git ignores. Blood compiles the rest itself (BeeUi/window/package.blood).
set -euo pipefail
cd "$(dirname "$0")/../BeeUi/window"
rm -rf gen; mkdir -p gen/window
for x in c/*.xml; do
    p="$(basename "$x" .xml)"
    wayland-scanner client-header "$x" "gen/window/$p.h"
    wayland-scanner private-code "$x" "gen/window/$p.c"
done
for s in ui.vert ui.frag; do glslc --target-env=vulkan1.3 -O -mfmt=num "shaders/$s" -o "gen/window/$s.inc"; done
