#!/usr/bin/env bash
# Brings what makes movements from words for BeeModel: NVIDIA's Kimodo, and kimodo.cpp, the program for it. All of it works on this computer alone, on its graphics card.
#   ./run.sh get-motion          the full one: 9.3 GB to fetch and on the disk
#   ./run.sh get-motion small    with a smaller reader of the words: 6.2 GB to fetch
# The program is free (Apache 2.0) and is built here, from the very sources that were looked at for this. Kimodo's own model is under the NVIDIA Open Model License: also for films that
# earn money, and NVIDIA claims nothing of what it makes. What reads the words is Llama 3: Built with Meta Llama 3, under the Meta Llama 3 Community License, with its rules of use.
# They go to ~/.local/share/beemodel-blood/motion, or where BEE_MOTION says. To get rid of them delete that folder.
set -euo pipefail
to=${BEE_MOTION:-${XDG_DATA_HOME:-$HOME/.local/share}/beemodel-blood/motion}
[[ "$to" == /* ]] || { echo "BEE_MOTION has to begin with /" >&2; exit 2; }
hub=https://huggingface.co/LocalAI-io
reads=$hub/Llama-3-Kimodo-GGML/resolve/f583f3ee2b093f6d9ec524463b4152622abf11a6
moves=$hub/Kimodo-SOMA-RP-v1.1-GGML/resolve/65f8b8ab34ee7524161cc87b20ae4cb4f5d3a12d/models/kimodo-soma-rp-v1.1-f32.gguf
case ${1:-} in
"") reader=Llama-3-Kimodo-Q8_0.gguf reader_sum=b26d0e74b115b33a7f2df5aca04426548365e99217cd590986f8abc4172e4c5c needs=11 ;;
small) reader=Llama-3-Kimodo-Q4_K_M.gguf reader_sum=c06f2cb6a7615e949bcbb5b582ad35a191338b68b5a51abe17d259ebe574c005 needs=8 ;;
*) echo "either nothing or small" >&2; exit 2 ;;
esac
program=https://github.com/localai-org/kimodo.cpp program_is=75ed52d2d3ec767a9bac79d11060b65d99f61a89
ggml=https://github.com/ggml-org/ggml ggml_is=8c63e70982c95ceb862e3a1073a2c1beef75d60a

missing=()
for p in curl sha256sum git cmake ninja glslc c++; do command -v $p >/dev/null || missing+=("$p"); done
for h in vulkan/vulkan.h spirv/unified1/spirv.hpp; do [ -e "/usr/include/$h" ] || [ -e "/usr/local/include/$h" ] || missing+=("$h"); done
if ((${#missing[@]})); then
    echo "Not found: ${missing[*]}. To install what this needs:" >&2
    echo "  Arch, Omarchy:  sudo pacman -S --needed git cmake ninja gcc shaderc vulkan-headers vulkan-icd-loader spirv-headers" >&2
    echo "  Ubuntu 24.04:   sudo apt install git cmake ninja-build g++ glslc libvulkan-dev spirv-headers" >&2
    exit 1
fi
mkdir -p "$to/text"
free=$(($(df -Pk "$to" | awk 'NR == 2 { print $4 }') / 1048576))
[ -e "$to/text/text.gguf" ] || ((free >= needs)) || { echo "This needs $needs GB on the disk of $to, and $free GB are free" >&2; exit 1; }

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
engine=$to/engine
if [ "$(cat "$engine/.is" 2>/dev/null)" != $program_is ] || [ ! -e "$engine/bin/kmd-generate" ]; then
    echo "Building the program: a few minutes"
    sources $program $program_is "$engine/source"
    sources $ggml $ggml_is "$engine/source/ggml"
    log=$engine/build.txt
    if ! { cmake -S "$engine/source" -B "$engine/build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DKIMODO_BUILD_TESTS=OFF && cmake --build "$engine/build" --target kmd-generate; } >"$log" 2>&1; then
        tail -15 "$log" >&2
        echo "The program can't be built: all that was said is in $log" >&2
        exit 1
    fi
    mkdir -p "$engine/bin"
    ln -sf ../build/kmd-generate "$engine/bin/kmd-generate"
    echo $program_is >"$engine/.is"
fi
bring "what knows how people move, 1.1 GB" 3bf1229f4c1eff1d28f5196a854113da2df9a11a5e21c60694630903bf948ee4 $moves soma.gguf
bring "what splits words, 7 MB" 81614aca62a98846c02b72cc2e5378e5bdce8b4d507b88f96eb1faa90dae607e $reads/tokenizer.gguf text/tokenizer.gguf
bring "what reads the words, $([ -z "${1:-}" ] && echo 8.1 || echo 5.1) GB" $reader_sum $reads/$reader text/text.gguf

echo "Trying it: two seconds of somebody who waves"
one=$(mktemp -d)
trap 'rm -rf "$one"' EXIT
echo "A person waves with the right hand." >"$one/words.txt"
begun=$SECONDS
if ! said=$("$engine/bin/kmd-generate" "$to/soma.gguf" "$to/text/text.gguf" "$one/words.txt" 60 100 1 "$one/out" 2>&1) || [ "$(stat -c %s "$one/out/local_rotations_xyzw.f32" 2>/dev/null)" != 28800 ]; then
    echo "$said" | tail -5 >&2
    echo "It is there, but can't make a movement on this computer" >&2
    exit 1
fi
echo "Movements from words are ready, in $to. That one took $((SECONDS - begun)) s, most of it to begin: the next ones come sooner"
echo "./run.sh words opens a sample: in the Actions type what somebody does"
