#!/usr/bin/env bash
# Films by the graphics card, which begins a frame before the last one is developed: each picture has to be the one that it is by itself, also over a cut,
# with a title card, a drawing that stays for two frames and motion blur; and a film that is stopped leaves nothing that the next one trips over.
set -euo pipefail
self="$(realpath "$0")"; cd "$(dirname "$0")/.."
model="$(realpath build/beemodel)"
export HOME; HOME="$(mktemp -d)"; trap 'rm -rf "$HOME"' EXIT; unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME
fail() { echo "test_film_card: $*" >&2; exit 1; }
do_it() { timeout 280 "$model" "$@" 2>&1 || true; }
small="run render.set width=64 height=36 samples=2 noise=0"
# What it is called, the sample, its first and last frame, and what is done before.
alike() {
    local name="$1" sample="$2" a="$3" z="$4" first="$5" each="" said f n
    for f in $(seq "$a" "$z"); do each="$each; run render.film path=~/$name-one.png start=$f end=$f quality=Final device=GPU; run render.told"; done
    said="$(do_it "$sample" --do "$small; $first run render.film path=~/$name.png start=$a end=$z quality=Final device=GPU; run render.told$each")"
    grep -q "The film is ready: $((z - a + 1)) pictures" <<<"$said" || fail "$name: $said"
    grep -q "graphics card" <<<"$said" || { echo "skipped: no graphics card here that can follow rays"; exit 0; }
    for f in $(seq "$a" "$z"); do n="$(printf %04d "$f")"; cmp "$HOME/$name/${name}_$n.png" "$HOME/$name-one/$name-one_$n.png" || fail "$name: frame $f is another picture in the film"; done
    n="$(md5sum "$HOME/$name"/*.png | cut -d' ' -f1 | sort -u | wc -l)"; ((n >= $6)) || fail "$name: only $n of them differ"
    echo "ok: $name"
}
parts() {
    case $1 in
        cut) alike cut film 82 87 "" 4 ;;
        twos) alike twos cartoon 1 6 "run film.motion every=2;" 3 ;;
        blur) alike blur cartoon 2 5 "run film.motion blur=1;" 4 ;;
        title) alike title film 82 87 "run text.add kind=Title words=Hello before=\"The flower\" seconds=0.1;" 3 ;;
        room)
            # No room on the card for every third one: the processor makes those, and nothing waits for what doesn't come.
            said="$(BEE_NO_ROOM=3 do_it cartoon --do "$small; run render.film path=~/r.png start=1 end=7 quality=Final device=GPU; run render.told")"
            grep -q "The film is ready: 7 pictures in" <<<"$said" || fail "without room: $said"
            echo "ok: room" ;;
        none)
            # Where the card doesn't take it, as a slow one or one without room, the processor makes all of them.
            said="$(do_it cartoon --do "$small; run render.film path=~/u.png start=1 end=5 quality=Final; run render.told")"
            grep -q "The film is ready: 5 pictures in" <<<"$said" || fail "without saying who: $said"
            echo "ok: none" ;;
        stop)
            said="$(do_it cartoon --do "$small; run render.set samples=64; run render.film path=~/s.png start=1 end=40 quality=Final device=GPU background=true; run app.ai_wait seconds=4; run render.stop; run app.ai_wait seconds=1; run render.told; run render.set samples=2; run render.film path=~/t.png start=1 end=3 quality=Final device=GPU; run render.told")"
            grep -q "The film is ready: 3 pictures in" <<<"$said" || fail "after a stop: $said"
            echo "ok: stop" ;;
    esac
}
if [ $# -gt 0 ]; then parts "$1"; exit; fi
all=(); for p in cut twos blur title none room stop; do "$self" "$p" & all+=($!); done
for p in "${all[@]}"; do wait "$p" || bad=1; done
[ -z "${bad:-}" ] || exit 1
echo "ok: test_film_card"
