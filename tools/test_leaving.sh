#!/usr/bin/env bash
# Makes films without a window: in the terminal, in the background, and with the help of other computers, for which other processes stand here.
#   tools/test_leaving.sh [terminal|background|stopping|helping]    all of it, side by side, or one part
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# == 0 ]]; then
    parts=()
    for part in terminal background stopping helping; do "tools/test_leaving.sh" $part & parts+=($!); done
    bad=0; for p in "${parts[@]}"; do wait "$p" || bad=1; done
    ((bad)) || echo "ok: test_leaving"
    exit $bad
fi
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
command -v ffmpeg >/dev/null || { echo "test_leaving: this needs ffmpeg" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_STATE_HOME XDG_DATA_HOME
films="$HOME/.local/state/beemodel-blood/films"
# What is left in the background ends with this.
trap 'for d in "$films"/*/; do [[ ! -e "$d/lock" ]] || touch "$d/stop"; done 2>/dev/null; kill $(jobs -p) 2>/dev/null || true; sleep 1; rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout -k 5 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
is() { [[ "$2" == "$3" ]] || fail "$1: '$2' and not '$3' in: ${said:-}"; }
# Waits until that holds, for a minute at most.
until_() { local what="$1"; shift; for _ in $(seq 300); do if "$@" 2>/dev/null; then return; fi; sleep 0.2; done; fail "$what: $(cat "$films"/*/state.txt 2>/dev/null)"; }
frames() { ffmpeg -v error -i "$1" -f framemd5 - | grep -v '^#' | sha256sum; }
state() { grep -qx "stage $2" "$films"/*/state.txt && [[ "$(grep -lx "path $HOME/$1" "$films"/*/state.txt | xargs grep -lx "stage $2" | wc -l)" -ge 1 ]]; }
some() { compgen -G "$1" >/dev/null; }

# A film of 31 frames in four shots, and the same with pictures that take long.
tiny='wait 1; run render.set width=64 height=36 samples=1 bounces=1 noise=0; run shot.set name="The garden" end=10; run shot.set name="The flower" end=79; run shot.set name="Oh!" end=127; run shot.set name="In the hive" end=163'
do_it film --do "$tiny; key ctrl+s; type ~/small; key Enter" >/dev/null
do_it film --do "$tiny; run render.set samples=1500 width=128 height=72; key ctrl+s; type ~/slow; key Enter" >/dev/null
# Drafts have few samples, whatever is asked for, so for one that takes long the pictures are large.
do_it film --do "$tiny; run render.set samples=16 width=640 height=360; key ctrl+s; type ~/large; key Enter" >/dev/null
[[ -s small.bee && -s slow.bee && -s large.bee ]] || fail "no scenes"

if [[ $1 == terminal ]]; then
# In the terminal; also where no graphics card can be used.
said="$(VK_DRIVER_FILES=/none VK_ICD_FILENAMES=/none timeout -k 5 60 "$model" --render small.bee a.mp4 2>&1)" || fail "it ends with $?: $said"
has "The garden: done"; has "The film is ready: $HOME/a.mp4 with 31 frames"
code=0; said="$(timeout -k 5 60 "$model" --render small.bee a.mp4 2>&1)" || code=$?
is "a film that is there" "$code" 1; has "replace=true"
said="$(do_it --render small.bee a.mp4 replace=true)"; has "no shot looks otherwise"
code=0; said="$("$model" --render none.bee x.mp4 2>&1)" || code=$?; is "no scene" "$code" 1
code=0; said="$("$model" --render small.bee x.txt 2>&1)" || code=$?; is "no film" "$code" 1; has "has to end with"
code=0; said="$("$model" --render small.bee 2>&1)" || code=$?; is "too little" "$code" 2; has "usage"
said="$(do_it --render small.bee up youtube quality=Draft)"; has "ready for YouTube"; [[ -s up/title.txt && -s up/thumbnail.jpg ]] || fail "the folder: $(ls up)"
# Ctrl+C keeps what is done; here it is a SIGTERM, as a shell has its background processes ignore the other.
"$model" --render slow.bee c.mp4 device=CPU >c.txt 2>&1 & p=$!
until_ "its first picture" some 'c.parts/*.png'
kill $p; code=0; wait $p || code=$?; said="$(cat c.txt)"
is "stopped" "$code" 3; has "goes on from there"; some 'c.parts/*.png' || fail "nothing is kept"
[[ ! -e c.parts/frames.txt && ! -e c.parts/scene.bee ]] || fail "it still calls for help"
echo "ok: a film is made in the terminal, and goes on after Ctrl+C"
fi

if [[ $1 == background ]]; then
do_it --render small.bee a.mp4 >/dev/null
# In the background: two, one after the other, after the window has gone. Then there is nothing of it left but the film.
said="$(do_it small.bee --do "run render.leave path=~/b.mp4 device=CPU; run render.leave path=~/p.png start=3 end=4; try render.leave path=~/b.txt; try render.leave path=~/b.mp4 end=99; try render.left_stop id=7; run app.ai_wait seconds=1; run render.left; run app.tab name=Render; dump")"
has "b.mp4 is made in the background"; has "has to end with"; has "the film ends with frame 31"; has "there is no film 7"; has 'section "In the background"'; has 'button "Stop '
until_ "the film in the background" state b.mp4 done; until_ "the one after it" state p.png done
is "the same film as in the terminal" "$(frames b.mp4)" "$(frames a.mp4)"
is "the pictures" "$(ls p | paste -sd' ')" "p_0003.png p_0004.png"
! some "$films/*/scene.bee" || fail "the scenes are still there"
said="$(do_it small.bee --do 'run app.tab name=Render; run app.ai_wait seconds=1; click Remove; run app.ai_wait seconds=1; click Remove; run app.ai_wait seconds=1; run render.left')"
has "No film is in the background"; [[ -s b.mp4 ]] || fail "the film has gone too"
# By the file page, and the folder for YouTube.
said="$(do_it small.bee --do 'run app.layout kind=Standard; click Render; click Make a film…; wait 1; dump; click Made; click In the background; click Make film; run app.ai_wait seconds=1; dump; run render.left; run render.leave path=~/y youtube=true quality=Draft')"
has "In this window"; has "Getting ready"
until_ "the one of the page" state small.mp4 done; until_ "the folder" state y done; [[ -s y/description.txt ]] || fail "the folder: $(ls y)"
# One that can't be made says why.
said="$(do_it small.bee --do 'run render.leave path=~/none/f.mp4')"; until_ "a folder that isn't there" state none/f.mp4 failed
grep -q "there is no folder $HOME/none" "$films"/*/state.txt || fail "why: $(cat "$films"/*/state.txt)"
rm -rf "$films"
echo "ok: films are made in the background, one after the other, when the window has gone"
fi

