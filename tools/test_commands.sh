#!/usr/bin/env bash
# Short ways to a command, and ways back: the field that finds any of them, sub menus, the round menu, the numbers of the last step
# and the list of steps. The parts work at the same time, each in a folder of its own.
set -euo pipefail
cd "$(dirname "$0")/.."
top="$PWD"
parts=(find menus last steps talks)
if [[ $# == 0 ]]; then
    out="$(mktemp -d)"; trap 'rm -rf "$out"' EXIT
    for p in "${parts[@]}"; do "$top/tools/test_commands.sh" "$p" >"$out/$p" 2>&1 & pids+=($!); done
    bad=0
    for k in "${!parts[@]}"; do wait "${pids[$k]}" || bad=1; cat "$out/${parts[$k]}"; done
    exit $bad
fi
model="$top/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME
trap 'rm -rf "$HOME"' EXIT
mkdir -m 700 "$HOME/run"
export XDG_RUNTIME_DIR="$HOME/run" BEEMODEL_CLAUDE="$top/tools/fake_claude.py" FAKE_LOG="$HOME/log"
cd "$HOME"
do_it() { "$model" "$@" 2>&1; }
run_it() { said="$(do_it "$@")" || fail "it stopped: $said"; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# The picture without the bar at the top and the line at the bottom, which say what was done.
same() { python3 -I - "$1" "$2" <<'P'
import sys
def rows(p):
    d = open(p, "rb").read(); w, h = (int(x) for x in d.split(b"\n", 3)[1].split()); b = d[-w * h * 3:]
    return b[60 * w * 3:(h - 24) * w * 3]
a, b = (rows(p) for p in sys.argv[1:])
sys.exit(sum(x != y for x, y in zip(a, b)) > 30)
P
}
edges="run select.none; run object.add kind=Cylinder name=Can; run mesh.edit; run mesh.level kind=Edges; run mesh.select_all"

case "$1" in
find)
    # Typed and done without the mouse; then it is the first of what was found lately, in the next window too.
    run_it --preferences "$HOME/likes" --do "$edges; key F3; type bev; key Enter; dump; run edit.history; key F3; dump; key Escape"
    has 'number "Width" 0.'; has "Bevel: Can"
    [[ "$(grep -A1 '^field "Find" *\[' <<<"$said" | grep -c '^item "Bevel" Mesh')" == 1 ]] || fail "Bevel isn't the first of those found lately: $said"
    grep -q '^found Mesh › Bevel$' likes || fail "it isn't kept: $(cat likes)"
    # Every line of every menu is found, whatever is worked at.
    run_it --do "run app.find_test; run select.none; run app.find_test; run select.all; run app.find_test; run select.none; run object.add kind=Cube; run mesh.edit; run app.find_test; run mesh.level kind=Edges; run app.find_test; run mesh.level kind=Faces; run app.find_test"
    [[ "$(grep -c 'lines of the menus are found' <<<"$said")" == 6 ]] || fail "$said"
    run_it --do "run select.none; run object.add kind=Path; run mesh.edit; run app.find_test"; has "lines of the menus are found"
    # What would follow the pointer is done at once, by a tenth of how large it is.
    run_it --do "run select.none; run object.add kind=Cube; run mesh.edit; run mesh.level kind=Faces; run mesh.select_none; run mesh.select_facing way=0,0,1; key F3; type inset; key Enter; key F3; type extrude; key Enter; run edit.history"
    has "Inset: Cube"; has "Extrude: Cube"
    # Another word for it; something in no menu; what is asked for; and what can't be done now.
    run_it --do "key F3; type copy; dump; key Escape; key F3; type modif bev; key Enter; run edit.history"
    [[ "$(grep -A1 '^field "Find" copy' <<<"$said" | tail -1)" == 'item "Duplicate" Object'* ]] || fail "copy isn't Duplicate: $said"
    has "Add modifier: Cube"
    run_it --do "key F3; type rename; key Enter; dump; type Box; key Enter; run scene.list"; has '"Box" at='
    run_it --do "key F3; type loop cut; dump; key Enter; run edit.history"; grep -q '^item "Loop cut" off\|^item "Loop cut".* off' <<<"$said" || fail "a loop cut without a mesh: $said"; has "Nothing was done yet"
    echo "ok: any command is found by typing, and done by Enter"
    ;;
menus)
    run_it --do "click Add; dump; click Light; dump; click Spot; run scene.list"
    (( $(grep -c '^item\|^submenu' <<<"$(sed '/^submenu "Liquid"/q' <<<"$said")") < 26 )) || fail "the menu Add is long again: $said"
    has '"Spot" at='
    # With the keys alone: Right goes in, Left comes back.
    run_it --do "click Object; click Shading; click Shade smooth; run edit.history"; has "Shade"
    # The round one: a click, a short pull with the button held, the keys, and the list that is behind it.
    run_it --do "move 500 400; press right; release right; wait 1; dump; click Hide; run scene.list"; has '"Cube" at=0.000,0.000,1.000 turn=0.000,0.000,20.000 scale=1.000,1.000,1.000 faces=200 active hidden'
    run_it --do "move 500 400; press right; move 500 440; move 440 400; release right; move 560 400; key Enter; run edit.history"; has "Scale"
    run_it --do "move 500 400; press right; release right; wait 1; click More…; dump; click Duplicate linked"; has 'submenu "Shading"'
    run_it --do "run app.right_menu kind=List; move 500 400; press right; release right; dump"; has 'submenu "Shading"'; hasnt 'More…'
    run_it --do "run select.none; move 60 740; press right; release right; wait 1; dump"; has "Add…"
    echo "ok: sub menus, and a round menu under the right button"
    ;;
last)
    # The issue's own example: the mesh follows, and one Ctrl+Z takes all of it back.
    run_it --do "$edges; run scene.list; run mesh.bevel width=0.05; run scene.list; drag Width 20; dump; drag Segments 40; dump; run scene.list; run edit.history; key ctrl+z; run scene.list; dump"
    [[ "$(grep -c 'Bevel' <<<"$(sed -n '/done, /,/"Cube"/p' <<<"$said")")" == 1 ]] || fail "it became more than one step: $said"
    mapfile -t faces < <(grep '"Can" at' <<<"$said" | sed 's/.*faces=\([0-9]*\).*/\1/')
    (( faces[1] > faces[0] && faces[2] > faces[1] && faces[3] == faces[0] )) || fail "the faces: ${faces[*]}: $said"
    hasnt 'number "Width" 0.050 [62 691 248 20]
