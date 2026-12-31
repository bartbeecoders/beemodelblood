#!/usr/bin/env bash
# Makes what the C of BeeModel/view includes: its shaders as numbers, and the window's header, as Blood lets no package
# reach into another's folder. Into BeeModel/view/gen, which git ignores.
set -euo pipefail
cd "$(dirname "$0")/../BeeModel/view"
rm -rf gen; mkdir -p gen/view
cp ../../BeeUi/window/c/bee_gpu.h gen/
jobs=()
for s in shaders/*.vert shaders/*.frag shaders/*.comp; do glslc --target-env=vulkan1.3 -O -mfmt=num "$s" -o "gen/view/$(basename "$s").inc" & jobs+=($!); done
# The tracer once more, as the one shader of a ray tracing pipeline: some GPUs run it faster so.
glslc --target-env=vulkan1.3 -O -mfmt=num -DPIPE -fshader-stage=rgen shaders/trace.comp -o gen/view/trace.rgen.inc & jobs+=($!)
# What is where, for the lines of ink: the same holes as in the picture.
glslc --target-env=vulkan1.3 -O -mfmt=num -DINK shaders/mesh.frag -o gen/view/there.frag.inc & jobs+=($!)
for j in "${jobs[@]}"; do wait "$j" || { rm -rf gen; exit 1; }; done
touch gen/view/done
