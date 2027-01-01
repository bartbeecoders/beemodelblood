#!/usr/bin/env bash
# Brings what makes a character of a drawing for BeeModel: Microsoft's TRELLIS.2 with trellis.cpp, which makes the body, and SkinTokens with skin-tokens.cpp, which puts bones in it.
# All of it works on this computer alone, on its graphics card.
#   ./run.sh get-drawing          the full one: 17.7 GB to fetch and on the disk
#   ./run.sh get-drawing small    with smaller numbers in it: 11.2 GB, and it needs less of the card's memory
# Both programs are free (MIT and Apache 2.0) and are built here, from the very sources that were looked at for this. TRELLIS.2, SkinTokens and BiRefNet, which cuts the figure out, are
# under the MIT licence, and DINOv3, which looks at the picture, under the DINOv3 License of Meta (https://ai.meta.com/resources/models-and-libraries/dinov3-license). None of them
# forbids to earn money with what is made, or claims anything of it.
# They go to ~/.local/share/beemodel-blood/drawing, or where BEE_DRAWING says. To get rid of them delete that folder.
set -euo pipefail
to=${BEE_DRAWING:-${XDG_DATA_HOME:-$HOME/.local/share}/beemodel-blood/drawing}
[[ "$to" == /* ]] || { echo "BEE_DRAWING has to begin with /" >&2; exit 2; }
picture=$(cd "$(dirname "$0")/.." && pwd)/BeeModel/ops/samples/drawing/robin.png
hub=https://huggingface.co/ilintar/trellis2-gguf/resolve/b351a711f70feb136c98297c501a69b28586e594
bones=https://huggingface.co/LocalAI-io/SkinTokens-GGUF/resolve/2c55d38ffe01871c6956103926cc4a40bd7acc8a/F16
case ${1:-} in
"") part= needs=22 parts=(
    "what looks at the picture, 0.6 GB:dinov3.gguf:b2e84087aebeb06440da4f5970413153f7f27f71ede7bab993e82accd839d936"
    "the rough shape, 2.6 GB:ss_flow.gguf:1dfbef1b80ddea422a6189ff9ac29a244c4482cfbaa01870a0c0ea76d3fb9ae6"
    "the shape, 2.6 GB:shape_flow_512.gguf:fef397f3600e2fab327a98b3edd3cc8377e9741eef870f3ea3f40235875828fb"
    "the fine shape, 2.6 GB:shape_flow_1024.gguf:7d0e9903bf132a5d78f289eaa2fa4050bcd52c689716406cbf66b76cdfa4656c"
    "what makes a surface of it, 0.9 GB:shape_dec.gguf:d3230b649031b55728da2d8818f092eab9ad6f1e72fd01f6cbff6bfada5d7d47"
    "the colours, 2.6 GB:tex_flow_512.gguf:0e81b8213191369dc023eb270650f0ccded29f39bf0bbb7a1fe5d4bcefc15b79"
    "the fine colours, 2.6 GB:tex_flow_1024.gguf:c0a51917c1e5a9dad4d8a49cdf47553e21fd47716d46e53c5f44fcc7bf7f3af1"
    "what makes a picture of them, 0.9 GB:tex_dec.gguf:858d1e0079254e1d1f0596d7fa3a747d21bfe80f83d810e735a1e0b9db550322") ;;
small) part=q8/ needs=15 parts=(
    "what looks at the picture, 0.3 GB:dinov3.gguf:0dd4ffd4b46a248f5b7d49c35275d68461fbf73f57ddb4c1fa8afb4f7bb45a0d"
    "the rough shape, 1.4 GB:ss_flow.gguf:ea6d8a42b20661a5c6a52e5ffbdc1df7aca9b212792193873b418c69f871422c"
    "the shape, 1.4 GB:shape_flow_512.gguf:29b639f4ff22ded8f91b619376a835f64b9874b0ebcadb9ac6c305195bf5d1f9"
    "the fine shape, 1.4 GB:shape_flow_1024.gguf:997e9fc10ab95fda11c4cd1cbaf425101980ac36a2ef80e9c83e0b9c4bfc9680"
    "what makes a surface of it, 0.9 GB:shape_dec.gguf:0de7c7a675022dd8696d526a9279e5a50b2a35c8a79452f434a72dc53d40f169"
    "the colours, 1.4 GB:tex_flow_512.gguf:389a2cbdda59d53b21e5989650d9d36b7ac603266eaef06712cd07a9fc377210"
    "the fine colours, 1.4 GB:tex_flow_1024.gguf:cb2cb3aee74ba09c018f918ed8c146bc7e4f96335b61fa0d1fc1ff1a7811e6da"
    "what makes a picture of them, 0.9 GB:tex_dec.gguf:88b4fced46455e02f316664d5c43584a311921dd9a1cdc1b7b7d981cca9214d4") ;;
*) echo "either nothing or small" >&2; exit 2 ;;
esac
parts+=("what cuts the figure out, 0.9 GB:birefnet.gguf:10c5dd4dcac904cf81c9a16180eb66f167dd52ab55867f54a44567b0b2babbc1"
    "what knows solid things, 0.1 GB:ss_dec.gguf:2790b5eecb261cc877d9bf175ce2bd6dd48cd65be8c042c5f5bc023dfca01cf7")
rig=("what feels the surface, 0.1 GB:mesh-encoder.gguf:532710809e3db6c54389dd6489c2aa3c768244868b9c197198d06fa664214527"
    "what knows how skin follows, 0.2 GB:skin-vae.gguf:dcd5859ac89bae62bcfd6b7823f9d0e2393b22364bcb19f84c1109af8e07455e"
    "what finds the bones, 0.9 GB:tokenrig.gguf:933529dc0e550fd499e2e1ae1c574c6d5852047c04832e7207304e184901ed82")
body=https://github.com/pwilkin/trellis.cpp body_is=6b9d57fb556641497e5b1e09a4b6b021e9c551c5
body_ggml=https://github.com/pwilkin/ggml body_ggml_is=f8697b33795db2ee6a2569b40853ca6aaa69f9b9
skin=https://github.com/localai-org/skin-tokens.cpp skin_is=43aac7b0fe45f5cd802365e6964c13bfc5e5fb52
skin_ggml=https://github.com/ggml-org/ggml skin_ggml_is=8c63e70982c95ceb862e3a1073a2c1beef75d60a

missing=()
for p in curl sha256sum git cmake ninja glslc c++; do command -v $p >/dev/null || missing+=("$p"); done
# CPATH has more places where the compiler looks.
for h in vulkan/vulkan.h spirv/unified1/spirv.hpp nlohmann/json.hpp; do
    there=; for at in ${CPATH:+${CPATH//:/ }} /usr/include /usr/local/include; do [ -e "$at/$h" ] && there=1; done
    [ "$there" ] || missing+=("$h")
done
if ((${#missing[@]})); then
    echo "Not found: ${missing[*]}. To install what this needs:" >&2
    echo "  Arch, Omarchy:  sudo pacman -S --needed git cmake ninja gcc shaderc vulkan-headers vulkan-icd-loader spirv-headers nlohmann-json" >&2
    echo "  Ubuntu 24.04:   sudo apt install git cmake ninja-build g++ glslc libvulkan-dev spirv-headers nlohmann-json3-dev" >&2
    exit 1
fi
mkdir -p "$to/models/body" "$to/models/bones"
# What is there of it already needs no more room.
has=$(($(du -sk "$to/models" | cut -f1) / 1048576))
free=$(($(df -Pk "$to" | awk 'NR == 2 { print $4 }') / 1048576))
((free + has >= needs)) || { echo "This needs $needs GB on the disk of $to, and $free GB are free" >&2; exit 1; }

# What was fetched halfway goes on from there the next time.
bring() { # what sum url into
    [ "$(cat "$to/$4.is" 2>/dev/null)" = "$2" ] && [ -e "$to/$4" ] && { echo "$1 is there already"; return; }
    echo "Fetching $1"
    curl -fL --retry 3 -C - --progress-bar -o "$to/$4.$2.part" "$3"
    echo "$2  $to/$4.$2.part" | sha256sum -c --quiet || { rm "$to/$4.$2.part"; echo "$1 isn't what it should be: it was thrown away, try again" >&2; exit 1; }
    mv "$to/$4.$2.part" "$to/$4"
    echo "$2" >"$to/$4.is"
}
# Exactly these sources: git itself checks that they are what their number says.
sources() { # url number into
    [ "$(git -C "$3" rev-parse HEAD 2>/dev/null)" = "$2" ] && [ -e "$3/.git/HEAD" ] && return
    mkdir -p "$3"
    git -C "$3" init -q
    git -C "$3" fetch -q --depth 1 "$1" "$2"
    git -C "$3" checkout -q --force FETCH_HEAD
}
build() { # folder number target where-it-is what-cmake-is-told...
    local at=$to/$1 is=$2 target=$3 made=$4; shift 4
    local log=$at/build.txt
    if ! { cmake -S "$at/source" -B "$at/build" -G Ninja -DCMAKE_BUILD_TYPE=Release "$@" && cmake --build "$at/build" --target "$target"; } >"$log" 2>&1; then
        tail -15 "$log" >&2
        echo "The program can't be built: all that was said is in $log" >&2
        exit 1
    fi
    ln -sf "build/$made" "$at/$target"
    echo "$is" >"$at/.is"
}
rm -f "$to/ready"
if [ "$(cat "$to/body/.is" 2>/dev/null)" != $body_is ] || [ ! -e "$to/body/trellis-cli" ]; then
    echo "Building the program for bodies: a few minutes"
    sources $body $body_is "$to/body/source"
    sources $body_ggml $body_ggml_is "$to/body/source/thirdparty/ggml"
    # BeeModel reads PNG and JPEG, and no WebP.
    build body $body_is trellis-cli trellis-cli -DGGML_VULKAN=ON -DTRELLIS_WEBP=OFF
fi
if [ "$(cat "$to/bones/.is" 2>/dev/null)" != $skin_is ] || [ ! -e "$to/bones/skintokens-cli" ]; then
    echo "Building the program for bones: a few minutes"
    sources $skin $skin_is "$to/bones/source"
    sources $skin_ggml $skin_ggml_is "$to/bones/source/ggml"
    build bones $skin_is skintokens-cli bin/skintokens-cli -DSKINTOKENS_BUILD_TESTS=OFF
fi
for p in "${rig[@]}"; do IFS=: read -r what name sum <<<"$p"; bring "$what" "$sum" "$bones/$name" "models/bones/$name"; done
for p in "${parts[@]}"; do IFS=: read -r what name sum <<<"$p"; bring "$what" "$sum" "$hub/$part$name" "models/body/$name"; done

echo "Trying it with a drawing of a boy, in little detail: some minutes"
one=$(mktemp -d)
trap 'rm -rf "$one"' EXIT
try() { # what file program...
    local what=$1 file=$2; shift 2
    local begun=$SECONDS
    if ! "$@" >"$to/trial.txt" 2>&1 || [ "$(head -c 4 "$file" 2>/dev/null)" != glTF ]; then
        tail -8 "$to/trial.txt" >&2
        echo "It is there, but can't make $what on this computer: all that was said is in $to/trial.txt" >&2
        exit 1
    fi
    echo "It made $what in $((SECONDS - begun)) s"
}
try "a body" "$one/body.glb" "$to/body/trellis-cli" "$picture" "$one/body.glb" --models "$to/models/body" --res 512 --faces 20000 --atlas 1024 --seed 1 --require-gpu
try "its bones" "$one/bones.glb" "$to/bones/skintokens-cli" rig "$to/models/bones" "$one/body.glb" "$one/bones.glb" --device vulkan
touch "$to/ready"
echo "Characters from drawings are ready, in $to"
echo "In the library press From a drawing…, and choose a picture of somebody; the drawing that comes along is $picture"
