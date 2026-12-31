#!/usr/bin/env bash
# Tries faces in BeeModel by scripts, without a window: mouths that follow words and voices, moods, sliders, and a face for something without one.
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

said="$(do_it faces --size 1600x1000 --do 'wait 1; dump; run action.list who=Mika; run shot.go name=Crumbs; run time.go to=132; shot a.ppm; run time.go to=147; shot b.ppm')"
has 'place "Mika: Say There are crumbs in your moustache!"'; has 'place "Otto: Afraid"'; has 'act=Say start=1'; has 'words="Otto? Who ate the last cookie?"'
! cmp -s a.ppm b.ppm || fail "the face doesn't move"
echo "ok: the sample shows who says what"

said="$(do_it faces --size 1600x1000 --do 'wait 1; click Mika: Say There are crumbs in your moustache!; wait 1; click Words; key ctrl+a; type Crumbs!; key Enter; wait 1; dump; run action.list who=Mika; click Action; wait 1; click Again, after it; wait 1; run action.list who=Mika; key ctrl+z; key ctrl+z; run action.list who=Mika')"
has 'field "Words" Crumbs!'; has 'button "Follow a voice…"'
(( $(grep -c 'words="Crumbs!"' <<<"$said") == 3 )) || fail "it isn't said, or not again: $said"
(( $(grep -c 'words="There are crumbs in your moustache!"' <<<"$said") == 1 )) || fail "undo doesn't bring the words back: $said"
said="$(do_it faces --size 1600x1000 --do 'wait 1; click Add an action for Miso; wait 1; click Blink; run action.list who=Miso; run select.object name="Miso Expression"; run app.tab name=Object; wait 1; click Mood; wait 1; click Sad; wait 1; dump')"
(( $(grep -c 'act=Blink' <<<"$said") == 2 )) || fail "no blinking: $said"
grep -qE 'slider "Smile" -0\.[3-9]' <<<"$said" || fail "it doesn't look sad: $said"
echo "ok: words are typed and repeated, and moods chosen"

# A voice of a second and a half: half a second each of sound, silence and sound.
python3 -I - <<'P'
import math, struct, wave
w = wave.open("voice.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(16000)
w.writeframes(b"".join(struct.pack("<h", int(9000 * math.sin(i * 0.08)) if i // 8000 != 1 else 0) for i in range(24000))); w.close()
open("voice.tsv", "w").write("0.00\tX\n0.20\tD\n0.60\tB\n1.40\tX\n")
open("not.wav", "w").write("no sound")
P
[[ -s voice.wav && -s voice.tsv ]] || fail "python3 makes no voice"
quiet='run app.layout kind=Actions; wait 1; run character.add like=Mika; run action.add who=Mika act=Say start=10 words="La la"; '
said="$(do_it --size 1500x900 --do "$quiet run file.voice path=voice.wav who=Mika id=1; bench 2; wait 1; run app.tab name=Film; wait 1; run action.list; dump; run file.voice path=voice.tsv who=Mika start=60 words=Hm; bench 2; wait 1; run action.list; dump; key ctrl+s; type ~/talk; key Enter; wait 1")"
grep -qE 'id=1 act=Say start=10 end=4[5-7] .*words="La la"' <<<"$said" || fail "it doesn't last as long as the voice: $said"
grep -qE 'id=2 act=Say start=60 .*words="Hm"' <<<"$said" || fail "no second one: $said"
has 'fact "Voice" voice.wav'; has 'fact "Mouth shapes" 4'
said="$(do_it talk.bee --size 1500x900 --do 'run app.layout kind=Actions; wait 1; run action.list; dump')"
has 'words="La la"'; has 'place "Mika: Say Hm"'
said="$(do_it --size 1500x900 --do "$quiet run file.voice path=not.wav who=Mika; bench 2; wait 1; run action.list")"; has 'words="La la"'
(( $(grep -c 'act=Say' <<<"$said") == 1 )) || fail "it says what is no sound: $said"
said="$(do_it --size 1500x900 --do "$quiet click Mika: Say La la; wait 1; click Follow a voice…; wait 1; dump")"; has 'button "Follow it"'
echo "ok: a voice from a file says how long it lasts, and a file keeps it"

said="$(do_it --size 1200x800 --do 'wait 1; run select.none; run select.object name=Sphere; run face.give; run view.selected; run view.front; shot n.ppm; run face.set open=1 smile=1; shot o.ppm; run scene.list; run face.give on=Sphere')"
has '"Sphere Mouth"'; has '"Sphere Eye.L"'; has "has a face that moves already"
! cmp -s n.ppm o.ppm || fail "its face doesn't move"
said="$(do_it script --size 1500x900 --do 'wait 1; run shot.speak all=true')"; has "no face that moves yet"
echo "ok: anything can have a face, and who has none is named"
