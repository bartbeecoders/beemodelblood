#!/usr/bin/env bash
# Animates in BeeModel by scripts, without a window: keys, the Timeline, the curves, auto key, playing and saving.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
# As high as the places in the scripts below are for, with the line at the bottom of the window.
do_it() { local s=(--size 1280x824); [[ " $* " != *" --size "* ]] || s=(); timeout 120 "$model" "$@" "${s[@]}" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# The N-th list of the keys of a number, as in `keys "Location X" 2`; and where an object is in the N-th list of all.
keys() { grep -E "^[A-Za-z]+: $1 " <<<"$said" | sed -n "${2}p" | sed "s/^[A-Za-z]*: $1 //"; }
at() { grep -F "\"$1\" at=" <<<"$said" | sed -n "${2}p" | sed 's/.* at=\([^ ]*\).*/\1/'; }
is() { [[ "$2" == "$3" ]] || fail "$1: '$2' and not '$3' in: $said"; }
# Below the view, with frame F at 180 + (F - 1) * 9.99: 21 is at 380 and 26 at 430. The first line of keys is at 612, and each 20 high.
begin="run app.layout kind=Animation; run time.set end=76; run app.time_fit; run select.object name=Cube"

# I, then another frame, a move, and I again; between the two it is on its way.
said="$(do_it --do "$begin; move 480 250; key I; move 300 591; press left; move 380 591; release left; move 480 250; key G; move 560 250; key X; key 2; key Enter; key I; run key.list; run time.go to=11; run scene.list; run time.go to=60; run scene.list; key Down; dump; key Down; dump; key ctrl+z; run key.list; title")"
is "two keys" "$(keys "Location X" 1)" "1:0, 21:2"
is "halfway" "$(at Cube 1)" 1.000,0.000,1.000
is "after the last key" "$(at Cube 2)" 2.000,0.000,1.000
is "Down goes from key to key" "$(grep '^number "Frame"' <<<"$said" | cut -d' ' -f3 | tr '\n' ' ')" "21.000 1.000 "
is "undone" "$(keys "Location X" 2)" "1:0"
has 'choice "Keys of Location X"'
echo "ok: keys are made in the view, and it moves between them"

# What has keys and is moved without another key says so, and with auto key gets one.
said="$(do_it --do "$begin; key I; run time.go to=21; run object.move by=0,3,0; run time.go to=22; run scene.list; run time.go to=21; click Auto key; drag Location Y 50; run key.list; dump; run time.go to=1; click Key of Location; run key.list; click Key of Location; run key.list")"
has "Location of Cube has keys: I keeps this, or it is gone at the next frame"
is "gone again" "$(at Cube 1)" 0.000,0.000,1.000
[[ "$(keys "Location Y" 1)" == 1:0,\ 21:* && "$(keys "Rotation Z" 1)" == "1:20" ]] || fail "auto key from a panel: $said"
[[ "$(keys "Location Y" 2)" == 21:* && "$(keys "Location Y" 3)" == 1:*,\ 21:* ]] || fail "the mark behind a value: $said"
echo "ok: auto key, and the marks in Properties"

# In the Timeline: a drag of a key, a box, and G, S and Shift+D with a click; Escape leaves all as it was.
two="$begin; key I; run time.go to=21; run object.move by=2,0,0; run key.insert"
said="$(do_it --do "$two; wait 1; move 380 612; press left; move 430 612; release left; run key.list; move 170 606; press left; move 300 790; release left; run key.list; key S; move 500 700; key Escape; run key.list; key G; move 540 700; key Enter; run key.list; key shift+D; move 640 700; press left; release left; run key.list; key X; run key.list; key ctrl+z; key ctrl+z; key ctrl+z; key ctrl+z; run key.list")"
is "dragged" "$(keys "Location X" 1)" "1:0, 26:2 selected"
is "a box" "$(keys "Location X" 2)" "1:0 selected, 26:2"
is "Escape" "$(keys "Location X" 3)" "1:0 selected, 26:2"
is "G" "$(keys "Location X" 4)" "5:0 selected, 26:2"
is "Shift+D" "$(keys "Location X" 5)" "5:0, 15:0 selected, 26:2"
is "X" "$(keys "Location X" 6)" "5:0, 26:2"
is "each was one step" "$(keys "Location X" 7)" "1:0, 26:2 selected"
is "and the object itself is there" "$(keys "Scale Z" 7)" "1:1, 26:1 selected"
echo "ok: keys are dragged, copied and deleted in the Timeline"

# The menus, and what comes before the first key and after the last.
said="$(do_it --do "$two; move 500 700; key A; key T; click Linear; run key.list; key shift+E; click Mirror; run time.go to=31; run scene.list; run time.go to=41; run scene.list; press right; release right; click Select none; key T; dump; click Animation; dump")"
is "evenly" "$(keys "Location X" 1)" "1:0 evenly selected, 21:2 evenly selected"
is "to and fro" "$(at Cube 1) $(at Cube 2)" "1.000,0.000,1.000 0.000,0.000,1.000"
hasnt 'item "Bezier"'; has 'item "Show the Timeline"'
echo "ok: how it goes on between keys and beyond them"

# The curves. Of Location X alone 1 m is 77 points high, and its middle is at 701.
said="$(do_it --do "$two; move 500 700; key ctrl+Tab; run app.areas; click Keys of Location X; move 380 624; press left; move 430 662; release left; run key.list; key ctrl+z; run key.list; move 247 778; press left; move 247 700; run time.go to=1; release left; run key.list")"
has "area 7 Curves"
is "a key of a curve" "$(keys "Location X" 1)" "1:0, 26:1.506 selected"
is "only that curve" "$(keys "Location Y" 1)" "1:0, 21:0"
is "one step" "$(keys "Location X" 2)" "1:0, 21:2 selected"
said="$(do_it --do "$two; run time.go to=11; move 500 700; key ctrl+Tab; click Keys of Location X; move 180 778; press left; release left; run scene.list; move 247 778; press left; move 247 700; release left; run scene.list; run key.list; key ctrl+z; run scene.list; move 500 701; key G; move 520 640; key Y; key Enter; run key.list; key Escape")"
is "before a handle is dragged" "$(at Cube 1)" 1.000,0.000,1.000
[[ "$(at Cube 2)" == 1.3*,0.000,1.000 ]] || fail "a handle bends the curve: $said"
is "undone" "$(at Cube 3)" 1.000,0.000,1.000
[[ "$(keys "Location X" 2)" == "1:0.79"*" selected, 21:2" ]] || fail "G and Y in the curves: $said"
echo "ok: keys and handles are dragged in the curves, and the view follows"

# Playing goes round, and a save keeps the keys, the frame and the film.
said="$(do_it --do "$two; run time.set end=30 rate=60; run time.play; wait 1; dump; run time.play; run time.go to=13; run app.time_fit; key ctrl+s; type ~/moves; key Enter")"
[[ "$(grep '^number "Frame"' <<<"$said" | cut -d' ' -f3)" != 21.000 ]] || fail "it doesn't play: $said"
said="$(do_it moves.bee --do "run key.list; run scene.list; title")"
has "frame 13 of 1 to 30, 60 in a second"; hasnt "* moves"
is "saved" "$(keys "Location X" 1)" "1:0, 21:2"
echo "ok: it plays, and is saved"

# The sample: what has keys pushes what falls. Its layout is only lent.
said="$(do_it moving --layout "$HOME/desk" --do "run time.go to=1; run app.areas; close")"
has "area 7 Timeline"
said="$(do_it --layout "$HOME/desk" --do "run app.areas")"
hasnt "Timeline"
do_it moving --do "run select.none; run time.go to=1; shot a.ppm; run time.go to=60; shot b.ppm; run time.go to=1; shot c.ppm" >/dev/null
cmp -s a.ppm c.ppm || fail "the first frame isn't the same again"
! cmp -s a.ppm b.ppm || fail "nothing moves in the sample"
echo "ok: the sample moves"
