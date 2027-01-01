#!/usr/bin/env bash
# Tries the ready actions in BeeModel by scripts, without a window: the blocks in time, their values, and what the characters do.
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
# Where the block of that name is: its left edge, its middle, its right edge, and how high.
block() { grep -F "place \"$1\"" <<<"$said" | head -1 | sed -E 's/.*\[([0-9]+) ([0-9]+) ([0-9]+) ([0-9]+)\]/\1 \2 \3 \4/' | awk '{print $1, int($1 + $3 / 2), $1 + $3, int($2 + $4 / 2)}'; }

said="$(do_it actions --size 1600x1000 --do 'wait 1; dump; run action.list; shot a.ppm; run time.go to=60; shot b.ppm; run time.go to=200; shot c.ppm')"
has 'place "Mika: Sit on Bench"'; has 'place "Otto: Point at Miso"'; has 'mark "Add an action for Miso"'
! cmp -s a.ppm b.ppm && ! cmp -s b.ppm c.ppm || fail "nobody moves"
echo "ok: the sample shows who does what, and they do it"

read -r left mid right high <<<"$(block 'Otto: Walk')"
one=$(( high )); step=$(( mid + 30 ))
said="$(do_it actions --size 1600x1000 --do "wait 1; click Otto: Walk; wait 1; dump; move $mid $one; press left; move $step $one; move $((mid + 41)) $one; dump; shot d.ppm; release left; wait 1; dump; run action.list who=Otto; run edit.undo; run action.list who=Otto")"
has 'number "From frame" 100'; has 'button "As long as it needs"'; has 'number "Blend"'
grep -q 'act=Walk start=100 ' <<<"$said" || fail "undo doesn't bring it back: $said"
grep -qE 'act=Walk start=11[0-9] ' <<<"$said" || fail "it wasn't carried: $said"
(( $(grep -c 'act=Walk' <<<"$said") == 2 )) || fail "a step too many: $said"
said="$(do_it actions --size 1600x1000 --do "wait 1; move $((right - 2)) $one; press left; move $((right + 20)) $one; move $((right + 60)) $one; release left; wait 1; run action.list who=Otto")"
grep -qE 'act=Walk start=100 end=1(8|9)[0-9] ' <<<"$said" || fail "its end wasn't carried: $said"
echo "ok: a block goes to another time, and its end too, by one step each"

said="$(do_it actions --size 1600x1000 --do 'wait 1; run select.object name=Box; run time.go to=60; click Add an action for Miso; wait 1; dump; click Walk: Box; wait 1; dump; run action.list who=Miso; click Remove action; run action.list who=Miso')"
has 'Look: Box'; has 'number "From frame" 60'
grep -q 'id=6 act=Walk start=60 .*to="Box"' <<<"$said" || fail "no walk to the box: $said"
(( $(grep -c 'id=6 act=Walk' <<<"$said") == 1 )) || fail "it stays: $said"
said="$(do_it actions --size 1600x1000 --do 'wait 1; click Mika: Dance; wait 1; click Does; wait 1; click Bow; wait 1; click Mika: Bow; click Action; wait 1; click Again, after it; wait 1; run action.list who=Mika; click Action; wait 1; click Turn all that Mika does into keys; wait 1; dump; run action.list')"
(( $(grep -c 'who="Mika" .*act=Bow' <<<"$said") == 2 )) || fail "it doesn't bow twice: $said"
tail -20 <<<"$said" | grep -q 'who="Otto"' || fail "no list: $said"
! tail -20 <<<"$said" | grep -q 'who="Mika"' || fail "Mika still acts: $said"
echo "ok: menus add an action for what is selected, change it, repeat it and take it away"

said="$(do_it --size 1500x900 --do 'run app.layout kind=Actions; wait 1; dump; click Choose a character; bench 3; dump')"
has 'button "Choose a character'
said="$(do_it --size 1500x900 --do 'run character.add like=Pip; run app.layout kind=Actions; wait 1; run action.add act=Walk; key ctrl+s; type ~/acts; key Enter; wait 1')"
[[ -s acts.bee ]] || fail "it isn't saved: $said"
said="$(do_it acts.bee --do 'run action.list')"; has 'who="Pip" id=1 act=Walk start=1'
echo "ok: a new scene leads to the library, and a file keeps what they do"
