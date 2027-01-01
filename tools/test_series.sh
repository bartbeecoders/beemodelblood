#!/usr/bin/env bash
# Tries the episodes of a series, by scripts and without a window: the section Series in Properties, files and what isn't saved, a film of the second episode and what YouTube gets, and the
# assistant (a stand-in for it, tools/fake_claude.py). The parts work at the same time, each in a folder of its own. Needs ffmpeg.
#
#   tools/test_series.sh [PART...]    page, saving, films, assistant
set -euo pipefail
cd "$(dirname "$0")/.."
top="$PWD"; model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: ${part:-}: $*" >&2; exit 1; }
if (($# != 1)); then
    here="$(mktemp -d)"; trap 'rm -rf "$here"' EXIT
    (($#)) && parts=("$@") || parts=(page saving films assistant)
    pids=()
    for p in "${parts[@]}"; do "$0" "$p" >"$here/$p" 2>&1 & pids+=($!); done
    bad=0
    for k in "${!parts[@]}"; do wait "${pids[k]}" || bad=1; cat "$here/${parts[k]}"; done
    exit $bad
fi
part="$1"
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME
trap 'rm -rf "$HOME"' EXIT
export XDG_RUNTIME_DIR="$HOME/run" BEE_CHARACTERS="$HOME/lib" BEEMODEL_CLAUDE="$top/tools/fake_claude.py" FAKE_LOG="$HOME/log" BEE_VOICES="$HOME/none"
mkdir -m 700 "$XDG_RUNTIME_DIR"; touch "$FAKE_LOG"
cd "$HOME"
do_it() { timeout 150 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
is() { [[ "$(grep -cF -- "$2" <<<"$said")" == "$1" ]] || fail "not $1 times '$2' in: $said"; }
probe() { ffprobe -v error -show_entries "$1" -of csv=p=0 "$2" | tr '\n' ' '; }

case "$part" in
page)
    said="$(do_it series --size 1420x900 --do 'bench 2; click Title of the next; type The red shoe; click Its idea; type Who took it?; click Miso; click Music; click Begin episode 2; bench 2; dump; run shot.list; run sound.list; run action.list; run film.script; try film.next without=Miso')"
    has 'number "Episode" 2'; has "1. The last cookie: Somebody ate"; has 'button "Write its script"'; has 'button "Begin episode 3"'; has 'written="Title, Text"'; has "nobody does anything yet"; has "The red shoe"
    hasnt 'checkbox "Miso"'; hasnt "track=Film"; has "there is no Miso in the film"; has 'checkbox "Otto" true'
    echo "ok: the second episode begins from the panel, without who stays away"
    said="$(do_it languages --size 1420x900 --do "bench 2; run language.show name=nl; run film.next title=Shoe series=Crumbs cards=false; bench 2; click Don't save; bench 2; run language.list; run film.script; try film.next without=Nobody")"
    has "Dutch (nl)"; has "English (en), made in it, shown now"; has "there is no Nobody in the film"
    echo "ok: the languages come along, and the film is in its own"
    # From the menu, for a film that has nothing of a series yet.
    said="$(do_it film --size 1420x900 --do 'bench 2; click File; click Next episode…; bench 1; dump')"
    has 'button "Begin episode 2"'; hasnt '(out of view) button "Begin episode 2"'
    echo "ok: the menu File leads to it"
    ;;
saving)
    do_it series --do "key ctrl+s; wait 1; type ~/s01e01; key Enter; wait 1" >/dev/null
    [[ -s s01e01.bee ]] || fail "nothing was saved: $(ls)"
    was="$(md5sum <s01e01.bee)"
    # Nothing is lost without a question: what was changed is saved first, or not, or all stays.
    said="$(do_it s01e01.bee --size 1420x900 --do 'bench 2; run film.set story="Otto did it."; run film.next title=Two; bench 2; dump; key Escape; bench 1; run film.script; dump')"
    has 'item "Save them"'; has "Otto did it."; hasnt "Before this one"; [[ "$(md5sum <s01e01.bee)" == "$was" ]] || fail "the file was changed"
    said="$(do_it s01e01.bee --size 1420x900 --do "bench 2; run film.set story=\"Otto did it.\"; run film.next title=Two; bench 2; click Don't save; bench 2; run film.script; key ctrl+s; bench 1; dump; key Enter; bench 2")"
    has 'field "File name" s01e02.bee'; [[ "$(md5sum <s01e01.bee)" == "$was" && -s s01e02.bee ]] || fail "the files aren't right: $(ls)"
    rm s01e02.bee
    said="$(do_it s01e01.bee --size 1420x900 --do "bench 2; run film.set story=\"Otto did it.\"; run film.next title=Two; bench 2; click Save them; bench 3; key ctrl+s; bench 1; key Enter; bench 2")"
    [[ "$(md5sum <s01e01.bee)" != "$was" && -s s01e02.bee ]] || fail "the files aren't right: $(ls) $said"
    said="$(do_it s01e02.bee --size 1420x900 --do 'bench 2; run film.script; run film.set series="Kitchen nights"; run film.next title=Three; bench 1; click Save them; bench 3; click File; click Next episode…; bench 1; dump')"
    has "1. The last cookie: Otto did it."; has "2. Two"; has 'number "Episode" 3'; has "Kitchen nights"
    (($(stat -c %s s01e02.bee) < $(stat -c %s s01e01.bee))) || fail "what was said is still in the second one"
    echo "ok: episode after episode is saved beside the one before, which stays as it was"
    ;;
films)
    next='run film.next title="The red shoe"; bench 2; run render.set width=128 height=72 samples=1'
    shots='run shot.add name=Where before=Credits seconds=2; run shot.camera who="Mika, Otto"; run action.add who=Mika act=Wave; run action.list'
    do_it series --do "$next; $shots; run shot.list; run render.package path=$HOME/tube quality=Draft" >a &
    do_it series --do "$next; $shots; run render.film path=$HOME/two.wav; run shot.check" >b &
    wait
    said="$(cat a b)"
    has '"Where"'; [[ -s two.wav ]] || fail "nothing is heard: $said"
    [[ "$(cat tube/title.txt)" == "The red shoe | Kitchen mysteries 2" ]] || fail "the title isn't right: $(cat tube/title.txt) $said"
    grep -q "playlist Kitchen mysteries" tube/checklist.txt || fail "the list lacks something: $(cat tube/checklist.txt)"
    [[ "$(probe stream=width,height tube/*.mp4)" == "128,72"* ]] || fail "there is no film: $(ls tube)"
    echo "ok: a second episode is filmed, and YouTube gets its number"
    ;;
