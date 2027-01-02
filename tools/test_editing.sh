#!/usr/bin/env bash
# Selects, moves and undoes in BeeModel, by scripts without a window: with the pointer, keys, menus, panels and commands.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { "$model" "$@" 2>&1; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# Where an object of the list is, in the N-th list that was printed.
at() { grep -F "\"$1\" at=" <<<"$said" | sed -n "${2}p" | sed 's/.* at=\([^ ]*\).*/\1/'; }
# From the front, where the scene is as flat as the screen.
front="run view.front; try view.flat; run view.all"

# The torus is in front of all others, at the left of the middle; the ground is empty in the corner.
said="$(do_it --do "$front; run select.none; dump; click Torus; dump; move 200 700; press left; release left; dump")"
[[ "$(grep -c '^choice "Torus" true' <<<"$said")" == 1 ]] || fail "a click beside everything didn't let go of the torus: $said"
said="$(do_it --do "$front; move 60 60; press left; move 500 400; move 950 780; release left; dump")"
[[ "$(grep -c '^choice .* true' <<<"$said")" == 5 ]] || fail "a box around everything didn't select all five: $said"
echo "ok: a click and a box select"

said="$(do_it --do "run scene.list; move 300 300; key G; move 380 300; key X; key 2; key Enter; run scene.list; title; key ctrl+z; run scene.list; title; key ctrl+shift+z; run scene.list")"
[[ "$(at Cube 1)" == 0.000,0.000,1.000 && "$(at Cube 2)" == 2.000,0.000,1.000 && "$(at Cube 3)" == "$(at Cube 1)" && "$(at Cube 4)" == "$(at Cube 2)" ]] || fail "G X 2 and undo: $said"
[[ "$(grep -c '\* BeeModel\|^\* Untitled' <<<"$said")" == 1 ]] || fail "undone, it is as it was saved: $said"
said="$(do_it --do "key G; move 700 300; press right; release right; run scene.list; key G; move 300 300; key Escape; run scene.list; title")"
[[ "$(at Cube 1)" == 0.000,0.000,1.000 && "$(at Cube 2)" == 0.000,0.000,1.000 ]] || fail "right click and Escape: $said"
hasnt "* Untitled"
echo "ok: keys move, undo takes it back, and Escape cancels"

# The cube stands on the ground already; lifted it comes back to it, by the key and by the menu.
said="$(do_it --do "run scene.list; run object.move by=0,0,3; key End; run scene.list; run object.move by=0,0,-7; click Object; click Put on the ground; run scene.list; key ctrl+z; run scene.list")"
[[ "$(at Cube 1)" == 0.000,0.000,1.000 && "$(at Cube 2)" == 0.000,0.000,1.000 && "$(at Cube 3)" == "$(at Cube 2)" && "$(at Cube 4)" == 0.000,0.000,-6.000 ]] || fail "End: $said"
echo "ok: End puts it on the ground"

# With the tool, a drag from anywhere moves what is selected, until it is let go: over a panel too.
said="$(do_it --do "$front; run scene.list; click Tool Move; move 300 600; press left; move 400 600; move 1100 500; release left; move 200 200; run scene.list; click Edit; dump; key Escape; key ctrl+z; run scene.list")"
[[ "$(at Cube 1)" != "$(at Cube 2)" && "$(at Cube 3)" == "$(at Cube 1)" ]] || fail "the tool Move: $said"
has 'tab "Tool Move" true'
echo "ok: a tool moves with a drag"

# In a panel: many small changes of one drag, and one step to undo.
said="$(do_it --do "drag Location X 30; run scene.list; key ctrl+z; run scene.list; click Name; key ctrl+a; type Box; key Enter; run scene.list; key ctrl+z; run scene.list")"
[[ "$(at Cube 1)" != 0.000,* && "$(at Cube 2)" == 0.000,0.000,1.000 && -n "$(at Box 1)" && -n "$(at Cube 3)" ]] || fail "the panel: $said"
said="$(do_it --do "click Modifiers tab; drag Width 60; drag Segments 10; key ctrl+z; key ctrl+z; title; dump")"
has 'number "Width" 0.200'; has 'number "Segments" 4'; hasnt "* Untitled"
echo "ok: a drag in a panel is one step"

