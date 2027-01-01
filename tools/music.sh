#!/usr/bin/env bash
# Brings the program that makes music and songs for BeeModel: GroovaMusic of Ant Group, which works on this computer alone.
# Its licence is for academic research that earns nothing: whoever makes films with it, or anything else, needs the permission of Ant Group. The licence lies beside it, as code/LICENSE.txt.
#   ./run.sh get-music    about 16 GB to fetch, 19 GB on the disk
# It is meant for a graphics card of NVIDIA with 8 GB free. Without one the processor does it, which needs 16 GB of memory and many minutes for a few seconds of music.
# It goes to ~/.local/share/beemodel-blood/music, or where BEE_MUSIC says. To get rid of it delete that folder. What was fetched halfway goes on from there the next time.
set -euo pipefail
cd "$(dirname "$0")/.."
to=${BEE_MUSIC:-${XDG_DATA_HOME:-$HOME/.local/share}/beemodel-blood/music}
# One version of each, so that none can become another program unnoticed.
code=93e17df9332a83ea4ce8ccafe55381a8af42f783
models=https://huggingface.co/inclusionAI/GroovaMusic/resolve/51f5abf61b1aacc19c25e210f2d915931224c577
uv_version=0.11.32 uv_sum=aab924fd522efd06f1c5f3b93a243864fc453132c94b2dc49f1371b528a4b967
[ "$(uname -sm)" = "Linux x86_64" ] || { echo "the program for music needs Linux on an x86-64 processor" >&2; exit 1; }
for p in curl git tar sha256sum; do command -v $p >/dev/null || { echo "this needs $p" >&2; exit 1; }; done
mkdir -p "$to"
to=$(cd "$to" && pwd -P)
if [ ! -e "$to/ready" ] && [ "$(df -Pk "$to" | awk 'NR == 2 { print int($4 / 1048576) }')" -lt 22 ] && [ ! -e "$to/models" ]; then
    echo "there are less than 22 GB free in $to" >&2
    exit 1
fi
rm -f "$to/ready"

echo "1 of 4: GroovaMusic itself"
if [ "$(git -C "$to/code" rev-parse HEAD 2>/dev/null)" != $code ] || [ "$(git -C "$to/code" rev-parse --show-toplevel)" != "$to/code" ]; then
    rm -rf "$to/code"
    git init -q "$to/code"
    git -C "$to/code" fetch -q --depth 1 https://github.com/inclusionAI/GroovaMusic.git $code
    git -C "$to/code" -c advice.detachedHead=false checkout -q $code
fi

echo "2 of 4: Python and what it needs, 4 GB"
# uv brings the right Python and keeps all of it in this folder.
if ! uv=$(command -v uv); then
    uv=$to/uv
    if [ ! -x "$uv" ]; then
        curl -fL --retry 3 --progress-bar -o "$to/uv.part" https://github.com/astral-sh/uv/releases/download/$uv_version/uv-x86_64-unknown-linux-gnu.tar.gz
        echo "$uv_sum  $to/uv.part" | sha256sum -c --quiet || { rm "$to/uv.part"; echo "uv isn't what it should be: it was thrown away" >&2; exit 1; }
        tar -xzf "$to/uv.part" -C "$to" --strip-components=1 --no-same-owner uv-x86_64-unknown-linux-gnu/uv
        rm "$to/uv.part"
    fi
fi
export UV_CACHE_DIR=$to/cache UV_PYTHON_INSTALL_DIR=$to/python UV_NO_CONFIG=1
unset VIRTUAL_ENV PYTHONPATH PYTHONHOME
if [ ! -x "$to/env/bin/python" ] || ! cmp -s tools/music/packages.txt "$to/packages.txt"; then
    rm -rf "$to/env"
    "$uv" venv -q --no-project --managed-python --python 3.12 "$to/env"
    "$uv" pip install --python "$to/env/bin/python" --require-hashes --only-binary :all: -r tools/music/packages.txt
    cp tools/music/packages.txt "$to/packages.txt"
    rm -rf "$to/cache"
fi

echo "3 of 4: what it learned, 12.4 GB"
while read -r sum file; do
    at=$to/models/$file
    # Its sum is kept beside it once it was right: adding up 12 GB takes long.
    [ "$(cat "$at.is" 2>/dev/null)" = "$sum" ] && [ -s "$at" ] && continue
    mkdir -p "$(dirname "$at")"
    bar=-sS
    case $file in *.safetensors) bar=--progress-bar; echo "$file" ;; esac
    curl -fL --retry 5 -C - $bar -o "$at.part" "$models/$file"
    echo "$sum  $at.part" | sha256sum -c --quiet || { rm "$at.part"; echo "$file isn't what it should be: it was thrown away, try again" >&2; exit 1; }
    mv "$at.part" "$at"
    echo "$sum" >"$at.is"
done <<'FILES'
b7ad28654492d00ef0ff4f64dd94c62ae0c94fa7f76d4d5bb7cec1f75b162a2c  groova/config.json
c324494bf8e9df856544b7a02f56df593c6d57677fc422bd0db09bacfb38acd6  groova/model.safetensors
f74c773082ca10b1a3de414f50491886b7f380f4b9557c84ef6d777e09a252fe  groova/tokenizer.json
49009cb154499ecd9921e01b2fb85862ce8d1993c5ecb457a9b4170e5f34d34c  groova/tokenizer_config.json
85b340016efa20c8af11d87d758e821dc7bbb54026a2dfd84666203c0ba18cc7  msvae/bigvgan_v2_48khz_25hz_base_vae64.json
4bed0c26ff52d8c0262a8988946e2b2bcb0fc574ad5464a3c329be9f694cc9de  msvae/model.safetensors
FILES

echo "4 of 4: trying it with a short piece"
cp tools/music/music.py "$to/music.py"
if "$to/env/bin/python" -c 'import sys, torch; sys.exit(not (torch.cuda.is_available() and torch.cuda.mem_get_info()[0] >= 8 * 2**30))'; then
    one=$to/.first.wav
    trap 'rm -f "$one"' EXIT
    if ! said=$("$to/env/bin/python" -I "$to/music.py" "$to" "$one" 10 1 "calm piano" "" 2>&1) || [ ! -s "$one" ]; then
        tail -5 <<<"$said" >&2
        echo "GroovaMusic is there, but can't make music on this computer" >&2
        exit 1
    fi
else
    "$to/env/bin/python" -I -c "import sys; sys.path.insert(0, sys.argv[1]); import groova" "$to/code"
    echo "There is no graphics card of NVIDIA with 8 GB free: it wasn't tried, and a piece takes very long" >&2
fi
touch "$to/ready"
echo "The music is ready, in $to: in BeeModel choose + at Music in the Film, and Make music…"