number "Segments" 2'
    # Typed in by the key F9; it goes when something else is selected.
    run_it --do "run select.none; run object.add kind=Cylinder name=Can; key F9; type 2; key Enter; run scene.list; dump; run select.object name=Cube; wait 1; dump"
    has '"Can" at=2.000'; [[ "$(grep -c '^spot "Last step"' <<<"$said")" == 1 ]] || fail "the panel stays: $said"
    echo "ok: the numbers of the last step change it"
    ;;
steps)
    adds=""; for k in 1 2 3 4 5 6 7 8 9 10; do adds+="run object.add kind=Cube name=B$k at=$((k - 5)),-4,$k; "; done
    run_it --size 1400x900 --do "run app.history; run select.none; ${adds}run view.all; run select.none; wait 1; move 400 850; shot a.ppm; dump; click 4 Add: B3; wait 1; move 400 850; shot b.ppm; run edit.history; click 12 Select nothing; wait 1; move 400 850; shot c.ppm; run edit.history"
    has "4 done, 8 undone"; has "12 done, 0 undone"
    same a.ppm c.ppm || fail "forward again it is another picture"
    ! same a.ppm b.ppm || fail "back is the same picture"
    # What the assistant did for one request.
    legs='change {\"step\":\"Legs\",\"commands\":[{\"do\":\"object.add\",\"kind\":\"Cylinder\",\"name\":\"Leg\"}]}'; roof="${legs//Cylinder/Cube}"; roof="${roof//Leg/Top}"
    run_it --size 1400x900 --do "run app.assistant; run app.history; run object.add kind=Cone name=Mine; run assistant.say text=\"$legs
$roof\"; run assistant.wait; wait 1; dump; click Take back; run edit.history; wait 1; click Do again; run edit.history"
    has "1 done, 2 undone"; has "3 done, 0 undone"; has "AI: Legs"
    echo "ok: a list of steps, to go back and forward by a click"
    ;;
talks)
    run_it --do "run app.assistant; run assistant.say text=first; wait 1; dump; click New talk; wait 1; dump; click Say; type second; key Enter; run assistant.wait; wait 1; dump; click Earlier talks; click first; run assistant.say text=third; wait 1; dump"
    has 'button "New talk"'; has 'Earlier talks, to go on with'; has "I heard: second"
    [[ "$(grep -c '"--resume", "talk-1"' "$FAKE_LOG")" == 1 && "$(grep -c '^started' "$FAKE_LOG")" == 3 ]] || fail "how it was started: $(cat "$FAKE_LOG")"
    [[ "$(tail -90 <<<"$said" | grep -c 'I heard: first\|I heard: third')" == 2 ]] || fail "the earlier talk isn't shown: $said"
    echo "ok: a new talk, and an earlier one again"
    ;;
*) fail "no such part: $1" ;;
esac
