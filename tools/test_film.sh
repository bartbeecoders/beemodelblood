#!/usr/bin/env bash
# Makes films of shots in BeeModel by scripts, without a window: the Film, the Script, its keys and drags, Properties, saving, and rendering.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
# As high as the places in the strip of shots below are for.
do_it() { local s=(--size 1280x824); [[ " $* " != *" --size "* ]] || s=(); timeout 120 "$model" "$@" "${s[@]}" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
is() { [[ "$2" == "$3" ]] || fail "$1: '$2' and not '$3' in: $said"; }
# The names of the shots in their order, in the N-th list of four; and the N-th value that a widget had.
order() { grep -E '^"[^"]*" start=' <<<"$said" | sed 's/^"\([^"]*\)".*/\1/' | paste -sd'|' | cut -d'|' -f"$1"; }
value() { grep -F "$1" <<<"$said" | sed -n "${2}p" | sed 's/.*" \(.*\) \[[^]]*\]$/\1/'; }

# The sample. In the Film a frame is 3.233 points wide, and the first is at 170: the shots end at 403, 558, 674 and 946.
said="$(do_it film --layout "$HOME/desk" --do "wait 1; run app.areas; dump; run shot.list")"
has "area 10 Film"; has 'place "Shot The garden"'; has 'field "Title" Pip and the flower'
is "the first shot" "$(value 'field "Shot name"' 1)" "The garden"
[[ ! -s desk ]] || ! grep -q Film desk || fail "the layout was only lent: $(cat desk)"
echo "ok: the sample opens with its shots, and looks at the first one"

said="$(do_it film --do "wait 1; move 800 630; press left; move 700 630; move 300 630; release left; run shot.list; key ctrl+z; run shot.list; move 170 630; press left; move 300 630; key Escape; release left; run shot.list")"
is "a drag moves a shot" "$(order 1-4)" "The garden|In the hive|The flower|Oh!"
is "undone" "$(order 5-8)" "The garden|The flower|Oh!|In the hive"
is "Escape" "$(order 9-12)" "The garden|The flower|Oh!|In the hive"
said="$(do_it film --do "wait 1; move 403 630; press left; move 420 630; move 436 630; dump; release left; run shot.list; key ctrl+z; run shot.list")"
is "a drag of its end" "$(grep -c '"The garden" start=1 end=82 ' <<<"$said")" 1
is "undone" "$(grep -c '"The garden" start=1 end=72 ' <<<"$said")" 1
echo "ok: shots are dragged to another place, and by their end"

said="$(do_it film --do "wait 1; move 820 590; press left; dump; move 420 590; release left; dump; click Shot Oh!; dump; key Down; dump; key Up; dump; click Shot; click All of the scene; dump")"
is "going through the film" "$(grep '^field "Shot name"' <<<"$said" | sed 's/^field "Shot name" \(.*\) \[.*/\1/' | paste -sd'|')" "In the hive|The flower|Oh!|In the hive|Oh!"
has "button \"Oh!\""
said="$(do_it film --do "wait 1; move 500 700; key Space; wait 1; dump; wait 2.5; dump; wait 2; dump; wait 2; wait 3; dump; key Space; wait 9; dump")"
is "it plays over its cuts" "$(grep '^field "Shot name"' <<<"$said" | sed 's/^field "Shot name" \(.*\) \[.*/\1/' | paste -sd'|')" "The garden|The flower|Oh!|The garden|The garden"
echo "ok: the numbers go through the film, keys from shot to shot, and Space plays over the cuts"

said="$(do_it film --do "wait 1; click Mo in The garden; run shot.list; key ctrl+z; run shot.list; reveal Pip; wait 1; click Pip; run shot.list; key ctrl+z; move 500 630; press right; release right; click Cut it here; run time.go to=90; run shot.cut; run shot.list; run shot.remove; run shot.list")"
is "who is in it" "$(grep '^"The garden"' <<<"$said" | head -3 | sed 's/.*who="\([^"]*\)".*/\1/' | paste -sd'|')" "Pip, Mo|Pip|"
[[ "$(grep -c '^"The flower 2" start=90 end=120\|^"Shot 1" start=90 end=120' <<<"$said")" == 1 ]] || fail "a cut: $said"
echo "ok: characters come and go, and a shot is cut in two"

# A film from nothing: the first shot, a character of what is selected, a set of a folder, and the script on some lines.
said="$(do_it --do "run app.layout kind=Film; click Shot from this view; dump; run select.object name=Cube; run app.tab name=Film; reveal New character; click New character; click Of what is selected: Cube; run select.object name=Sphere; run folder.new name=Yard; reveal New set; click New set; click Yard; dump; run app.layout kind=Script; click Story; type One bee; key Enter; type Two bees; key Escape; dump; reveal Title; click Title; type My film; key Enter; key ctrl+s; type ~/mine; key Enter; run shot.list")"
has 'place "Shot Shot 1"'; has 'choice "Role Cube"'; has 'choice "Role Yard"'; has 'who="Cube"'
is "the story" "$(grep -A1 'field "Story" One bee' <<<"$said" | sed 's/ \[.*//' | paste -sd'|')" 'field "Story" One bee|Two bees'

# The Script: a line for somebody, a shot made as long as that, a scene of its own, a shot in between, who is still to be made, and back.
said="$(do_it script --layout "$HOME/desk" --do "wait 1; run app.areas; click Add a line to The garden; click Pip; type (humming) A very long song about flying over all the hills there are; key Escape; click Too short to say this: make it 5.25 s; run shot.list; key ctrl+z; run shot.list")"
has "area 11 Script"
is "a line, and a shot as long as it" "$(grep '^"The garden"' <<<"$said" | sed 's/.*seconds=\([0-9.]*\).*lines="\(.*\)" speaking.*/\1 \2/' | paste -sd'|')" "5.25 Pip: (humming) A very long song about flying over all the hills there are|3 Pip: (humming) A very long song about flying over all the hills there are"
said="$(do_it script --do "wait 1; click More of The flower; click A scene begins here; click Scene of The flower; type At the flower; key Enter; click More of The flower; click A shot after it; click Add a character; type Zed; key Enter; dump; run film.script; run shot.list; reveal Look at In the hive; click Look at In the hive; dump; reveal Who says line 1 of In the hive; click Who says line 1 of In the hive; click Zed; click Who says line 1 of In the hive; click Remove the line; dump; key ctrl+z; key ctrl+z; run film.script")"
is "the order" "$(order 1-5)" "The garden|The flower|Shot 1|Oh!|In the hive"
has "SCENE 2. At the flower"; has "SCENE 3. In the hive"; has "    PIP: Are you the sun?"
is "undone, and again Mo's" "$(grep -c "    MO: Take me there!" <<<"$said")" 2
is "the shot that is looked at" "$(value 'choice "Look at In the hive"' 2)" true
echo "ok: the script is changed on its page"
said="$(do_it mine.bee --do "run app.layout kind=Film; run app.tab name=Film; dump; run shot.list; title")"
has 'field "Title" My film'; has '"Shot 1" start=1 end='; has 'camera="Camera"'; hasnt "* mine"
echo "ok: a film is made from nothing, saved and opened again"

said="$(do_it film --do "wait 1; run time.set end=200")"
has "the shot In the hive needs the frames from 157 to 240"
said="$(do_it film --do "wait 1; run app.layout kind=Animation; run app.layout kind=Standard; run app.layout kind=Animation; click End; type 100; key Enter; dump")"
is "the Timeline can't cut a shot off" "$(value 'number "End"' 1)" "240.000"
echo "ok: the frames of the shots stay in the scene"

# A picture of each frame, over the first cut and with another camera: the film's frame 157 is the scene's 157, in the hive.
small="wait 1; run render.set width=96 height=54 samples=4 noise=0"
said="$(do_it film --do "$small; run shot.move name=\"In the hive\" before=\"The garden\"; run render.film path=~/m.png start=83 end=86 device=CPU; run render.told; key Escape; run shot.go name=\"In the hive\"; run time.go to=240; run render.start device=CPU; run render.save path=~/last.png; key Escape; run shot.go name=\"The garden\"; run time.go to=1; run render.start device=CPU; run render.save path=~/first.png; try render.film path=~/n.png start=200 end=250; key Escape; run render.film path=~/s.png of=Scene start=1 end=1 device=CPU")"
has "The film is ready: 4 pictures in"; has "the film ends with frame 240"
[[ -f m/m_0083.png && -f m/m_0086.png && ! -f m/m_0087.png ]] || fail "the pictures: $(ls m)"
cmp -s m/m_0084.png last.png || fail "the last frame of the first shot is another picture"
cmp -s m/m_0085.png first.png || fail "the first frame of the second shot is another picture"
! cmp -s s/s_0001.png first.png || fail "of=Scene looks as the shot does"
if command -v ffmpeg >/dev/null; then
    said="$(do_it film --do "$small; run render.film path=~/f.mp4 start=71 end=76 device=CPU; run render.told")"
    has "f.mp4 with 6 frames"
fi
echo "ok: a film is rendered shot by shot"

# The whole film, of which each shot is kept: after a change only that one is made again, and what was stopped goes on. Its pictures are
# those that a folder of numbered ones gets, whose names say what is in them.
if command -v ffmpeg >/dev/null; then
    tiny="wait 1; run render.set width=64 height=36 samples=1 bounces=1 noise=0; run shot.set name=\"The garden\" end=10; run shot.set name=\"The flower\" end=79; run shot.set name=\"Oh!\" end=127; run shot.set name=\"In the hive\" end=163"
    whole="run render.film path=~/w.mp4 device=CPU replace=true; run render.told"
    said="$(BEE_FFMPEG=/bin/false do_it film --do "$tiny; $whole; run render.film path=~/n.png start=1 end=10 device=CPU")"
    has "The film wasn't finished: The garden: "; [[ ! -e w.mp4 ]] || fail "half a film is left"
    is "pictures that are named by what is in them" "$(cat w.parts/*.png | wc -c) $(sha256sum w.parts/*.png | cut -c1-64 | sort -u | sha256sum)" "$(sha256sum n/*.png | sort -u -k1,1 | cut -c67- | xargs cat | wc -c) $(sha256sum n/*.png | cut -c1-64 | sort -u | sha256sum)"
    said="$(do_it film --do "$tiny; run render.film path=~/w.mp4 device=CPU; run render.told; dump; run render.film path=~/x.mkv device=CPU; run render.told; key Escape; key ctrl+s; type ~/whole; key Enter")"
    has "w.mp4 with 31 frames"; hasnt "w.mp4 with 31 frames;"; has 'fact "The garden" done'; has "x.mkv with 31 frames"
    is "its frames, and as long as they last" "$(ffprobe -v error -count_frames -select_streams v -show_entries stream=nb_read_frames,duration -of csv=p=0 w.mp4)" "1.291667,31"
    is "one time after another" "$(ffprobe -v error -select_streams v -show_entries packet=pts -of csv=p=0 w.mp4 | tr -d , | sort -n | awk 'NR > 1 { print $1 - p } { p = $1 }' | sort -u | wc -l)" 1
    is "what is left there" "$(ls w.parts | sed 's/.*\.//' | sort | uniq -c | xargs)" "1 lock 4 mp4"
    printf mine >w.parts/notes.png
    said="$(do_it whole.bee --do "$whole; run render.set samples=500; run render.film path=~/x.mkv device=CPU background=true; run render.stop; key Escape; key ctrl+z; run shot.go name=\"The flower\"; run shot.set who=Mo; $whole; dump; run render.film path=~/w.mp4 replace=true fresh=true device=CPU; run render.told")"
    has "no shot looks otherwise than before"; has "3 of 4 shots were there already"; has 'fact "The garden" as before'; has 'fact "The flower" done'
    [[ "$(tail -1 <<<"$said")" == *"w.mp4 with 31 frames" ]] || fail "fresh: $said"
    is "files that aren't ours" "$(cat w.parts/notes.png)" mine
    # Another window is at it.
    ( exec 9>w.parts/lock; flock 9; do_it whole.bee --do "$whole" ) >held; said="$(cat held)"; has "another window is making the same film"
    # Stopped in the middle, by an end of all of it.
    timeout -s KILL 6 "$model" whole.bee --do "run render.set samples=600 width=128 height=72; run render.film path=~/k.mp4 device=CPU" >/dev/null 2>&1 || true
    n="$(ls k.parts/*.png | wc -l)"; ((n > 0)) || fail "nothing of it was kept"
    said="$(do_it whole.bee --do "run render.set samples=600 width=128 height=72; run render.film path=~/k.mp4 device=CPU background=true; run app.ai_wait seconds=2; dump; run render.stop; run app.ai_wait seconds=1; run render.told")"
    has "To make it again goes on from there"; (($(ls k.parts/*.png | wc -l) >= n)) || fail "pictures have gone"
    echo "ok: a whole film goes on where it was stopped, and only shots that changed are made again"
fi
echo "ok: test_film"