said="$(do_it --do "$front; run object.add kind=Cone name=Tip at=0,0,9; run object.duplicate; move 300 300; press right; release right; dump; key Escape; key Delete; run scene.list; click Edit; click Undo; run scene.list; try object.move; try no.such; key ctrl+s; type ~/edited; key Enter")"
has 'item "Duplicate"'; has '"Tip.001"'; has 'object.move needs "by"'; has "no.such"
said="$(do_it edited.bee --do "run scene.list; key G; close")"
has '"Tip" at=0.000,0.000,9.000'; has '"Tip.001"'; has "closed"
echo "ok: menus and commands, and what was made is saved"

# ---- edit mode, on a cube of its own that is looked at from the front
cube="$front; run select.all; run object.delete; run object.add kind=Cube name=Box; run view.all"
faces() { grep '^"Box" at=' <<<"$said" | sed -n "${1}p" | sed 's/.* faces=\([0-9]*\).*/\1/'; }
said="$(do_it --do "$cube; key Tab; dump; key 3; run mesh.select_none; run mesh.select_facing way=0,0,1; key E; move 500 200; key 1; key Enter; run scene.list; key ctrl+z; run scene.list; key ctrl+shift+z; key Tab; dump; run scene.list")"
has 'menu "Mesh"'; has 'tab "Vertices" true'; has 'tab "Edit mode" false'
[[ "$(faces 1)" == 10 && "$(faces 2)" == 6 && "$(faces 3)" == 10 ]] || fail "extrude and undo: $said"
echo "ok: Tab starts edit mode, and E extrudes"

# A box around all chooses all. The wheel makes a bevel rounder: twelve edges, eight corners. The middle of the view is on the
# cube, so a loop cut finds an edge there.
said="$(do_it --do "$cube; key Tab; key 2; key alt+A; key alt+Z; move 60 60; press left; move 500 400; move 950 780; release left; key ctrl+B; move 1000 700; key 0; key .; key 2; key Enter; run scene.list; key ctrl+z; move 515 400; key ctrl+R; wheel -1; press left; release left; move 530 420; press right; release right; run scene.list; key X; click Delete edges; run scene.list; key ctrl+z; key M; click Merge at centre; run scene.list")"
[[ "$(faces 1)" == 26 && "$(faces 2)" == 14 && "$(faces 3)" == 2 && "$(faces 4)" == 10 ]] || fail "bevel, loop cut, delete and merge: $said"
echo "ok: bevel and loop cut, and the menus of X and M"

# What was edited is saved, and opened as it was.
said="$(do_it --do "$cube; key Tab; run mesh.level kind=Faces; run mesh.select_facing way=0,0,1; click Start Inset; move 500 200; key 0; key .; key 5; key Enter; try object.delete; key ctrl+s; type ~/mesh; key Enter; title")"
has "Tab leaves edit mode"; has "mesh.bee"
said="$(do_it mesh.bee --do "run scene.list; key Tab; run mesh.select_all; key Delete; click Delete faces; run scene.list")"
[[ "$(faces 1)" == 10 && "$(faces 2)" == 0 ]] || fail "an edited mesh in a file: $said"
echo "ok: an edited mesh is saved and opened again"
# The knife from side to side of the front: a point back with Ctrl+Z, and again. Then Escape, and a line that ends within the face.
said="$(do_it --do "$cube; key Tab; dump; move 400 380; click Start Knife; move 60 300; press left; release left; wait 1; move 500 330; press left; release left; wait 1; key ctrl+z; dump; move 950 300; press left; release left; wait 1; shot knife.ppm; key Enter; run scene.list; key ctrl+z; run scene.list; key K; move 60 300; press left; release left; move 950 300; press left; release left; key Escape; run scene.list; key K; move 505 400; press left; release left; key Enter; run scene.list")"
has 'tab "Proportional" false'
[[ "$(faces 1)" -ge 7 && "$(faces 2)" == 6 && "$(faces 3)" == 6 && "$(faces 4)" == 6 ]] || fail "the knife: $said"
grep -aq . knife.ppm || fail "no picture of the knife"
echo "ok: the knife cuts, and takes a click back"

