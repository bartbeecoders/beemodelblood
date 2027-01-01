#!/usr/bin/env bash
# Lets an AI into BeeModel's window, by scripts and without a real one: a program from outside, by `beemodel --mcp`, and a stand-in for
# Claude Code (tools/fake_claude.py) that the assistant starts. The parts work at the same time, each in a folder of its own.
#
#   tools/test_ai.sh [PART...]    outside, proof, limits, files, film, assistant, script, trouble
set -euo pipefail
cd "$(dirname "$0")/.."
top="$PWD"; model="$PWD/build/beemodel"
fail() { head -c 5000 <<<"FAIL: ${part:-}: $*" >&2; exit 1; }
if (($# != 1)); then
    here="$(mktemp -d)"; trap 'rm -rf "$here"' EXIT
    (($#)) && parts=("$@") || parts=(outside proof limits files film assistant script trouble)
    pids=()
    for p in "${parts[@]}"; do "$0" "$p" >"$here/$p" 2>&1 & pids+=($!); done
    bad=0
    for k in "${!parts[@]}"; do wait "${pids[k]}" || bad=1; cat "$here/${parts[k]}"; done
    exit $bad
fi
part="$1"
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_STATE_HOME
trap 'rm -rf "$HOME"' EXIT
export XDG_RUNTIME_DIR="$HOME/run" BEEMODEL_CLAUDE="$top/tools/fake_claude.py" FAKE_LOG="$HOME/log"
mkdir -m 700 "$XDG_RUNTIME_DIR"; touch "$FAKE_LOG"
cd "$HOME"
# A window that does what it is told, and an AI that asks what the lines say meanwhile. `said`: the window; `got`: the answers.
both() {
    local lines="$1"; shift
    timeout 90 "$model" "$@" >window 2>&1 & local w=$!
    got="$(timeout 80 python3 -I "$top/tools/ai_client.py" "$model" <<<"$lines" 2>&1)" || fail "the AI stopped: $got"
    wait $w || fail "the window: $(cat window)"
    said="$(cat window)"
}
do_it() { timeout 90 "$model" "$@" 2>&1; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
answer() { sed -n "${1}p" <<<"$got"; }
# The N-th answer has that, and is right (`good`) or wrong (`bad`).
good() { local a; a="$(answer "$1")"; [[ "$a" == *"$2"* && "$a" == *'"wrong": false'* ]] || fail "answer $1 has no '$2', or went wrong: $a"; }
bad() { local a; a="$(answer "$1")"; [[ "$a" == *"$2"* && "$a" == *'"wrong": true'* ]] || fail "answer $1 didn't go wrong with '$2': $a"; }
told() { grep -qF -- "$1" "$FAKE_LOG" || fail "the stand-in never had '$1': $(cat "$FAKE_LOG")"; }
add() { echo "change {\"step\":\"$1\",\"commands\":[{\"do\":\"object.add\",\"kind\":\"Cube\",\"name\":\"$1\",\"at\":[0,3,1]}]}"; }
take='change {"step":"Less","commands":[{"do":"object.delete","on":["Torus"]}]}'
# How much of the blue Torus a picture of the window shows in its view: "some" or "none".
torus() { python3 -I - "$1" <<'P'
import sys
d = open(sys.argv[1], "rb").read(); i = len(d) - 1280 * 800 * 3; n = 0
for y in range(300, 700, 3):
    for x in range(200, 800, 3):
        r, g, b = d[i + (y * 1280 + x) * 3:][:3]
        n += b > r + 60 and b > g + 20
print("some" if n > 300 else "none" if n < 30 else n)
P
}

case "$part" in
outside)
    both "look
commands {\"names\":[\"object.add\",\"nothing.such\"]}
$(add Box)
picture {\"wide\":320,\"from\":\"corner\",\"of\":[\"Box\"]}
look {\"names\":[\"Box\"],\"facts\":true}
undo
look {\"names\":[\"Box\"]}
change {\"step\":\"x\",\"commands\":[{\"do\":\"object.add\",\"kind\":\"Cube\",\"name\":\"One\"},{\"do\":\"object.add\",\"kind\":\"Wrong\"}]}
look
picture {\"of\":[\"nothing\"]}" --do "run app.ai may=Edit; run app.ai_wait count=10; dump"
    good 1 '\"objectsInScene\":6'; good 2 "object.add:"; good 3 '\"name\":\"Box\"'; good 4 '"picture": [320, 240]'; good 5 '\"volume\":8'
    good 6 ""; [[ "$(answer 7)" != *'\"at\"'* ]] || fail "undone, and still there: $(answer 7)"
    bad 8 ""; good 9 '\"objectsInScene\":6'; bad 10 "nothing"
    has 'menu "AI: edits"'
    echo "ok: an AI looks, takes pictures, adds and undoes, all or nothing"

    # What isn't its own waits for the user; the views show it, and after Accept they show the same.
    both "$take
picture {\"wide\":320,\"proposed\":true}
proposal
look
$take
change {\"step\":\"Red\",\"commands\":[{\"do\":\"object.set\",\"on\":[\"Sphere\"],\"color\":[1,0,0]}]}
proposal
undo
look {\"names\":[\"Sphere\"]}" --do "run app.ai may=Edit; run select.none; shot was.ppm; run app.ai_wait count=2; dump; shot after.ppm; click Before; shot before.ppm; wait 0.7; dump; click Accept; run app.ai_wait count=6; run select.none; shot done.ppm; dump; click Reject; run app.ai_wait count=9; dump; key ctrl+z; shot undone.ppm"
    good 1 '\"proposed\"'; good 2 '[320, 240]'; good 3 "accepted your proposal"; good 4 '\"objectsInScene\":5'; bad 5 ""; good 6 '\"proposed\"'; good 7 "rejected"; bad 8 ""; good 9 '[0.9,0.9,0.92]'
    has 'label "AI: deletes Torus   (Less)"'; has 'button "Accept" off'; has 'button "Accept"  ['
    for k in was:some after:none before:some done:none undone:some; do [[ "$(torus "${k%:*}.ppm")" == "${k#*:}" ]] || fail "the Torus in ${k%:*}: $(torus "${k%:*}.ppm")"; done
    echo "ok: what isn't its own is a proposal, which is seen, accepted and rejected"
    ;;
proof)
    # A box with a lid that opens by 100 degrees, proven without a picture, and twice the same.
    lid='change {"step":"Lid","happened":true,"commands":[{"do":"object.add","kind":"Cube","name":"Box","at":[0,3,0.25],"size":[1,0.6,0.5]},{"do":"physics.add","kind":"Passive"},{"do":"object.add","kind":"Cube","name":"Lid","at":[0,3,0.53],"size":[1,0.6,0.04]},{"do":"joint.add","name":"Lid","to":"Box","kind":"Hinge","at":[0,3.3,0.51],"axis":[-1,0,0],"low":0,"high":100,"speed":90,"force":200}]}'
    both "$lid
look {\"happened\":true}
look {\"happened\":true}
change {\"step\":\"Wrong\",\"commands\":[{\"do\":\"object.add\",\"kind\":\"Box\"},{\"do\":\"object.ad\",\"kind\":\"Cube\"},{\"do\":\"object.add\",\"kind\":\"Cube\",\"position\":[0,0,0]},{\"do\":\"object.add\",\"kind\":\"Cube\",\"size\":\"big\"},{\"do\":\"object.set\",\"on\":[\"Lit\"],\"color\":[1,0,0]}]}
change {\"step\":\"Posts\",\"each\":[{\"h\":1},{\"h\":2}],\"picture\":\"corner\",\"commands\":[{\"do\":\"object.add\",\"kind\":\"Cube\",\"name\":\"Post \$i\",\"at\":[\"\$i*2\",-4,\"\$h/2\"],\"size\":[0.2,0.2,\"\$h\"]}]}
change {\"step\":\"Room\",\"commands\":[{\"do\":\"joint.room\",\"name\":\"Hinge Lid\"}]}" --do "run app.ai may=Edit; run app.ai_wait count=6; dump"
    good 1 'ends at 100 degrees'; good 2 'ends at 100 degrees'
    [[ "$(answer 2)" == "$(answer 3)" ]] || fail "it isn't told the same twice: $(answer 2) $(answer 3)"
    for k in 1 2 3 4 5; do bad 4 "Command $k"; done
    good 5 '[640, 480]'; good 5 'Post 2'; good 5 '2]'; hasnt '"Cube.001"'; good 6 'from 0 to 100 degrees'
    # Ten fixed jobs cost no more than they did.
    said="$(timeout 110 python3 -I "$top/tools/tokens.py" "$model" 2>&1)" || fail "$said"
    has together
    echo "ok: it proves a lid without a picture, hears of all mistakes at once, and ten jobs cost no more than they did"
    ;;
limits)
    # Nobody comes in before the user says so; what looks changes nothing; and off is off.
    said="$(timeout 20 python3 -I "$top/tools/ai_client.py" "$model" "ai.sock" <<<"look")"
    has "No BeeModel window lets an AI in"
    both "look
$(add Box)
file {\"do\":\"new\"}
picture {\"wide\":64}" --do "run app.ai may=Look; run app.ai_wait count=4; dump; run app.ai may=Off; dump"
    good 1 Cube; bad 2 "lets you look, and not change"; bad 3 "lets you look"; good 4 "[64, 48]"
    has 'menu "AI: looks"'; has 'menu "AI" '; hasnt '"Box"'
    # One that turns it off meanwhile; another window that has it on; and files, which are a permission of their own.
    timeout 60 "$model" --do "run app.ai may=Edit; run app.ai_wait count=3; run app.ai may=Off; run app.ai_wait seconds=0.5" >first 2>&1 & first=$!
    got="$(timeout 50 python3 -I "$top/tools/ai_client.py" "$model" <<<"$take
file {\"do\":\"save\",\"path\":\"~/x.bee\"}
proposal")"
    bad 2 "doesn't let you use files"; bad 3 ""
    wait $first || fail "$(cat first)"
    timeout 60 "$model" --do "run app.ai may=Edit; run app.ai_wait seconds=4" >first 2>&1 & first=$!
    for _ in {1..50}; do [[ -S "$XDG_RUNTIME_DIR/beemodel-blood/ai.sock" ]] && break; sleep 0.1; done
    said="$(do_it --do "run app.ai may=Edit; run app.ai_wait seconds=0.5; dump; shot refused.ppm")"; has 'menu "AI" '
    wait $first || fail "$(cat first)"
    [[ ! -e "$XDG_RUNTIME_DIR/beemodel-blood/ai.sock" ]] || fail "the socket stays"
    # A folder that others can read isn't used.
    chmod 755 "$XDG_RUNTIME_DIR/beemodel-blood"
    said="$(do_it --do "run app.ai may=Look; run app.ai_wait seconds=0.5; dump")"; has 'menu "AI" '
    # While the user moves something it waits.
    chmod 700 "$XDG_RUNTIME_DIR/beemodel-blood"
    both "look
look {\"names\":[\"Cube\"]}" --do "run app.ai may=Edit; run app.ai_wait count=1; move 300 500; key G; move 420 500; run app.ai_wait seconds=1; key Escape; run app.ai_wait count=2"
    good 2 '\"at\":[0,0,1]'
    # The menu.
    said="$(do_it --do "click AI; dump; click Look and edit; dump; click AI: edits; click Files too; dump; click AI: edits, files; click Copy the command for Claude Code; dump; click AI: edits, files; click Nothing; dump")"
    has 'menu "AI: edits, files"'
    [[ "$(grep -E '^menu "AI' <<<"$said" | tail -1)" == 'menu "AI" '* ]] || fail "the menu doesn't turn it off: $said"
    echo "ok: nobody comes in unasked, looking changes nothing, off is off, and one window has it"
    ;;
files)
    echo "mine" >theirs.obj
    cat >box.obj <<'OBJ'
o Part
v 0 0 0
v 1 0 0
v 1 1 0
v 0 1 0
f 1 2 3 4
OBJ
    both "file {\"do\":\"save\",\"path\":\"~/one.bee\"}
file {\"do\":\"open\",\"path\":\"~/nothing.bee\"}
$(add Box)
file {\"do\":\"new\"}
file {\"do\":\"save\"}
file {\"do\":\"export\",\"path\":\"~/box.stl\",\"of\":[\"Box\"],\"scale\":1000}
file {\"do\":\"export\",\"path\":\"~/box.stl\",\"of\":[\"Box\"]}
file {\"do\":\"export\",\"path\":\"~/theirs.obj\"}
file {\"do\":\"export\",\"path\":\"~/ours.obj\"}
file {\"do\":\"export\",\"path\":\"~/ours.obj\"}
file {\"do\":\"import\",\"path\":\"~/box.obj\"}
undo
file {\"do\":\"save\",\"path\":\"~/box.obj\"}
file {\"do\":\"save\",\"path\":\"~/copy.bee\"}
file {\"do\":\"open\",\"path\":\"one.bee\"}
file {\"do\":\"save\"}
file {\"do\":\"new\"}
look
file {\"do\":\"open\",\"path\":\"~/one.bee\"}
file {\"do\":\"import\",\"path\":\"~/theirs.obj\"}
file {\"do\":\"sing\"}" --do "run app.ai may=Edit files=true; run app.ai_wait count=21; dump"
    good 1 "one.bee"; bad 2 ""; good 3 Box; bad 4 "aren't saved"; good 5 "one.bee"; good 6 "box.stl"; good 7 "box.stl"; bad 8 "you didn't write it"; good 9 "ours.obj"; good 10 "ours.obj"
    good 11 '\"name\":\"Part\"'; good 12 ""; bad 13 ".bee"; good 14 "copy.bee"; bad 15 "whole path"; good 16 "one.bee"; good 17 "Another scene is open"; good 18 '\"objectsInScene\":'; good 19 "It has 7 objects"; bad 20 ""; bad 21 "is one of"
    [[ "$(cat theirs.obj)" == mine && -s one.bee && -s copy.bee && -s ours.mtl ]] || fail "the files: $(ls)"
    hasnt 'button "Cancel"'; has '"Box"'
    # What another program wrote since isn't its own any more.
    timeout 60 "$model" --do "run app.ai may=Edit files=true; run app.ai_wait count=2" >window 2>&1 & w=$!
    got="$( (echo 'file {"do":"export","path":"~/again.obj"}'; sleep 3; echo "changed" >>again.obj; echo 'file {"do":"export","path":"~/again.obj"}') | timeout 50 python3 -I "$top/tools/ai_client.py" "$model")"
    wait $w || fail "$(cat window)"
    good 1 again.obj; bad 2 "changed since"; [[ "$(tail -1 again.obj)" == changed ]] || fail "it wrote over it"
    echo "ok: files are saved, opened, imported and exported without a question, and only its own are written over"
    ;;
film)
    # It asks for the film each time, and the user says yes or no in the window. A film of two short shots.
    small='run render.set width=64 height=36 samples=1 bounces=1 noise=0; run shot.add name=One start=1 end=6 here=true; run shot.add name=Two start=1 end=4 here=true'
    start='film {"do":"start","path":"~/its.mp4"}'
    both "film {\"do\":\"start\",\"path\":\"its.mp4\"}
film {\"do\":\"start\",\"path\":\"~/its.gif\"}
film {\"do\":\"wait\"}
$start
film {\"do\":\"wait\"}
film {\"do\":\"start\",\"path\":\"~/its.mp4\",\"quality\":\"Draft\"}
film {\"do\":\"stop\"}" --do "$small; run app.ai may=Edit; run app.ai_wait count=4 proposal=true; dump; try app.ai_accept; run app.ai_wait count=6 proposal=true; dump; click No; run app.ai_wait count=7; dump"
    bad 1 "whole path"; bad 2 "has to end with .mp4"; bad 3 "No film of yours"; good 4 "The user agreed, and the film is being made to $HOME/its.mp4"; good 5 "The film is ready: $HOME/its.mp4 with 10 frames"; good 6 "doesn't want the film"; bad 7 "No film of yours"
    has 'label "AI asks to make the film: 2 shots, 0:00.4, 64 × 36, to ~/its.mp4"'; has 'in place of the file ~/its.mp4"'; has 'AI asks to make the film as a quick draft: 2 shots'; has 'fact "One" done'
    [[ -s its.mp4 ]] || fail "no film: $(ls)"
    # The folder for YouTube, asked for in the same way.
    both 'film {"do":"start","youtube":true,"path":"~/up.mp4"}
film {"do":"start","youtube":true,"path":"~/up"}
film {"do":"wait"}' --do "$small; run app.ai may=Edit; run app.ai_wait count=2 proposal=true; dump; try app.ai_accept; run app.ai_wait count=3"
    bad 1 "is a folder"; good 2 "The user agreed"; good 3 "up"; has "in the folder ~/up, for YouTube"
    [[ -s up/film.mp4 && -s up/thumbnail.jpg && -s up/checklist.txt ]] || fail "no folder: $(ls . up)"
    # Who may only look can't ask, and the question goes when that is taken back.
    both "$start" --do "$small; run app.ai may=Look; run app.ai_wait count=1"; bad 1 "The user lets you look"
    both "$start" --do "$small; run app.ai may=Edit; run app.ai_wait count=1 proposal=true; run app.ai may=Look; dump; try app.ai_accept; run app.ai_wait"; bad 1 "No film of yours"; hasnt "asks to make the film"
    # The assistant, whose question stands while a picture is looked at, too.
    said="$(do_it --do "$small; run app.assistant; run assistant.say text=\"film {\\\"do\\\":\\\"start\\\"}\" background=true; run app.ai_wait proposal=true; dump; key F11; wait 1; dump; click Make film; run assistant.wait; key Escape; dump")" || fail "$said"
    has "Asks to make the film"; has "Waits for your answer: Make film or No, below"; [[ "$(grep -c '^main "Make film"\|^button "Make film"' <<<"$said")" == 2 && -s Film.mp4 ]] || fail "the assistant's film: $said"
    told "The user agreed"
    echo "ok: an AI has the film made, once the user says yes"
    ;;
assistant)
    python3 -I - <<'P'
import struct, zlib
def part(k, d): return struct.pack(">I", len(d)) + k + d + struct.pack(">I", zlib.crc32(k + d))
w, h = 3200, 40
open("wide.png", "wb").write(b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + part(b"IDAT", zlib.compress((b"\0" + b"\xff\x40\x10" * w) * h)) + part(b"IEND", b""))
P
    said="$(do_it --do "run app.assistant; dump; click Say; type Hello there; key Enter; run assistant.wait; run assistant.say text=look; run assistant.picture path=wide.png; dump; click Say; type And this?; click Send; run assistant.wait; run assistant.say text=again; dump; run assistant.set model=Opus selection=false; run assistant.say text=\"with another\"; run assistant.new; dump; run assistant.say text=new; dump")" || fail "$said"
    has "Nothing starts before you send something"; has 'text "" I heard: Hello there'; has 'Looks at the scene'; has '× wide.png'; has '(wide.png)'
    told 'heard "Hello there\n\n[Selected now: \"Cube\".]"'; told "['image/png']"; told 'heard "with another"'; told '"--model", "opus", "--resume", "talk-1"'; told '"--tools", ""'; told '"--restricted"'; told "room=32768 in $HOME/.local/state/beemodel-blood/assistant"
    [[ "$(grep -c '^started' "$FAKE_LOG")" == 3 && "$(grep '^started' "$FAKE_LOG" | tail -1)" != *'"--resume"'* ]] || fail "how often it was started: $(cat "$FAKE_LOG")"
    [[ "$(stat -c %a .local/state/beemodel-blood/prompts)" == 600 && "$(cat .local/state/beemodel-blood/prompts)" == $'"And this?"\n"Hello there"' ]] || fail "what was asked isn't kept: $(cat .local/state/beemodel-blood/prompts)"
    [[ -z "$(find "$XDG_RUNTIME_DIR" -name 'assistant-*')" ]] || fail "its socket stays"
    sock="$(grep -o 'assistant-[0-9]*' "$FAKE_LOG" | head -1)"; [[ -n "$sock" ]] || fail "it has no socket"
    ! pgrep -f "$sock.sock" >/dev/null || fail "it still runs"
    echo "ok: a talk, with what is selected and a picture, goes on with another model, and begins anew"

    # What was sent before, in another window; and what is kept of the choices.
    said="$(do_it --do "run app.assistant; click Say; type draft; key Up; key Up; dump; key Down; key Down; dump; click Earlier; dump; click Hello there; dump" --preferences "$HOME/likes")" || fail "$said"
    [[ "$(grep '^field "Say"' <<<"$said" | cut -d'[' -f1 | tr -d '\n')" == 'field "Say" Hello there field "Say" draft field "Say" draft field "Say" Hello there ' ]] || fail "what was sent before: $(grep '^field "Say"' <<<"$said")"

    # It changes the scene; what isn't its own waits for Accept, and the user stops it.
    : >"$FAKE_LOG"
    printf -v many '%s\\n%s\\n%s' "$(add Box | sed 's/["\\]/\\&/g')" "$(sed 's/["\\]/\\&/g' <<<"$take")" proposal
    many="${many//\\n/ }"
    said="$(do_it --do "run app.assistant; run assistant.say text=\"$(add Box | sed 's/["\\]/\\&/g')\"; run assistant.say text=\"$(sed 's/["\\]/\\&/g' <<<"$take")\"; run assistant.say text=proposal background=true; run app.ai_wait proposal=true; dump; wait 1; click Accept; run assistant.wait; dump; run assistant.set may=Files; run assistant.say text=\"file {\\\"do\\\":\\\"save\\\",\\\"path\\\":\\\"~/its.bee\\\"}\"; run assistant.set may=Look; run assistant.say text=\"$(add Two | sed 's/["\\]/\\&/g')\"; dump; run assistant.say text=wait background=true; run app.ai_wait seconds=1; click Stop; run assistant.wait; dump")" || fail "$said"
    has 'label "AI: deletes Torus   (Less)"'; has "Waits for your answer"; has "Changes: Box"; has "File: save"; has 'Changes: Two: The user lets you look'; has 'text "" Stopped'; hasnt 'choice "Two"'
    told "accepted your proposal"; told "interrupted"; [[ -s its.bee ]] || fail "it saved nothing"
    has 'menu "AI" '
    echo "ok: it changes, proposes, saves and stops, as far as it may"
    ;;
script)
    # From an idea to a script, by the buttons of the page; and a change to it, which is asked for since the user changed a shot.
    export FAKE_SCRIPT="$HOME/orders"
    cat >first <<'L'
look {"film":true}
change {"step":"Script","commands":[{"do":"film.set","title":"Wheels","story":"A snail wins."},{"do":"film.cast","name":"Lente","empty":true,"about":"Slow"},{"do":"film.cast","name":"Road","kind":"Set","empty":true},{"do":"shot.add","name":"Start","scene":"Morning","set":"Road","who":"Lente","camera":"","about":"Lente waits.","lines":"Lente: (sighs) Ready.\nNarrator: She was not."},{"do":"shot.add","name":"Finish","scene":"Noon","camera":"","seconds":2}]}
A snail with wheels.
L
    cat >second <<'L'
change {"step":"Script 2","commands":[{"do":"shot.set","name":"Start","lines":"Lente: Now!"},{"do":"shot.remove","name":"Finish"}]}
proposal
It is shorter.
L
    cp first orders
    said="$(do_it --do "run app.layout kind=Script; click Write the script; try script.write; click Film idea; type A snail; key Enter; type wins; click Seconds wanted; type 20; key Enter; click Write the script; run assistant.wait; wait 1; dump; run film.script; run shot.list; reveal What happens in Start; click What happens in Start; type She waits.; key Escape; key ctrl+s; type ~/snail; key Enter; key ctrl+z; key ctrl+z; dump")" || fail "$said"
    has "write first what the film is about"; has 'text "" I heard: A snail with wheels.'; has 'field "Film title" Wheels'; has "    LENTE: (sighs) Ready."; has "    NARRATOR: She was not."; has "SCENE 2. Noon"; has 'camera=none set="Road" who="Lente"'
    told "asks on the script page"; told 'Wanted: 20 seconds.\nThe idea:\nA snail\nwins"'
    [[ "$(grep -c '^choice "Look at Start"' <<<"$said")" == 1 ]] || fail "all of it isn't one step to undo: $said"
    cp second orders
    said="$(do_it snail.bee --do "run app.layout kind=Script; click Look at Start; click Change it; type quicker; key Enter; run app.ai_wait seconds=1.5; wait 1; dump; click Before; dump; click Accept; run assistant.wait; wait 1; dump; run film.script")" || fail "$said"
    has "This is what an AI proposes"; has 'text "" Lente: Now!'; has "Taken out: Finish"; has 'field "What happens in Start" Lente waits.She waits.'; has "    LENTE: Now!"; has 'text "" I heard: It is shorter.'
    told 'The user looks at the shot \"Start\" now'; told 'The change:\nquicker"'; told "accepted your proposal"
    [[ "$(tail -4 <<<"$said")" != *Finish* ]] || fail "the shot stays: $said"
    # It may only look; and without Claude Code the page says why nothing comes.
    said="$(do_it snail.bee --do "run app.layout kind=Script; run assistant.set may=Look; try script.ask text=quicker")"; has "may only look now"
    said="$(BEEMODEL_CLAUDE=/nothing/there do_it snail.bee --do "run app.layout kind=Script; run script.write; wait 1; dump")"; has "Claude Code can't be started"
    echo "ok: a script comes from an idea, and changes when asked, after a look at what is different"
    ;;
trouble)
    say='run app.assistant; click Say; type Do it; key Enter; run assistant.wait; dump'
    said="$(BEEMODEL_CLAUDE=/nothing/there do_it --do "$say")" || fail "$said"
    has "Claude Code can't be started: it isn't there"; has 'field "Say" Do it'
    said="$(do_it --do "${say/Do it/die}; run assistant.say text=\"and on\"; dump")" || fail "$said"
    has "Claude Code ended: the fake one died"; has "I heard: and on"; told '"--resume", "talk-1"'
    said="$(FAKE_TALK=lost do_it --do "run app.assistant; run assistant.say text=one; run assistant.set model=Haiku; run assistant.say text=two; dump; run assistant.say text=three; dump")" || fail "$said"
    has "doesn't have this talk any more"; has "I heard: three"
    # One that isn't signed in; one that says nonsense; and one that never stops by itself.
    printf '#!/bin/sh\nread l\necho not json\necho "{}"\necho "{\\"type\\":\\"result\\",\\"subtype\\":\\"success\\",\\"is_error\\":true,\\"result\\":\\"Not logged in · Please run /login\\"}"\ncat >/dev/null\n' >out; chmod +x out
    said="$(BEEMODEL_CLAUDE="$HOME/out" do_it --do "$say")" || fail "$said"
    has "Claude Code isn't signed in"; has 'field "Say" Do it'
    printf '#!/bin/sh\ntrap "" TERM\nwhile :; do sleep 0.2; done\n' >deaf; chmod +x deaf
    said="$(BEEMODEL_CLAUDE="$HOME/deaf" do_it --do "${say/run assistant.wait/run app.ai_wait seconds=1}; click Stop; dump; run assistant.wait; dump")" || fail "$said"
    has "Stopping…"; has 'text "" Stopped'; ! pgrep -f "$HOME/deaf" >/dev/null || fail "it still runs"
    said="$(env -u XDG_RUNTIME_DIR "$model" --do "$say" 2>&1)" || fail "$said"
    has "XDG_RUNTIME_DIR isn't set"
    echo "ok: without Claude Code, or with one that ends, hangs or isn't signed in, it says so and nothing is lost"
    ;;
*) fail "what is $part?" ;;
esac
