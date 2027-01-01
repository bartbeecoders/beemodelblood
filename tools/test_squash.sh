#!/usr/bin/env bash
# Tries squash and stretch, and drawings that stay for some frames, by scripts, without a window.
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
same() { cmp -s <(tail -c +500000 "$1") <(tail -c +500000 "$2"); }

said="$(do_it squash --size 1500x900 --do 'wait 1; run action.list; run scene.list; run app.tab name=Film; wait 1; dump; run edit.undo')"
has 'act=Jump start=20 end=50 much=1.5 squash=1'; has '"Rubber ball" at='; has ' squash=1'; has 'menu "Drawing" Every 2nd frame'; has '"Squash and stretch"'
echo "ok: the sample has both, and Properties says so"

said="$(do_it squash --size 1500x900 --do 'wait 1; run app.tab name=Film; wait 1; click Drawing; wait 1; click Every 3rd frame; wait 1; dump; click Squash and stretch; wait 1; run action.list; run edit.undo; run action.list who=Rubber; run edit.undo; dump')"
has 'menu "Drawing" Every 3rd frame'; has 'menu "Drawing" Every 2nd frame'
[[ "$(grep -c 'act=Jump start=20 end=50 much=1.5 blend' <<<"$said")" == 2 ]] || fail "it is still squashed: $said"
grep -q 'who="Rubber" .*act=Jump start=20 .*squash=1' <<<"$said" || fail "undo doesn't bring it back: $said"
echo "ok: Properties changes both for all, and undo takes it back"

said="$(do_it squash --size 1500x900 --do 'wait 1; run app.layout kind=Actions; wait 1; click Rubber: Jump; wait 1; dump; run app.layout kind=Standard; run select.object name="Rubber ball"; wait 1; run app.tab name=Object; wait 1; dump')"
[[ "$(grep -c 'number "Squash" 1' <<<"$said")" == 2 ]] || fail "an action or a thing has no Squash: $said"
echo "ok: single actions and things have their own"

# What stands still is as it is; what plays has the drawing of two frames before now and then.
do_it squash --size 900x600 --do 'wait 1; run app.fill; run time.go to=30; shot a.ppm; run time.go to=31; shot b.ppm; run film.motion squash=0; shot c.ppm' >/dev/null
! same a.ppm b.ppm || fail "nothing moves from frame to frame"
! same b.ppm c.ppm || fail "squash can't be seen"
small='run render.set width=128 height=72 samples=1'
said="$(do_it squash --do "$small; run render.film path=~/two.png start=30 end=33 device=CPU; run render.told; run film.motion every=1; run render.film path=~/one.png start=30 end=33 device=CPU; run render.told")"
two=($(find . -name 'two*.png' -o -path '*two*/*.png' | sort -u)); one=($(find . -name 'one*.png' -o -path '*one*/*.png' | sort -u))
((${#two[@]} == 4 && ${#one[@]} == 4)) || fail "the pictures aren't there: $said $(find .)"
same_file() { cmp -s "$1" "$2"; }
# From the first frame on in twos: 29 and 30, 31 and 32, 33 and 34.
same_file "${two[1]}" "${two[2]}" || fail "a drawing doesn't stay in a film"
! same_file "${two[0]}" "${two[1]}" && ! same_file "${two[2]}" "${two[3]}" || fail "a film stands still"
for k in 0 1 2; do ! same_file "${one[k]}" "${one[k + 1]}" || fail "a film has a drawing for two frames, though it shouldn't"; done
echo "ok: a film has a new drawing at every second frame, or at every one"

said="$(do_it squash --do 'run film.motion every=9')"; has 'a drawing stays for 1 to 4 frames'
said="$(do_it squash --do 'run action.set who=Rubber id=1 squash=1')"; has 'Blink squashes nobody'
said="$(do_it squash --size 900x600 --do 'wait 1; run shot.add name=One start=1 end=48 camera=Camera every=3; run film.motion squash=1.5; key ctrl+s; type ~/s; key Enter; wait 1')"
[[ -s s.bee ]] || fail "it isn't saved: $said"
said="$(do_it s.bee --do 'run shot.list; run action.list; run scene.list; run app.tab name=Film; dump')"
has 'every=3'; has 'squash=1.5'
echo "ok: commands say what can't be, and a file keeps it all"
