#!/usr/bin/env bash
# Tries cameras by what they show, by scripts and without a window: by the menu and the values of the Film, by commands, by an AI from outside, and by the
# assistant (a stand-in for it, tools/fake_claude.py). The parts work at the same time, each in a folder of its own.
#
#   tools/test_camera.sh [PART...]    film, commands, ai, assistant
set -euo pipefail
cd "$(dirname "$0")/.."
top="$PWD"; model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: ${part:-}: $*" >&2; exit 1; }
if (($# != 1)); then
    here="$(mktemp -d)"; trap 'rm -rf "$here"' EXIT
    (($#)) && parts=("$@") || parts=(film commands ai assistant)
    pids=()
    for p in "${parts[@]}"; do "$0" "$p" >"$here/$p" 2>&1 & pids+=($!); done
    bad=0
    for k in "${!parts[@]}"; do wait "${pids[k]}" || bad=1; cat "$here/${parts[k]}"; done
    exit $bad
fi
part="$1"
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME
trap 'rm -rf "$HOME"' EXIT
export XDG_RUNTIME_DIR="$HOME/run" BEE_CHARACTERS="$HOME/lib" BEEMODEL_CLAUDE="$top/tools/fake_claude.py" FAKE_LOG="$HOME/log"
mkdir -m 700 "$XDG_RUNTIME_DIR"; touch "$FAKE_LOG"
cd "$HOME"
do_it() { timeout 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }

case "$part" in
film)
    said="$(do_it mistakes --size 1500x1000 --do 'wait 1; click Shot Crumbs; run app.tab name=Film; wait 1; click Camera; wait 1; dump; click Over the shoulder; wait 1; run shot.list; click Camera; wait 1; click Moves in; wait 1; run shot.list; dump')"
    has "Close-up"; has "Through the eyes"
    has "shows=\"Over Otto's shoulder at Mika\""; has "shows=\"Over Otto's shoulder at Mika, moves in\""
    has 'menu "Shows" Over the shoulder'; has 'menu "Of" Mika'; has 'menu "Past" Otto'; has 'menu "Movement" Moves in'
    echo "ok: the menu Camera gives a shot a view and a movement, and Properties has them"
    said="$(do_it camera --size 1500x1000 --do 'wait 1; click Shot Miso; run app.tab name=Film; wait 1; click Shows; wait 1; click Close-up; wait 1; run shot.list; reveal Turns to; click Turns to; wait 1; click Mika; wait 1; run shot.list; key ctrl+z; key ctrl+z; wait 1; run shot.list')"
    has 'shows="Close-up of Otto, pans to Miso"'; has 'shows="Close-up of Otto, pans to Mika"'
    [[ "$(grep -cF 'shows="Medium shot of Otto, pans to Miso"' <<<"$said")" == 1 ]] || fail "undo: $said"
    echo "ok: the values in Properties change it, and undo takes that back"
    ;;
commands)
    said="$(do_it camera --do 'run shot.check all=true; run shot.camera name=Crumbs view=Extreme who=Mika; run action.add who=Mika act=Walk at=-1.5,-1,0 start=121 seconds=2; run shot.camera name=Crumbs free=true; run shot.list; try shot.camera name=Crumbs who=Nope; try shot.camera name=Crumbs view=Shoulder move=Pan')"
    has "Nothing wrong was found in 8 shots"; has "Crumbs: Extreme close-up of Mika, from"; has "stays as it is now"; has 'called "Nope"'; has "not over a shoulder"
    hasnt 'shows="Extreme close-up of Mika'
    echo "ok: shot.camera does the same in scripts, and the sample film is right"
    do_it camera --do 'key ctrl+s; wait 1; type ~/film; key Enter; wait 1' >/dev/null
    [[ -s film.bee ]] || fail "nothing was saved: $(ls)"
    said="$(do_it film.bee --do 'run shot.list')"
    has 'shows="Full shot of Miso, follows"'; has "shows=\"Miso through Mika's eyes\""; has 'shows="Medium shot of Otto, pans to Miso"'
    echo "ok: a saved film keeps what its cameras show"
    ;;
ai)
    timeout 90 "$model" faces --size 1200x800 --do 'run app.ai may=Edit; run app.ai_wait count=4; wait 1; run app.ai_wait seconds=1; click Accept; wait 1; run app.ai_wait count=6' >window 2>&1 & w=$!
    got="$(timeout 80 python3 -I "$top/tools/ai_client.py" "$model" <<<'commands {"names":["shot.camera"]}
change {"step":"Cameras","commands":[{"do":"shot.camera","name":"Crumbs","view":"Nose"}]}
change {"step":"Cameras","commands":[{"do":"shot.camera","name":"Crumbs","view":"Shoulder","who":"Mika","over":"Otto"},{"do":"shot.camera","name":"Miso","view":"Close-up","move":"Push-in"}]}
proposal
look {"film":true}
check {"shots":["Crumbs","Miso"],"picture":false}' 2>&1)" || fail "the AI stopped: $got"
    wait $w || fail "the window: $(cat window)"
    answer() { said="$(sed -n "${1}p" <<<"$got")"; }
    answer 1; has "Shoulder"; has "Push-in"; has "nothing has to be measured"
    answer 2; has '"wrong": true'
    answer 3; has "Over Otto's shoulder at Mika"; has "Close-up of Miso, moves in"; has "proposed"
    answer 4; has "accepted"
    answer 5; has "Over Otto's shoulder at Mika"
    answer 6; has '\"wrong\":[]'
    echo "ok: an AI asks for cameras by what they show, and they are there once the user accepts"
    ;;
assistant)
    export FAKE_SCRIPT="$HOME/orders"
    printf '%s\n' 'check' 'change {"step":"Repair the shots","commands":[{"do":"shot.camera","name":"Crumbs","view":"Close-up","who":"Mika"}]}' 'proposal' 'check {"shots":["Crumbs"],"picture":false}' 'Crumbs has a close-up now.' >orders
    said="$(do_it mistakes --size 1500x900 --do 'wait 1; click Check; wait 1; click Ask the assistant; run app.ai_wait seconds=6; wait 1; click Accept; run assistant.wait; wait 1; run shot.list; dump')"
    has "I heard: Crumbs has a close-up now."; has 'shows="Close-up of Mika"'
    grep -qF 'shot.camera' "$FAKE_LOG" || fail "the assistant isn't told of it: $(cat "$FAKE_LOG")"
    grep "got check" "$FAKE_LOG" | tail -1 | grep -qv "hidden" || fail "Mika is still hidden: $(cat "$FAKE_LOG")"
    echo "ok: the assistant puts a hidden face right with a close-up"
    ;;
*) fail "what is $part?" ;;
esac
