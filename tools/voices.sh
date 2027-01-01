#!/usr/bin/env bash
# Brings the voices for BeeModel: Sherpa-ONNX, the program that speaks, and Kokoro, the voices. Both are free (Apache 2.0), also for films that
# earn money, and work on this computer alone.
#   ./run.sh get-voices          the full ones: 380 MB to fetch, 460 MB on the disk
#   ./run.sh get-voices small    smaller ones, that sound almost the same: 160 MB to fetch
#   ./run.sh get-voices languages    those for other languages, as Dutch, French and German: Supertonic 3, 130 MB to fetch
# The last ones are free too, under the OpenRAIL-M licence: also for films that earn money, as long as one says that a computer speaks, which the film's credits do.
# They go to ~/.local/share/beemodel-blood/voices, or where BEE_VOICES says. To get rid of them delete that folder.
set -euo pipefail
from=https://github.com/k2-fsa/sherpa-onnx/releases/download
to=${BEE_VOICES:-${XDG_DATA_HOME:-$HOME/.local/share}/beemodel-blood/voices}
case ${1:-} in
"") voices=kokoro-multi-lang-v1_0 voices_sum=554078e536e7f426be00f3bda601307dbc26b3baa3607af962abe61fe167c25c ;;
small) voices=kokoro-int8-multi-lang-v1_0 voices_sum=986f8279096a8feeba7debbb229c9d878cb52caed46ad53279b2a0557bf121d7 ;;
languages) voices=sherpa-onnx-supertonic-3-tts-int8-2026-05-11 voices_sum=82fa96f91c4ef8abaae3a14a3f4153facf88bed821d1f7331cec2700f432c427 ;;
*) echo "either nothing, small or languages" >&2; exit 2 ;;
esac
case $(uname -m) in
x86_64) engine=sherpa-onnx-v1.13.8-linux-x64-shared engine_sum=c0bdb7907d3a74bba1d55d22bf4d9fa75586cf1530614ebe88a27b9118e015c4 ;;
aarch64) engine=sherpa-onnx-v1.13.8-linux-aarch64-shared-cpu engine_sum=4e3734f82bc1379fd91f219f5869c7e9d03b7a4f7561907d8abca4849c51a789 ;;
*) echo "there are no voices for a $(uname -m)" >&2; exit 1 ;;
esac
for p in curl tar bzip2 sha256sum; do command -v $p >/dev/null || { echo "this needs $p" >&2; exit 1; }; done
mkdir -p "$to"
# What was fetched halfway goes on from there the next time.
bring() { # name sum url into
    [ "$(cat "$to/$4/.is" 2>/dev/null)" = "$2" ] && { echo "$1 is there already"; return; }
    echo "Fetching $1"
    curl -fL --retry 3 -C - --progress-bar -o "$to/$1.part" "$3/$1.tar.bz2"
    echo "$2  $to/$1.part" | sha256sum -c --quiet || { rm "$to/$1.part"; echo "$1 isn't what it should be: it was thrown away, try again" >&2; exit 1; }
    rm -rf "$to/$4.new"
    mkdir "$to/$4.new"
    tar -xjf "$to/$1.part" -C "$to/$4.new" --strip-components=1 --no-same-owner
    echo "$2" >"$to/$4.new/.is"
    rm -rf "$to/$4"
    mv "$to/$4.new" "$to/$4"
    rm "$to/$1.part"
}
bring $engine $engine_sum $from/v1.13.8 engine
one=$(mktemp --suffix=.wav)
trap 'rm -f "$one"' EXIT
if [ "${1:-}" = languages ]; then
    bring $voices $voices_sum $from/tts-models supertonic
    d=$to/supertonic
    if ! said=$("$to/engine/bin/sherpa-onnx-offline-tts" --supertonic-duration-predictor="$d/duration_predictor.int8.onnx" --supertonic-text-encoder="$d/text_encoder.int8.onnx" \
        --supertonic-vector-estimator="$d/vector_estimator.int8.onnx" --supertonic-vocoder="$d/vocoder.int8.onnx" --supertonic-tts-json="$d/tts.json" --supertonic-unicode-indexer="$d/unicode_indexer.bin" \
        --supertonic-voice-style="$d/voice.bin" --sid=0 --lang=nl --num-steps=8 --num-threads=4 --output-filename="$one" "Hallo!" 2>&1) || [ ! -s "$one" ]; then
        echo "$said" | tail -5 >&2
        echo "The voices are there, but can't speak on this computer" >&2
        exit 1
    fi
    echo "The voices for other languages are ready, in $to: ./run.sh languages opens a small film in four languages"
    exit
fi
bring $voices $voices_sum $from/tts-models kokoro
model=$to/kokoro/model.onnx
[ -f "$model" ] || model=$to/kokoro/model.int8.onnx
if ! said=$("$to/engine/bin/sherpa-onnx-offline-tts" --kokoro-model="$model" --kokoro-voices="$to/kokoro/voices.bin" --kokoro-tokens="$to/kokoro/tokens.txt" \
    --kokoro-data-dir="$to/kokoro/espeak-ng-data" --kokoro-lexicon="$to/kokoro/lexicon-us-en.txt" --num-threads=4 --sid=3 --output-filename="$one" "Hello!" 2>&1) || [ ! -s "$one" ]; then
    echo "$said" | tail -5 >&2
    echo "The voices are there, but can't speak on this computer" >&2
    exit 1
fi
echo "The voices are ready, in $to: ./run.sh voices has them speak in a small film"
