#!/usr/bin/env bash
# Tries movements from words by scripts, without a window. In place of Kimodo it has a stand-in, whose person walks ahead with an arm up.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fake="$PWD/tools/fake_kimodo.py"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME BEE_MOTION
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
export BEE_CHARACTERS="$HOME/lib"
do_it() { timeout 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# Without the bar at the top, which has what was done last.
# Without the top of the window and the line at its bottom.
same() { cmp -s <(tail -c +500000 "$1" | head -c -120000) <(tail -c +500000 "$2" | head -c -120000); }

said="$(do_it words --size 1500x900 --do 'wait 1; run action.list; click Mika: does a hip hop dance while moving around; wait 1; dump' | head -400)"
has 'act=Do start='; has 'words="runs forward and then leaps over an obstacle in front of them"'; has 'fact "Movement" Made'; has 'button "Another way"'; hasnt 'Still being made'
said="$(do_it words --do 'run action.add who=Mika act=Do start=10 words="sneaks in and trips"')"; has './run.sh get-motion'
said="$(do_it words --do 'run action.add who=Mika act=Do start=10')"; has 'do what? Give the words'
echo "ok: the sample has movements that were made, and without the program it says how to get that"

d="$HOME/.local/share/beemodel-blood/motion"
mkdir -p "$d/engine/bin" "$d/text"
touch "$d/soma.gguf" "$d/text/text.gguf" "$d/text/tokenizer.gguf"
cp "$fake" "$d/engine/bin/kmd-generate"
# A script waits by itself until it is made.
made='wait 1'

said="$(do_it actions --size 900x600 --do "wait 1; run time.go to=60; wait 1; shot a.ppm; run action.add who=Mika act=Do start=1 words=\"Mika sneaks in, then trips over the rug.\"; $made; run time.go to=60; wait 1; shot b.ppm; run action.list who=Mika; run edit.undo; run action.list who=Mika; run edit.redo; run action.list who=Mika; wait 1; shot c.ppm; key ctrl+s; type ~/s; key Enter; wait 1")"
has 'It is being made now'
[[ "$(grep -c 'act=Do start=1 end=192 words="sneaks in, then trips over the rug"' <<<"$said")" == 2 ]] || fail "one undo doesn't take it back, or redo doesn't bring it: $said"
grep -qx '5 100 1 120 A person sneaks in. | 121 A person trips over the rug.' "$d/asked.txt" || fail "it was asked for otherwise: $(cat "$d/asked.txt")"
! same a.ppm b.ppm || fail "what was made isn't done"
same b.ppm c.ppm || fail "redo brings something else"
[[ -z "$(find "$d" -name '.made*')" ]] || fail "something is left behind: $(ls -a "$d")"
echo "ok: words become a movement, in one step for undo"

rm "$d/asked.txt"
said="$(do_it s.bee --do "run action.list who=Mika; $made; run time.go to=60; wait 1; shot d.ppm; run action.again who=Mika id=10; $made; run action.list who=Mika")"
has 'words="sneaks in, then trips over the rug"'
[[ "$(grep -c . "$d/asked.txt")" == 2 ]] && grep -q '^5 100 2 120' "$d/asked.txt" || fail "a file has its movement made again, or Another way is the same one: $(cat "$d/asked.txt")"
echo "ok: a file has the movement with it, and there is another way to do it"

said="$(do_it words --size 1500x900 --do "wait 1; run time.go to=100; click Add for Mika; wait 1; click Do what you write…; wait 1; type limps away; key Enter; wait 1; $made; wait 1; dump; click Another way; $made; wait 1; run action.list who=Mika")"
has 'limps away" '; has 'field "Words" limps away'; has 'fact "Movement" Made, 4 s'; has 'start=100 end=195 words="limps away"'
echo "ok: in the window it is typed above the blocks"

rm "$d/asked.txt"
said="$(do_it words --size 1500x900 --do "wait 1; run action.add who=Mika act=Do start=100 words=\"refuses\"; $made; run app.tab name=Film; wait 1; dump; run action.list who=Mika; run action.again; $made; run action.set words=dies; $made; run action.again; $made; run action.set words=\"waves\"; $made; run action.list")"
has 'fact "Movement" Not made yet'; has 'button "Make it"'; hasnt 'Still being made'
[[ "$(grep -c refuses "$d/asked.txt")" == 2 && "$(grep -c dies "$d/asked.txt")" == 2 && "$(grep -c started "$d/asked.txt")" == 3 ]] || fail "what can't be made is asked for otherwise: $(cat "$d/asked.txt")"
grep -q 'A person waves' "$d/asked.txt" || fail "it isn't started again: $(cat "$d/asked.txt")"
echo "ok: what can't be made is told, and is tried again only when somebody asks"