assistant)
    echo 'change {"step":"Script","commands":[{"do":"film.set","story":"Otto looks for his shoe."},{"do":"shot.add","name":"Shoe","before":"Credits","lines":"Otto: Where is my shoe?"}]}' >script
    export FAKE_SCRIPT="$HOME/script"
    said="$(do_it series --size 1420x900 --do 'bench 2; run film.next title="The red shoe" idea="Otto lost a shoe."; bench 2; run script.write background=true; wait 1; run app.ai_wait seconds=3; wait 1; run shot.list; run film.script; dump')"
    has "Where is my shoe?"; grep -qF "episode 2 of the series" "$FAKE_LOG" && grep -qF "Otto lost a shoe" "$FAKE_LOG" || fail "the assistant wasn't told what there is: $(cat "$FAKE_LOG")"
    echo "ok: the assistant writes the second episode, and knows that it is one"
    # By itself, in files: not before the first one is saved.
    begin='run assistant.say text="file {\"do\":\"episode\",\"title\":\"Two\"}"; run assistant.wait; bench 2'
    said="$(do_it series --size 1420x900 --do "bench 2; run assistant.set may=Files; run film.set story=Changed; $begin; run film.script; run edit.undo; $begin; run film.script; dump")"
    grep -q "has changes that aren't saved" "$FAKE_LOG" && grep -q "The next episode is open" "$FAKE_LOG" || fail "the assistant didn't get there: $(grep got "$FAKE_LOG") $said"
    has "Two"; has "1. Title, 3 s"
    echo "ok: the assistant begins an episode too, once nothing is lost by it"
    ;;
*) fail "no such part" ;;
esac