if [[ $1 == stopping ]]; then
# Stopped, gone on with, cut off as by a power cut, and gone on with again.
said="$(do_it slow.bee --do 'run render.leave path=~/s.mp4 device=CPU')"
until_ "its first picture" some 's.parts/*.png'
said="$(do_it small.bee --do 'run app.tab name=Render; click Stop s.mp4; run app.ai_wait seconds=1')"
until_ "it stops" state s.mp4 stopped
n="$(ls s.parts/*.png | wc -l)"
said="$(do_it small.bee --do 'run app.tab name=Render; click Go on; run app.ai_wait seconds=1; run render.left')"
until_ "it goes on" state s.mp4 works; (($(ls s.parts/*.png | wc -l) >= n)) || fail "pictures have gone"
pkill -KILL -f -- "--render-left $films/"; sleep 0.5
sed -i 's/^since .*/since 5/' "$films"/*/state.txt
said="$(do_it small.bee --do 'run render.left; run app.tab name=Render; dump')"; has "It was cut off"; has 'button "Go on"'
echo "ok: one in the background is stopped and goes on, also after a power cut"
fi

if [[ $1 == helping ]]; then
# Two helpers: one that waits in the folder for any film, and one that is told which; and one that was turned off in the middle of a picture.
mkdir shared; cp large.bee shared/h.bee
"$model" --help-film shared device=CPU >h1.txt 2>&1 & w=$!
timeout -k 5 110 "$model" --render shared/h.bee shared/h.mp4 quality=Draft device=CPU >h0.txt 2>&1 & p=$!
until_ "the call" test -s shared/h.draft.parts/frames.txt
"$model" --help-film shared/h.mp4 >h2.txt 2>&1 & o=$!
wait $p || fail "the film: $(cat h0.txt)"; wait $o || fail "a helper: $(cat h2.txt)"
said="$(cat h0.txt h1.txt h2.txt)"; has "$(cat /proc/sys/kernel/hostname) helped"; has "The film is ready"
made="$(grep -ho '^Made [0-9]*' h1.txt h2.txt | cut -d' ' -f2 | paste -sd+ | bc)"; ((made > 0)) || fail "they made nothing: $said"
do_it --render large.bee alone.mp4 quality=Draft device=CPU >/dev/null
is "the same film as of one" "$(frames shared/h.mp4)" "$(frames alone.mp4)"
is "what is left there" "$(ls shared/h.draft.parts | sed 's/.*\.//' | sort | uniq -c | xargs)" "1 lock 4 mp4"
# A note of one that was turned off, and another version.
timeout -k 5 110 "$model" --render shared/h.bee shared/k.mp4 quality=Draft device=CPU >h0.txt 2>&1 & p=$!
until_ "the call" test -s shared/k.draft.parts/frames.txt
m="$(grep -E '^[0-9a-f]{32}$' shared/k.draft.parts/frames.txt | tail -1)"; printf attic >"shared/k.draft.parts/$m.taken"
mkdir old.parts; sed 's/^BeeModel .*/BeeModel 0.0.1/' shared/k.draft.parts/frames.txt >old.parts/frames.txt; cp large.bee old.parts/scene.bee
code=0; said="$("$model" --help-film old.parts 2>&1)" || code=$?; is "another version" "$code" 1; has "made by BeeModel 0.0.1"
wait $p || fail "it waits for one that is off: $(cat h0.txt)"; said="$(cat h0.txt)"; has "; attic"
kill $w; wait $w || fail "the one that waits ends with $?"
code=0; said="$("$model" --help-film shared/h.mp4 2>&1)" || code=$?; is "nothing to help with" "$code" 1; has "no film is being made"
echo "ok: several computers make one film, and it is the same as by one; nobody waits for one that is off"
fi
