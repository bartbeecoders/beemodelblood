#!/usr/bin/env bash
# Tries what swings along: tails, ears, hair and scarves, by scripts, without a window.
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
# Without the bar at the top, which has the number of the frame.
same() { cmp -s <(tail -c +500000 "$1") <(tail -c +500000 "$2"); }

said="$(do_it swing --size 1500x950 --do 'wait 1; run app.tab name=Film; wait 1; click Part; wait 1; dump; click Miso Tail; wait 1; drag How much 60; wait 1; run bone.swings; run edit.undo; run bone.swings name=Miso; run select.object name="Miso Tail 3"; wait 1; run app.tab name=Object; wait 1; dump')"
has 'item "Miso Scarf"'; has 'item "Fern Ear"'; has 'item "Nora Hair"'; has 'item "Nib Antenna"'
has 'fact "Swings with" Miso Tail 1'; has 'slider "Limp"'
[[ "$(grep -c '"Miso Tail 1": 5 bones, stiff=1 damp=0.2 much=' <<<"$said")" == 2 && "$(grep -c '"Miso Tail 1": 5 bones, stiff=1 damp=0.2 much=1 ' <<<"$said")" == 1 ]] || fail "the slider or undo does nothing: $said"
echo "ok: Properties shows what swings, and changes it in one step"

# Played to, gone to at once, and from behind: one picture. Without swinging it is another.
do_it swing --size 900x600 --do 'wait 1; run app.fill; run time.go to=100; run time.go to=112; shot a.ppm; run time.go to=300; run time.go to=112; shot e.ppm; run time.go to=130; run time.go to=112; shot b.ppm; run bone.swing name=Miso on=false; shot c.ppm' >/dev/null
do_it swing --size 900x600 --do 'wait 1; run app.fill; run time.go to=112; shot d.ppm' >/dev/null
# The lines of ink are a hair different in every second picture of the view, also where nothing swings: so the third goes with the first.
same a.ppm b.ppm && same a.ppm d.ppm || fail "a frame isn't the same from wherever it is gone to"
! same a.ppm c.ppm || fail "swinging can't be seen"
echo "ok: a frame looks the same however it was reached"

small='run render.set width=160 height=90 samples=2'
(do_it swing --do "$small; run render.film path=~/all.png start=176 end=179 device=CPU; run render.told" >all.txt) &
(do_it swing --do "$small; run render.film path=~/one.png start=179 end=179 device=CPU; run render.told" >one.txt) &
wait
all=($(find . -path '*all*.png' | sort)); one=($(find . -path '*one*.png' | sort))
((${#all[@]} == 4 && ${#one[@]} == 1)) || fail "the pictures aren't there: $(cat all.txt one.txt) $(find .)"
cmp -s "${all[3]}" "${one[0]}" || fail "a frame made alone is another than in the film"
echo "ok: a frame of a film made alone is the same file"

said="$(do_it swing --size 900x600 --do 'wait 1; run bone.swing name="Fern Ears" stiff=3 limp=0.4; run bone.swing name=Nib on=false; key ctrl+s; type ~/s; key Enter; wait 1')"
[[ -s s.bee ]] || fail "it isn't saved: $said"
said="$(do_it s.bee --do 'run bone.swings')"
has '"Fern Ear 1.L": 3 bones, stiff=3 damp=0.2 much=0.9 limp=0.4'; has '"Miso Scarf 1"'
! grep -q Antenna <<<"$said" || fail "what was ended swings again: $said"
echo "ok: a file keeps how each swings"
