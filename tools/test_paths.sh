#!/usr/bin/env bash
# Tries paths and what goes along them by scripts, without a window.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
export BEE_CHARACTERS="$HOME/lib"
do_it() { timeout 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# Without the bar at the top, which has the number of the frame.
# Without the top of the window and the line at its bottom.
same() { cmp -s <(tail -c +500000 "$1" | head -c -100000) <(tail -c +500000 "$2" | head -c -100000); }

said="$(do_it path --size 1300x1000 --do 'wait 1; run time.go to=1; run scene.list; run time.go to=288; run scene.list; run action.list; run path.list name=Road; run select.object name=Car; wait 1; dump')"
has '"Car" at=-15.000,2.500,0.000'; has '"Car" at=13.000,2.500,0.000'; has 'look="Car"'; has 'act=Walk start=1 end=275 to="Around the table"'; has 'goes along it: "Car"'
has 'section "Along a path" open'; has 'menu "Path" Road'
[[ "$(grep '^"Car wheel"' <<<"$said" | sort -u | wc -l)" == 2 ]] || fail "the wheels stand still: $said"
echo "ok: the sample drives, and Properties says along which path"

# The point in the middle, dragged in the view.
said="$(do_it path --size 1300x874 --do 'wait 1; click Change points; run time.go to=150; wait 1; run path.list name=Road; shot a.ppm; move 535 387; press left; move 540 380; move 600 300; wait 1; shot b.ppm; release left; wait 1; run path.list name=Road; key ctrl+z; wait 1; run path.list name=Road; shot c.ppm')"
[[ "$(grep -c 'points="-15.000,2.500,0.000 .* 2.000,0.600,0.000 ' <<<"$said")" == 2 ]] || fail "a drag doesn't move a point, or undo doesn't bring it back: $said"
grep '^"Road"' <<<"$said" | sed -n 2p | grep -Eq ',0\.000 [0-9.]+,[0-9.]+,0\.000 5\.000,-0\.600,0\.000' || fail "the point left the ground: $said"
! same a.ppm b.ppm || fail "nothing is seen of the drag"
echo "ok: a point is dragged along the ground, and the car goes another way at once"

said="$(do_it path --size 1300x874 --do 'wait 1; click Change points; wait 1; key E; move 700 480; press left; release left; wait 1; run path.list name=Road; key X; run path.list name=Road; key ctrl+r; run path.list name=Road; key F; wait 1; dump; key Tab; run scene.list; run time.go to=100; wait 1; dump')"
[[ "$(grep '^"Road" round' <<<"$said" | sed 's/.*points="\([^"]*\)".*/\1/' | wc -w | tr -d ' ')" == $((10 + 9 + 17)) ]] || fail "E, X and Ctrl+R don't add and delete points: $said"
has 'checkbox "Closed" true'
echo "ok: keys add points, delete them and close the path"

said="$(do_it --size 1280x1100 --do 'key shift+a; wait 1; click Path; click Round path; wait 1; key Tab; run prop.add like=Car at=3,0,0; run select.object name=Car; run select.object name="Round path" extend=true; wait 1; click Object; wait 1; click Bend and combine; click Go along a path; wait 1; run select.object name=Car; run object.wheels; wait 1; dump; click Faces; wait 1; click As it is turned; wait 1; run scene.list; click Path; wait 1; click None; wait 1; run scene.list; run edit.undo; run scene.list')"
has '4 wheels turn'; has 'menu "Path" Round path'
[[ "$(grep -c '^"Car" .*follows(.*face=Keep' <<<"$said")" == 2 && "$(grep -c '^"Car" at' <<<"$said")" == 3 ]] || fail "the menus don't work: $said"
echo "ok: the menus add a path, and have something go along it"

said="$(do_it path --do 'run object.follow name=Otto path=Road')"; has 'act=Walk'
said="$(do_it path --do 'run object.follow name=Road path=Road')"; has "can't go along itself"
said="$(do_it path --do 'wait 1; run object.follow name=Car bank=0.5; key ctrl+s; type ~/s; key Enter; wait 1')"
[[ -s s.bee ]] || fail "it isn't saved: $said"
said="$(do_it s.bee --do 'run time.go to=288; run scene.list; run path.list name="In the air"')"
has '"Car" at=13.000,2.500,0.000'; has 'bank=0.5'; has 'round=true'; has 'rolls=0.3'
echo "ok: commands say what can't be, and a file keeps it all"

said="$(do_it path --do 'run render.set width=128 height=72 samples=1; run render.film path=~/f.png start=100 end=101 device=CPU; run render.told')"
two=($(find . -path '*f*.png' | sort -u)); ((${#two[@]} == 2)) || fail "the pictures aren't there: $said $(find .)"
! cmp -s "${two[0]}" "${two[1]}" || fail "the film stands still"
echo "ok: a film has it too"
