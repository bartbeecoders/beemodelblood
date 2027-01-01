#!/usr/bin/env bash
# Tries the check of the shots, and their repair, by scripts and without a window: by the buttons of the Film, by commands, by an AI from outside, and by
# the assistant (a stand-in for it, tools/fake_claude.py). The parts work at the same time, each in a folder of its own.
#
#   tools/test_checks.sh [PART...]    film, commands, ai, assistant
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
many() { [[ "$(grep -cF -- "$2" <<<"$said" || true)" == "$1" ]] || fail "not $1 times '$2': $said"; }

case "$part" in
film)
    said="$(do_it mistakes --size 1500x900 --do 'wait 1; dump; click Check; wait 1; dump; click Shot Crumbs; run app.tab name=Film; wait 1; dump')"
    has 'button "Check"'; has 'mark "Check of An empty plate" fine'; has "mark \"Check of Crumbs\" Mika's face is hidden behind Vase"
    has "mark \"Check of Old crumbs\" The edge of the picture cuts off"; has "mark \"Check of Miso\" Miso looks away from the camera"
    has "Otto's left foot is 5 cm in Book"; has "Pip's feet are 5 cm in Floor"; has "Nib's feet are 9 cm above Floor"
    has 'button "Repair 4"'; has 'button "Ask the assistant"'; has 'button "Repair this shot"'; has 'button "Go to frame'
    echo "ok: Check finds what is wrong in each shot, and the Film and Properties say it"
    said="$(do_it mistakes --size 1500x900 --do 'wait 1; click Check; wait 1; click Repair 4; wait 1; click Shot Crumbs; run app.tab name=Film; wait 1; dump; key ctrl+z; key ctrl+z; click Check; wait 1; dump')"
    for s in "An empty plate" Crumbs "Old crumbs" Miso "All of them"; do has "mark \"Check of $s\" fine"; done
    has 'fact "Check" nothing wrong was found'; has "Moved the camera On Mika"
    many 1 'button "Repair 4"'; many 1 "9 cm above Floor"
    echo "ok: Repair puts all of it right, says what it did, and one undo takes it back"
    ;;
commands)
    said="$(do_it mistakes --do 'run shot.check all=true; run shot.repair name=Miso; run shot.check name=Miso; run shot.repair all=true; run shot.check all=true; try shot.check name=Nope')"
    has "Something is wrong in 4 of 5 shots"; has "Moved the camera On Miso"; has "Nothing wrong was found
Miso: fine"; has "Miso: nothing to repair"; has "Bent Otto's left leg"; has "Raised Pip by 5 cm"; has "Lowered Nib by 9 cm"; has "Nothing wrong was found in 5 shots"; has 'no shot "Nope"'
    echo "ok: shot.check and shot.repair do the same in scripts"
    ;;
ai)
    timeout 90 "$model" mistakes --size 1200x800 --do 'run app.ai may=Edit; run app.ai_wait count=5; wait 1; run app.ai_wait seconds=1; click Accept; wait 1; run app.ai_wait count=7' >window 2>&1 & w=$!
    got="$(timeout 80 python3 -I "$top/tools/ai_client.py" "$model" <<<'check
check {"shots":["Crumbs"],"picture":false}
check {"shots":["Miso"],"frame":300}
check {"shots":["Nope"]}
change {"step":"Repair","commands":[{"do":"shot.repair","all":true}]}
proposal
check' 2>&1)" || fail "the AI stopped: $got"
    wait $w || fail "the window: $(cat window)"
    answer() { said="$(sed -n "${1}p" <<<"$got")"; }
    answer 1; has "5 cm in Floor"; has "hidden behind Vase"; has "next row: Crumbs, frame"; has '"picture": [1548,'
    answer 2; has "hidden behind Vase"; hasnt "Miso"; has '"picture": null'
    answer 3; has "Miso, frame 300"; has '"picture": [960,'
    answer 4; has "there are An empty plate"; has '"wrong": true'
    answer 5; has "Raised Pip by 5 cm"; has "proposed"
    answer 6; has "accepted"
    answer 7; hasnt "cm in"; hasnt "hidden"; has '\"wrong\":[]'; has '"picture": [1548,'
    python3 -I - <<'P' || fail "the picture of all shots is empty"
import struct, zlib
d = open("ai_picture.png", "rb").read(); w, h = struct.unpack(">II", d[16:24]); i, z = 8, b""
while i < len(d):
    n, = struct.unpack(">I", d[i:i + 4])
    if d[i + 4:i + 8] == b"IDAT": z += d[i + 8:i + 8 + n]
    i += n + 12
raw = zlib.decompress(z)
# Five shots in two rows; the sixth place stays white.
assert w == 1548 and len(raw) > w * h and len(set(raw[:w * 3])) > 20 and set(raw[-60:]) == {255} or len(set(raw)) > 100
P
    echo "ok: an AI gets what is wrong and a picture of each shot, and sees its repair after the user accepted it"
    ;;
assistant)
    export FAKE_SCRIPT="$HOME/orders"
    printf '%s\n' 'check' 'change {"step":"Repair the shots","commands":[{"do":"shot.repair","all":true}]}' 'proposal' 'check {"picture":false}' 'They are right now.' >orders
    said="$(do_it mistakes --size 1500x900 --do 'wait 1; click Check; wait 1; click Ask the assistant; run app.ai_wait seconds=15; wait 1; click Accept; run assistant.wait; wait 1; dump; run assistant.set may=Look; try app.check_ask')"
    has "I heard: They are right now."; has "Checks the shots"; has "may only look now"
    for l in "asks in the Film" "hidden behind Vase" "accepted your proposal"; do grep -qF -- "$l" "$FAKE_LOG" || fail "the stand-in never had '$l': $(cat "$FAKE_LOG")"; done
    grep "got check" "$FAKE_LOG" | tail -1 | grep -qv "hidden" || fail "it isn't repaired: $(cat "$FAKE_LOG")"
    echo "ok: the button asks the assistant, and it looks, repairs and looks again"
    ;;
*) fail "what is $part?" ;;
esac
