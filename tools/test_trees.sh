#!/usr/bin/env bash
# Tries trees, bushes and ivy by scripts, without a window: commands, the library, the menu, the modifiers, files, the wind in the view and in a picture.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 170 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
# Two pictures of the view, without the bar at the top, are the same.
same() { cmp -s <(tail -c +300000 "$1") <(tail -c +300000 "$2"); }
empty="run select.all; run object.delete"

# Commands, and what they refuse.
said="$(do_it --do "$empty; run tree.add kind=Oak height=6 seed=3; run tree.add kind=Hazel look=Leaves beside=Oak; run prop.add like=\"Flower pot\" at=8,0,0; run tree.add kind=Fern on=\"Flower pot\"; run tree.list; run scene.list")"
has 'Oak is in the scene, at 0,0,0: 6 m high'; has 'beside Oak'; has 'Fern is on Flower pot'
has 'name="Oak" kind=Oak look=Round height=6 seed=3 leaves=1'; has 'kind=Hazel look=Leaves'; has 'parent="Flower pot"'
said="$(do_it --do 'run tree.add kind=Ivy')"; has 'say on='
said="$(do_it --do 'run tree.set name=Cube height=2')"; has 'is no tree'

# The library: the look, another one, and the one that was seen comes into the film. The modifiers change it.
said="$(do_it --size 1500x950 --do 'run app.layout kind=Props; bench 2; click Find a prop; type cherry; key Enter; bench 2; click Cherry tree; wait 1; click Look; wait 1; click Leaves; wait 1; click Another one like it; wait 1; click Add to the film; wait 1; run tree.list')"
has 'name="Cherry tree" kind=Cherry look=Leaves height=4.5 seed=2'
said="$(do_it --size 1280x1000 --do 'run tree.add kind=Birch; run app.tab name=Modifiers; wait 1; dump; click Another one like it; wait 1; click Look; wait 1; click Leaves; wait 1; run tree.list; key ctrl+z; key ctrl+z; run tree.list; key ctrl+s; type ~/birch; key Enter; wait 1')"
has 'number "Height" 7.000'; has 'kind=Birch look=Leaves height=7 seed=2'; [ "$(grep -c 'kind=Birch look=Round height=7 seed=1' <<<"$said")" = 1 ] || fail "undo: $said"
! grep -q 'Grows on' <<<"$said" || fail "only ivy grows on something: $said"
said="$(do_it birch.bee --do 'run tree.list')"; has 'name="Birch" kind=Birch look=Round height=7 seed=1'
[ "$(stat -c %s birch.bee)" -lt 200000 ] || fail "a tree is kept as its numbers alone, and the file has $(stat -c %s birch.bee) bytes"

# The menu, with ivy on what is selected.
said="$(do_it --size 1280x1100 --do 'wait 1; click Cube; wait 1; click Add; wait 1; click Tree or bush…; wait 1; click Ivy on Cube; wait 1; run app.tab name=Modifiers; wait 1; dump; run tree.list')"
has 'menu "Grows on" Cube'; has 'name="Ivy" kind=Ivy'

# In the wind a frame shows the same by playing and by itself, and another one than without wind. The foot stays.
trees="$empty; run tree.add kind=Birch height=5 at=-2,0,0; run tree.add kind=Cherry look=Leaves at=3,0,0; run select.none; run view.all"
wind="run field.add kind=Wind strength=8 direction=1,0.2,0; run object.set name=Wind visible=false; run select.none"
said="$(do_it --size 900x600 --do "$trees; $wind; run time.go to=40; bench 1; shot a.ppm; run time.go to=41; bench 1; run time.go to=70; bench 1; shot b.ppm; run time.go to=40; bench 1; shot c.ppm" & do_it --size 900x600 --do "$trees; $wind; run object.set name=Wind visible=true; run field.set name=Wind strength=0; run object.set name=Wind visible=false; run select.none; run time.go to=40; bench 1; shot d.ppm"; wait)"
same a.ppm c.ppm || fail "a frame isn't the same the second time"
! same a.ppm b.ppm || fail "nothing sways"; ! same a.ppm d.ppm || fail "the wind does nothing"

# A film of it, and the sample.
said="$(do_it trees --do "run shot.list; run render.set width=320 height=180 samples=4; run render.film path=$HOME/wall.png start=300 end=301 device=CPU quality=Draft; run render.told")"
has 'A hundred trees'; [ -s wall/wall_0300.png ] && [ -s wall/wall_0301.png ] || fail "no film: $said"
echo "trees: ok"
