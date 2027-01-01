#!/usr/bin/env bash
# Tries hands that take, hold and reach, feet on steps and eyes that follow, by scripts, without a window.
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

said="$(do_it hands --size 1500x900 --do 'wait 1; run app.layout kind=Actions; wait 1; dump; run time.go to=60; shot a.ppm; run time.go to=230; shot b.ppm; run time.go to=337; shot c.ppm; run time.go to=440; shot d.ppm')"
has 'place "Mika: Hold Cup"'; has 'place "Otto: Hold Cup"'; has 'place "Mika: Glance at Miso"'; has 'place "Mika: Reach on Table"'; has 'place "Otto: Drink"'
for x in "a b" "b c" "c d"; do read -r p q <<<"$x"; ! cmp -s "$p.ppm" "$q.ppm" || fail "nothing moves between $p and $q"; done
echo "ok: the sample shows who holds what, and they do it"

said="$(do_it hands --size 1500x900 --do 'wait 1; run app.layout kind=Actions; click Mika: Hold Cup; wait 1; dump; click Put on; wait 1; click Table; wait 1; dump; run action.list who=Mika; run edit.undo; run action.list who=Mika')"
has 'menu "What" Cup'; has 'menu "Put on" By itself'; has 'menu "Put on" A place'; has 'number "Place X"'
grep -q 'act=Hold start=166 .*to="Cup" at=' <<<"$said" || fail "it isn't put on the table: $said"
grep -q 'act=Hold start=166 .*to="Cup" blend' <<<"$said" || fail "undo doesn't bring it back: $said"
echo "ok: Properties says what is held and where it is put"

said="$(do_it hands --size 1500x900 --do 'wait 1; run app.layout kind=Actions; run select.object name=Ball; run time.go to=20; click Add for Mika; wait 1; click Hold: Ball; wait 1; dump; run action.list who=Mika')"
grep -q 'act=Hold start=20 .*to="Ball"' <<<"$said" || fail "no hold: $said"
has 'fact "Out of reach by"'
said="$(do_it hands --size 1500x900 --do 'wait 1; run app.layout kind=Actions; run select.none; run time.go to=20; click Add for Mika; wait 1; click Hold; wait 1; run action.list who=Mika')"
hasnt 'act=Hold start=20 '
echo "ok: a menu has them take what is selected, and what is too far away is said"

said="$(do_it hands --do 'run action.add who=Miso act=Hold to=Ball start=430 end=470')"; has 'out of reach'; has 'walk to it first'
said="$(do_it hands --do 'run action.add who=Miso act=Hold')"; has 'hold what?'
said="$(do_it hands --size 900x600 --do 'wait 1; run app.fill; run time.go to=230; shot e.ppm; key ctrl+s; type ~/cup; key Enter; wait 1')"
[[ -s cup.bee ]] || fail "it isn't saved: $said"
said="$(do_it cup.bee --size 900x600 --do 'wait 1; run action.list')"
has 'act=Hold start=166 end=335 to="Cup"'; has 'act=Drink start=210'; has 'act=Glance'; has 'act=Reach'
echo "ok: commands say what can't be, and a file keeps it all"