# What is near goes along: the wheel changes how far, and O while it moves lets go. The commands say how many places there are.
sheet="$front; run select.all; run object.delete; run object.add kind=Plane name=Box; key Tab; run mesh.loop_cut edge=0 cuts=9; run mesh.loop_cut edge=0 cuts=9; key 3; run mesh.select_none; run view.top; run view.all; move 505 400; press left; release left"
said="$(do_it --do "$sheet; key O; dump; key G; key Z; key 1; shot a.ppm; wheel -1; wheel -1; wheel -1; shot b.ppm; key O; shot c.ppm; key Enter; dump")"
grep -q 'tab "Proportional" true' <<<"$said" && [[ "$(grep 'tab "Proportional"' <<<"$said" | tail -1)" == *false* ]] || fail "O doesn't turn it on and off: $said"
for p in "a b" "b c"; do read -r x y <<<"$p"; ! cmp -s "$x.ppm" "$y.ppm" || fail "proportional editing looks the same in $x and $y"; done
echo "ok: what is near goes along"

# Normals that were set by hand are saved, and given up.
said="$(do_it --do "$cube; key Tab; key 3; run mesh.select_all; run mesh.shade smooth=true; run mesh.select_facing way=0,0,1; move 1000 700; click Mesh; click Shading and sides; click Normals from faces; key Tab; run scene.list; key ctrl+s; type ~/looks; key Enter; title")"
has "normals=set-by-hand"; has "looks.bee"
said="$(do_it looks.bee --do "run scene.list; run select.object name=Box; key Tab; key 3; run mesh.select_all; click Mesh; click Shading and sides; click Automatic normals; run scene.list")"
[[ "$(grep -c 'normals=set-by-hand' <<<"$said")" == 1 ]] || fail "normals set by hand in a file: $said"
echo "ok: normals set by hand"
said="$(do_it falling --do "run app.tab name=Physics; key Right; key Right; dump; key Space; wait 2; dump; key Space; dump; key shift+Right; dump; key shift+Left; dump; run scene.list")"
has 'button "Stop"'; has 'number "Frame" 3 '; has 'number "Frame" 250 '; has 'number "Frame" 1 '
[[ "$(grep -c '^\(([a-z ]*) \)\?button "Play"' <<<"$said")" == 4 ]] || fail "Space plays and stops: $said"
said="$(do_it --size 1280x1200 --do "$front; run app.tab name=Physics; try time.play; run select.none; run select.object name=Torus; click Let it fall; title; drag Mass 40; run time.go to=30; dump; key ctrl+z; key ctrl+z; title; dump")"
has 'nothing moves yet'; has 'number "Frame" 30 '; has 'button "Let it fall"'
hasnt 'number "Mass" 1.000'
[[ "$(tail -400 <<<"$said" | grep -c '^\* Untitled')" == 1 ]] || fail "undone, it is as it was: $said"
echo "ok: what falls is played"

# An object is broken into pieces from the panel: one step to undo, and the pieces are folded in the list.
box="run select.all; run object.delete; run object.add kind=Plane name=Floor; run physics.add kind=Passive; run object.add kind=Cube name=Box at=0,0,4"
said="$(do_it --size 1300x1300 --do "run app.tab name=Physics; $box; run physics.add; click Break into pieces; dump; run time.go to=60; dump; run time.go to=1; key ctrl+z; dump")"
has 'fold "Children of Box" folded'; hasnt 'choice "Box piece'; has 'menu "Shape" Children'
[[ "$(grep -c '^fact "Parts" [0-9]*, 0 loose now' <<<"$said")" == 1 && "$(grep -c '^fact "Parts" [0-9]*, [1-9][0-9]* loose now' <<<"$said")" == 1 ]] || fail "it doesn't break when it falls: $said"
[[ "$(grep -c '^button "Break into pieces"' <<<"$said")" == 1 ]] || fail "undone, it is whole: $said"
echo "ok: an object breaks when it falls"

# A joint is made between the two that are selected, and its panel changes it.
two="$box; run physics.add; run object.add kind=Cube name=Arm at=2.5,0,4; run physics.add; run select.object name=Box; run select.object name=Arm extend=true"
said="$(do_it --size 1300x1300 --do "run app.tab name=Physics; $two; click New joint; click Hinge; dump; click Motor; dump; key ctrl+z; click Joint; click Rope; dump; click To; click The world; dump; key ctrl+z; key ctrl+z; key ctrl+z; run scene.list; run select.all; run select.object name=Box; click New joint; click Point; dump")"
has 'menu "Joint" Hinge'; has 'checkbox "Motor" true'; has 'menu "Joint" Rope'; has 'menu "To" The world'; has 'menu "Joint" Point'
[[ -n "$(at Arm 1)" && "$(grep -c '^"Hinge Box"' <<<"$said")" == 0 ]] || fail "undone, there is no joint: $said"
echo "ok: a joint is made and changed"
