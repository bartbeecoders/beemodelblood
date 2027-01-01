#!/usr/bin/env bash
# Tries titles, texts, credits, balloons and subtitles, by scripts and without a window: by the menu Text and the values of the Film, by commands and in files,
# in films that are made, and by an AI from outside. The parts work at the same time, each in a folder of its own.
#
#   tools/test_titles.sh [PART...]    film, commands, made, ai
set -euo pipefail
cd "$(dirname "$0")/.."
top="$PWD"; model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: ${part:-}: $*" >&2; exit 1; }
if (($# != 1)); then
    here="$(mktemp -d)"; trap 'rm -rf "$here"' EXIT
    (($#)) && parts=("$@") || parts=(film commands made ai)
    pids=()
    for p in "${parts[@]}"; do "$0" "$p" >"$here/$p" 2>&1 & pids+=($!); done
    bad=0
    for k in "${!parts[@]}"; do wait "${pids[k]}" || bad=1; cat "$here/${parts[k]}"; done
    exit $bad
fi
part="$1"
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME
trap 'rm -rf "$HOME"' EXIT
export XDG_RUNTIME_DIR="$HOME/run" BEE_CHARACTERS="$HOME/lib"
mkdir -m 700 "$XDG_RUNTIME_DIR"
cd "$HOME"
do_it() { timeout 170 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }

case "$part" in
film)
    said="$(do_it cartoon --size 1500x1000 --do 'wait 1; run app.tab name=Film; wait 1; click Text; wait 1; click Title before the film; bench 2; dump; click Text; wait 1; click In balloons; wait 1; click Text; wait 1; click Credits after the film; wait 1; run text.list')"
    has 'color "Ground" #242150'; has 'menu "With" Rays'; has 'menu "Comes" Pops up, letter by letter'
    hasnt 'menu "Shows" '
    has 'said=Balloons'; has 'name="Title" id=1 kind=Title'; has 'name="Credits" id=1 kind=Credits'
    echo "ok: the menu Text makes a title and credits on cards, and writes what is said"
    said="$(do_it titles --size 1500x1000 --do 'wait 1; click Shot All of them; run app.tab name=Film; bench 2; reveal Remove the text; bench 1; click Words; wait 1; key ctrl+a; type Fin; key ctrl+Enter; wait 1; reveal Place; click Place; wait 1; click Above; wait 1; run text.list; reveal Remove the text; click Remove the text; wait 1; run text.list; key ctrl+z; wait 1; run text.list; reveal Show the script; bench 1; click Spoken; wait 1; click As subtitles; wait 1; run text.list')"
    has 'words="Fin" from=0.8 place=Top'; has 'said=Subtitles'
    [[ "$(grep -cF 'words="Fin"' <<<"$said")" == 3 ]] || fail "removing or undo: $said"
    echo "ok: the values in Properties change what is written, and undo takes that back"
    ;;
commands)
    said="$(do_it cartoon --do 'run text.add kind=Title card=Night words="Nine lives"; run text.add kind=Text name=Title words="First\nsecond" place=Bottom; try text.add kind=Text; try text.add kind=Text words=x card=blurple; try shot.cut name=Title; run film.text said=Both size=1.2; run text.list; run film.script; key ctrl+s; wait 1; type ~/film; key Enter; wait 1')"
    has "on a card of its own"; has "what does it say"; has "is no colour here"; has "(Written: Nine lives)"; has "(Written: First / second)"
    [[ -s film.bee ]] || fail "nothing was saved: $(ls)"
    said="$(do_it film.bee --do 'run text.list; run shot.list')"
    has 'said=Both size=1.2'; has 'words="Nine lives"'; has 'card=Night'
    echo "ok: commands write the same, and a saved film keeps it"
    ;;
made)
    command -v ffmpeg >/dev/null || { echo "ok: left out, as there is no ffmpeg"; exit 0; }
    few='run render.set width=160 height=90 samples=1 denoise=false; run shot.remove name="An empty plate"; run shot.remove name=Miso; run shot.remove name="All of them"; run shot.remove name=Crumbs; run shot.set name=Title seconds=1.5; run shot.set name=Credits seconds=1'
    color() { ffmpeg -v error -ss "$2" -i "$1" -frames:v 1 -vf "crop=$3,scale=1:1:flags=area,format=rgb24" -f rawvideo - | od -An -tu1 | xargs; }
    frames() { ffprobe -v error -count_frames -select_streams v:0 -show_entries stream=nb_read_frames -of csv=p=0 "$1"; }
    do_it titles --do "$few; run render.film path=$HOME/a.mp4 of=Shots" >first
    [[ -s a.mp4 ]] || fail "no film: $(cat first)"
    n="$(frames a.mp4)"; ((n > 120)) || fail "$n frames"
    # Credits stand on a card that is dark blue, and the title is yellow.
    read -r r g b <<<"$(color a.mp4 1.2 90:12:35:39)"; ((r > b + 20 && r > 90)) || fail "the title is $r $g $b"
    before="$(color a.mp4 3.5 150:14:5:74)"
    kept="$(ls -l --time-style=full-iso a.parts | awk '{print $7, $9}')"
    do_it titles --do "$few; run film.text said=Subtitles size=2; run shot.set name=\"Old crumbs\" said=Film; run render.film path=$HOME/a.mp4 of=Shots replace=true" >second
    [[ "$(frames a.mp4)" == "$n" ]] || fail "the second film has $(frames a.mp4) frames, not $n: $(cat second)"
    after="$(color a.mp4 3.5 150:14:5:74)"; [[ "$before" != "$after" ]] || fail "larger subtitles look the same: $after"
    [[ "$(comm -12 <(sort <<<"$kept") <(ls -l --time-style=full-iso a.parts | awk '{print $7, $9}' | sort) | wc -l)" -ge 3 ]] || fail "the shots were made again: $kept / $(ls -l a.parts)"
    echo "ok: a film has its titles and what is said, and other words don't draw the shots again"
    do_it titles --do "$few; run render.package path=$HOME/yt" >third
    [[ -s yt/subtitles.srt && -s yt/thumbnail.jpg ]] || fail "$(ls yt; cat third)"
    grep -q "subtitles in the picture as well" yt/*.txt || fail "the list doesn't tell of subtitles in the picture: $(cat yt/*.txt)"
    grep -q -- "00:00:01," yt/subtitles.srt || fail "the subtitles don't wait for the title: $(cat yt/subtitles.srt)"
    echo "ok: in the folder for YouTube the subtitles wait for the title"
    ;;
ai)
    timeout 90 "$model" titles --size 1200x800 --do 'run app.ai may=Edit; run app.ai_wait count=4; wait 1; run app.ai_wait seconds=1; click Accept; wait 1; run app.ai_wait count=5' >window 2>&1 & w=$!
    got="$(timeout 80 python3 -I "$top/tools/ai_client.py" "$model" <<<'commands {"names":["text.add","film.text"]}
change {"step":"Titles","commands":[{"do":"text.add","kind":"Poem"}]}
change {"step":"Titles","commands":[{"do":"text.add","kind":"Text","card":"Night","words":"Meanwhile","before":"Miso"},{"do":"text.set","name":"All of them","words":"Nine lives"},{"do":"film.text","said":"Subtitles"}]}
proposal
look {"film":true}' 2>&1)" || fail "the AI stopped: $got"
    wait $w || fail "the window: $(cat window) $got"
    answer() { said="$(sed -n "${1}p" <<<"$got")"; }
    answer 1; has "Credits"; has "Balloons"
    answer 2; has '"wrong": true'
    answer 3; has "on a card of its own"; has "proposed"; has "writes what is said below the picture"
    answer 4; has "accepted"
    answer 5; has "Nine lives"
    echo "ok: an AI writes titles, and they are there once the user accepts"
    ;;
*) fail "what is $part?" ;;
esac
