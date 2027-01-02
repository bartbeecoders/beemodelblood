#!/usr/bin/env bash
# Divides the window of BeeModel into areas, looks at a scene from several sides, and sorts objects in the Outliner: with the
# pointer, keys, menus and commands, by scripts without a window.
#
#   tools/test_areas.sh [KEEP]    KEEP: a folder for pictures of the window, to look at
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
samples="$PWD/BeeModel/step/samples"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp"; unset XDG_CONFIG_HOME
cd "$tmp"
do_it() { timeout 60 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# What the Nth list of objects says about one, or the Nth word about the areas.
line() { grep "^\"$1\" at=" <<<"$said" | sed -n "${2}p"; }
areas() { grep -E '^(beside|below|area) ' <<<"$said" | sed -n "${1}p" | sed 's/ *$//'; }
at() { line "$1" "$2" | sed 's/.* at=\([^ ]*\).*/\1/'; }
number() { grep "^number \"$1\"" <<<"$said" | sed -n "${2}p"; }

# ---- areas
usual="below 0.36 area 2 Outliner area 3 Properties"
said="$(do_it --do "run app.areas; move 300 300; key ctrl+Space; dump; key ctrl+Space; run app.areas; click Split below; run app.areas; click Close area; run app.areas; click View; click Layout; click Four views; run app.areas; click View; click Layout; click Standard layout; wait 1; run app.areas; run app.split; run app.split; run app.split; try app.split; try app.split")"
[[ "$(areas 1)" == "beside 0.75 area 1 3D_View $usual" && "$(areas 2)" == "$(areas 1)" ]] || fail "how it begins, and filled: $said"
hasnt "nowhere"; [[ "$(grep -c '^menu "Editor 2"' <<<"$said")" == 0 ]] || fail "one fills the window, and the Outliner is there: $said"
[[ "$(areas 3)" == "beside 0.75 below 0.5 area 1 3D_View area 4 3D_View $usual" && "$(areas 4)" == *"3D_View $usual" && "$(areas 4)" != *3D_View*3D_View* ]] || fail "split and closed: $said"
[[ "$(areas 5)" == *3D_View*3D_View*3D_View*3D_View*"$usual" && "$(areas 6)" == "$(areas 1)" ]] || fail "four views and back: $said"
has "there is no room"
echo "ok: areas split, close and fill the window"

# Another editor in an area; and it is as it was the next time.
said="$(do_it --layout "$tmp/desk" --do "click Editor 2; click Properties; run app.areas; close")"
[[ "$(areas 1)" == "beside 0.75 area 1 3D_View below 0.36 area 2 Properties area 3 Properties" ]] || fail "another editor: $said"
said="$(do_it --layout "$tmp/desk" --do "run app.areas")"
[[ "$(areas 1)" == *"area 2 Properties area 3 Properties" ]] || fail "it isn't kept: $(cat desk) --- $said"
echo "ok: an area shows another editor, and that is kept"

# ---- windows of their own: another window's places begin at 20000 for the first, 40000 for the second, and so on
apart() { grep -E '^window ' <<<"$said" | sed -n "${1}p"; }
sum() { md5sum <"$1" | cut -d' ' -f1; }
said="$(do_it --do "move 1100 100; click Own window; run app.areas; shot main.ppm; shot_room 1 one.ppm; dump; close_room 1; run app.areas; try shot_room 1 gone.ppm")"
[[ "$(areas 1)" == "$usual" && "$(apart 1)" == "window 1 959 748 area 100001 3D_View | 1 beside 0.75 first 2 3 | Modeling" ]] || fail "the view in a window of its own: $said"
[[ "$(areas 2)" == "beside 0.75 area 1 3D_View $usual" && -z "$(apart 2)" && "$(head -c 15 one.ppm | tr '\n' ' ')" == "P6 959 748 255 " && ! -e gone.ppm ]] || fail "closing its window puts it back: $said"
grep -qE '^menu "Editor 100001" 3D View \[200[0-9]+ ' <<<"$said" || fail "its places: $said"
# By its menu, by dragging its head out of the window, by the menu View and by commands; and back by the button, all, and one by one.
said="$(do_it --do "click Editor 2; click Own window; wait 1; run app.areas; click Back to the main window; wait 1; run app.areas; move 1100 42; press left; move 1120 80; move 1400 200; release left; wait 1; run app.areas; click View; click In its own window; click Assistant; wait 1; run app.areas; run app.untear all=true; run app.areas; move 1100 42; press left; move 1120 80; move 600 300; release left; run app.areas; try app.untear")"
[[ "$(apart 1)" == "window 1 319 268 area 100001 Outliner | 2 below 0.36 first 3 | Modeling" && "$(areas 2)" == "beside 0.75 area 1 3D_View $usual" && "$(apart 2)" == "$(apart 1)" && "$(apart 4)" == "window 2 800 600 area 200001 Assistant | - | -" && "$(areas 5)" == "$(areas 2)" && "$(areas 6)" == "$(areas 2)" && -z "$(apart 5)" ]] || fail "torn off and put back: $said"
has "there is no other window"
# What is done in one shows in the others: a click in the view, G there, and a number in Properties.
said="$(do_it --do "run app.tear editor=\"3D View\"; run app.tear editor=Properties; wait 1; shot_room 1 b0.ppm; dump; move 20638 393; press left; release left; wait 1; dump; click Location X; key ctrl+a; type 3; key Enter; wait 1; shot_room 1 b1.ppm; run scene.list; size_room 1 500x400 2; wait 1; shot_room 1 b2.ppm; dump")"
[[ "$(sum b0.ppm)" != "$(sum b1.ppm)" && "$(head -c 15 b2.ppm | tr '\n' ' ')" == "P6 1000 800 255" ]] || fail "one window has what another does: $said"
grep -qE '^field "Name" Sphere \[400' <<<"$said" || fail "a click in the view of another window: $said"
[[ "$(line Sphere 1)" == *"at=3.000,"* ]] || fail "a number in another window: $said"
# They are split, stay with another page, come back to their own, and are there the next time; what is damaged is left out.
said="$(do_it --layout "$tmp/apart" --do "run app.tear editor=Outliner; wait 1; move 20100 150; run app.split below=true; click Page Film; run app.areas; close")"
[[ "$(areas 1)" == *"10 Film $usual" && "$(apart 1)" == "window 1 319 268 below 0.5 area 100001 Outliner area 100002 Outliner | 2 below 0.36 first 3 | Modeling" ]] || fail "split, and another page: $said"
said="$(do_it --layout "$tmp/apart" --do "wait 1; run app.areas; dump; close_room 1; run app.areas; click Page Modeling; run app.areas")"
grep -qE '^field "Find" +\[200' <<<"$said" && [[ -n "$(apart 1)" && "$(areas 3)" == "beside 0.75 area 1 3D_View $usual" ]] || fail "the windows aren't kept: $(cat apart) --- $said"
sed -i 's/^window .*/window 1 319 268 area 7 Outliner | - | -\nwindow 99 1 1 area 9900001 Outliner | - | -\nwindow 2 NaN 5 area 200001 Outliner | - | -\nwindow/' apart
said="$(do_it --layout "$tmp/apart" --do "run app.areas")"; [[ -n "$(areas 1)" && -z "$(apart 1)" ]] || fail "damaged windows: $said"
# Not more than eight; the last area of the main window stays there.
said="$(do_it --do "$(for _ in 1 2 3 4 5 6 7 8; do printf 'run app.tear editor=Script; '; done) try app.tear editor=Script; wait 1; shot_room 8 eight.ppm; run app.areas; run app.untear all=true; move 300 300; key ctrl+Space; run app.tear; run app.tear; run app.tear; run app.tear; run app.areas")"
has "there are too many windows"; [[ -s eight.ppm && "$(areas 2)" == "area "* && -n "$(apart 12)" ]] || fail "many windows: $said"
echo "ok: areas go into windows of their own and come back"

# ---- pages: each has its areas, its tab in Properties, its shading and its tool
chosen() { grep -E '^tab "Page [^"]*" true' <<<"$said" | sed -n "${1}p" | sed 's/^tab "Page \([^"]*\)".*/\1/'; }
tab_of() { grep -E "^tab \"$1\" true" <<<"$said" | wc -l; }
said="$(do_it --do "dump; click Page Film; dump; run app.areas")"
[[ "$(chosen 1)" == Modeling && "$(chosen 2)" == Film && "$(areas 1)" == *"10 Film $usual" && "$(tab_of 'Film tab')" == 1 && "$(tab_of Material)" == 2 ]] || fail "the page Film: $said"
said="$(do_it --do "click Page Sculpting; wait 1; dump")"; [[ "$(tab_of 'Tool Sculpt')" == 1 && "$(tab_of 'Brush tab')" == 1 ]] || fail "the brush for sculpting: $said"
said="$(do_it --do "click Page Painting; click Page CAD; wait 1; dump; run app.areas")"; [[ "$(tab_of 'Tool Select')" == 3 && "$(tab_of Material)" == 3 && "$(areas 1)" == *3D_View*3D_View*3D_View*"$usual" ]] || fail "the brush is over, and CAD has three views: $said"
said="$(do_it --do "click Page AI; dump; click Page Shading; dump; click Page UV; dump; click Page Animation; dump; click Page Rendering; dump")"
has 'menu "Editor 16" Assistant'; has 'menu "Editor 9" Node editor'; has 'menu "Editor 8" UV editor'; has 'menu "Editor 7" Timeline'
[[ "$(tab_of Rendered)" == 1 && "$(tab_of 'Render tab')" == 1 ]] || fail "the page Rendering: $said"
# What is changed on one stays there, the view goes along, and keys go from one to the next and round.
said="$(do_it --do "click Split below; run app.areas; key ctrl+PageDown; run app.areas; dump; key ctrl+PageUp; run app.areas; key ctrl+PageUp; dump; click Page Modeling; move 300 300; click View; click From a side; click Top; click Page Animation; dump; shot top.ppm")"
[[ "$(areas 1)" == *3D_View*3D_View* && "$(areas 2)" != *3D_View*3D_View* && "$(areas 3)" == "$(areas 1)" && "$(chosen 1)" == Sculpting && "$(chosen 2)" == AI ]] || fail "areas of its own, and keys: $said"
# One of your own; another name; gone; and all of it is there the next time.
said="$(do_it --layout "$tmp/pages" --do "click Page Film; click Add page; click Like this one; click Page Page; press right; release right; click Rename…; key ctrl+a; type My cuts; key Enter; run app.areas; dump; run app.page name=CAD; run app.page_remove; click Page UV; click Page My cuts; try app.page name=Nothing; dump; close")"
[[ "$(chosen 1)" == "My cuts" && "$(chosen 2)" == "My cuts" && "$(areas 1)" == *"10 Film"* ]] || fail "a page of one's own: $said"
has 'there is no page "Nothing"'
said="$(do_it --layout "$tmp/pages" --do "dump; click Page UV; click Add page; click CAD; dump; run app.areas")"
[[ "$(chosen 1)" == "My cuts" && "$(chosen 2)" == CAD && "$(grep -c '^tab "Page CAD"' <<<"$said")" == 1 && "$(areas 1)" == *3D_View*3D_View*3D_View* ]] || fail "pages aren't kept: $(cat pages) --- $said"
# As it came.
said="$(do_it --do "click Page Shading; click Split below; click Page Modeling; move 300 300; click Page Shading; press right; release right; click As it came; wait 1; run app.areas")"
[[ "$(grep -o 3D_View <<<"$(areas 1)" | wc -l)" == 1 && "$(areas 1)" == *Node_editor* ]] || fail "as it came: $said"
# What was kept before there were pages is the first one's; and a damaged file harms nothing.
echo "beside 0.5 area 1 3D_View area 2 Outliner " >old; printf 'pages 99\nFilm beside | Film\nown area 0 x | \n\nUV standard | UV\nown area 7 Timeline | Mine\n' >bad
said="$(do_it --layout "$tmp/old" --do "run app.areas; dump")"; [[ "$(areas 1)" == "beside 0.5 area 1 3D_View area 2 Outliner" && "$(chosen 1)" == Modeling ]] || fail "an old layout: $said"
said="$(do_it --layout "$tmp/bad" --do "dump; click Page Mine; run app.areas")"; [[ "$(chosen 1)" == Film && "$(grep -c '^tab "Page ' <<<"$said")" == 3 && "$(areas 1)" == "area 7 Timeline" ]] || fail "a damaged layout: $said"
# A sample begins on the page for it, and that isn't kept.
said="$(do_it film --layout "$tmp/sample" --do "dump; close")"; [[ "$(chosen 1)" == Film && "$(cat sample 2>/dev/null || echo standard)" == standard ]] || fail "a sample: $(cat sample) --- $said"
echo "ok: pages, with tabs at the top"

# ---- views: from above X and Y move, from the right Y and Z; and each has its shading and its axes.
said="$(do_it --do "run app.layout kind=Four; wait 1; run scene.list; move 200 200; key G; move 240 170; key Enter; run scene.list; move 700 600; key G; move 740 560; move 200 200; key Enter; run scene.list; key ctrl+z; key ctrl+z; run scene.list; move 700 600; click Wireframe; dump; shot four.ppm")"
IFS=, read -r x1 y1 z1 <<<"$(at Cube 1)"; IFS=, read -r x2 y2 z2 <<<"$(at Cube 2)"; IFS=, read -r x3 y3 z3 <<<"$(at Cube 3)"
[[ "$x1" != "$x2" && "$y1" != "$y2" && "$z1" == "$z2" ]] || fail "moved from above: $said"
[[ "$x2" == "$x3" && "$y2" != "$y3" && "$z2" != "$z3" && "$(at Cube 4)" == "$(at Cube 1)" ]] || fail "moved from the right, and undone: $said"
[[ "$(grep -c '^tab "Wireframe" true' <<<"$said")" == 1 && "$(grep -c '^tab "Material" true' <<<"$said")" == 3 ]] || fail "each view has its shading: $said"
python3 -I - four.ppm <<'P' || fail "there isn't a model in each view"
import sys
d = open(sys.argv[1], 'rb').read()[-1280 * 800 * 3:]
for x0, y0 in ((60, 120), (560, 120), (60, 500), (560, 500)):
    many = len({d[(y * 1280 + x) * 3:(y * 1280 + x) * 3 + 3] for y in range(y0, y0 + 280, 2) for x in range(x0, x0 + 380, 2)})
    assert many > 40, (x0, y0, many)
P
# What is turned with the middle button is the view under the pointer alone.
said="$(do_it --do "run app.layout kind=Four; run select.none; wait 1; shot a.ppm; move 700 200; press middle; move 760 230; release middle; move 700 200; shot b.ppm; move 200 500; click Tool Select")"
python3 -I - a.ppm b.ppm <<'P' || fail "a drag turns another view, or none"
import sys
def part(p, x0, x1, y0, y1):
    d = open(p, 'rb').read()[-1280 * 800 * 3:]
    return b''.join(d[(y * 1280 + x0) * 3:(y * 1280 + x1) * 3] for y in range(y0, y1))
a, b = sys.argv[1:]
assert part(a, 490, 950, 60, 400) != part(b, 490, 950, 60, 400)
assert part(a, 60, 470, 60, 400) == part(b, 60, 470, 60, 400) and part(a, 60, 470, 450, 790) == part(b, 60, 470, 450, 790)
P
echo "ok: four views, each with its own side and shading"

# ---- the Outliner
said="$(do_it --do "run select.object name=Cube; run select.object name=Torus extend=true; click New folder; type Shapes; key Enter; run scene.list; dump; click Open Shapes; dump; key ctrl+z; run scene.list; key ctrl+shift+z; click Folder; click Shapes; key ctrl+s; type ~/sorted; key Enter")"
[[ "$(line Cube 1)" == *'folder="Shapes"'* && "$(line Torus 1)" == *'folder="Shapes"'* && "$(line Cone 1)" != *folder=* ]] || fail "a new folder: $said"
[[ "$(grep -c '^choice "Torus"' <<<"$said")" == 1 && "$(grep -c '^choice "Shapes"' <<<"$said")" == 2 ]] || fail "it doesn't shut: $said"
said="$(do_it sorted.bee --do "run scene.list; click Show Shapes; run scene.list; click Lock Shapes; run scene.list; click Shapes; run folder.remove name=Shapes; run scene.list")"
[[ "$(line Cube 1)" == *'folder="Shapes"'* && "$(line Cube 2)" == *hidden* && "$(line Torus 2)" == *hidden* && "$(line Cone 2)" != *hidden* && "$(line Torus 3)" == *locked* && -n "$(line Cube 4)" && "$(line Cube 4)" != *folder=* ]] || fail "from the file, hidden, locked and removed: $said"
# After a folder was made, what is selected next gets one of its own beside it.
said="$(do_it sorted.bee --do "click Shapes; click Sphere; click New folder; type Ball; key Enter; click Shapes; click New folder; type Inner; key Enter; run scene.list; dump")"
[[ "$(line Sphere 1)" == *'folder="Ball"'* && "$(line Cube 1)" == *'folder="Shapes"'* ]] || fail "a second folder: $said"
[[ "$(sed -n 's/^choice "\(Shapes\|Ball\|Inner\)" [a-z]* \[\([0-9]*\) .*/\1 \2/p' <<<"$said" | sort -u | tr '\n' ';')" == "Ball 1003;Inner 1017;Shapes 1003;" ]] || fail "a folder in the one that was clicked: $said"
echo "ok: folders, their marks, undo, and saving"

# Dragged on an object it hangs on it, on a folder it goes in, and below all it comes off.
row() { sed -n "s/^choice \"$1\" [a-z]* \[\([0-9]*\) \([0-9]*\) .*/\1 \2/p" <<<"$said" | head -1; }
mid() { local x y; read -r x y <<<"$(row "$1")"; echo "$((x + 60)) $((y + 9))"; }
drop() { local x y; read -r x y <<<"$1"; echo "wait 1; move $x $y; press left; move $x $((y + 6)); move $2; release left"; }
said="$(do_it sorted.bee --do dump)"
sphere="$(mid Sphere)"; cone="$(mid Cone)"; shapes="$(mid Shapes)"
said="$(do_it sorted.bee --do "$(drop "$sphere" "$cone"); run scene.list; key ctrl+z; $(drop "$sphere" "$shapes"); run scene.list; key ctrl+z; run scene.list; $(drop "$sphere" "300 300"); run scene.list; $(drop "$cone" "$sphere"); $(drop "$(sed 's/ .*//' <<<"$cone") $(($(sed 's/.* //' <<<"$sphere") + 20))" "1060 262"); run scene.list")"
[[ "$(line Sphere 1)" == *'parent="Cone"'* && "$(line Sphere 2)" == *'folder="Shapes"'* ]] || fail "dropped on an object and a folder: $said"
[[ "$(line Sphere 3)" != *parent=* && "$(line Sphere 3)" != *folder=* && "$(line Sphere 4 | cut -d' ' -f1-5)" == "$(line Sphere 3 | cut -d' ' -f1-5)" ]] || fail "undone, and dropped in the view: $said"
[[ "$(at Cone 5)" == "$(at Cone 1)" && "$(line Cone 5)" != *parent=* ]] || fail "dropped below all: $said"
echo "ok: dragged onto objects and folders"

# Names, by two clicks; and the menu of a folder. A click that selects is a step to undo too.
two="press left; release left; press left; release left"
said="$(do_it sorted.bee --do "move $cone; $two; key ctrl+a; type Tip; key Enter; run scene.list; move $shapes; $two; key ctrl+a; type Things; key Enter; run scene.list; move $shapes; press right; release right; click Remove folder; run scene.list; key ctrl+z; key ctrl+z; key ctrl+z; key ctrl+z; key ctrl+z; run scene.list; title")"
[[ -n "$(line Tip 1)" && "$(line Cube 2)" == *'folder="Things"'* && "$(line Cube 3)" != *folder=* && -n "$(line Cone 1)" && "$(line Cube 4)" == *'folder="Shapes"'* ]] || fail "names: $said"
[[ "$(tail -1 <<<"$said")" != "* "* ]] || fail "undone, it is as it was: $said"
echo "ok: names are typed in the list"

# Near the edge of a row it goes before or after that; held over a shut folder that opens; and a list is sorted by name.
order() { grep '^choice ' <<<"$said" | sed 's/^choice "\([^"]*\)".*/\1/' | tr '\n' ' '; }
edge() { local x y; read -r x y <<<"$(row "$1")"; echo "$((x + 60)) $((y + $2))"; }
empty="1030 230"
said="$(do_it --do dump)"; [[ "$(order)" == "Cube Sphere Torus Cylinder Cone Drill " ]] || fail "how the list begins: $said"
cone="$(mid Cone)"; before="$(edge Sphere 2)"; after="$(edge Cylinder 18)"
said="$(do_it --do "$(drop "$cone" "$before"); dump; key ctrl+s; type ~/order; key Enter")"; [[ "$(order)" == "Cube Cone Sphere Torus Cylinder Drill " ]] || fail "dropped before another: $said"
said="$(do_it order.bee --do dump)"; [[ "$(order)" == "Cube Cone Sphere Torus Cylinder Drill " ]] || fail "the order isn't in the file: $said"
said="$(do_it --do "$(drop "$(mid Cube)" "$after"); wait 1; click Cone; dump; run scene.list")"; [[ "$(order)" == "Sphere Torus Cylinder Cube Cone Drill " || "$(order)" == "Cone Sphere Torus Cylinder Cube Drill " ]] || fail "dropped after another: $said"
[[ "$(line Cube 1)" != *parent=* ]] || fail "what goes beside another hangs on it: $said"
said="$(do_it --do "$(drop "$cone" "$before"); wait 1; move $empty; press right; release right; click Sort by name; dump")"; [[ "$(order)" == "Cone Cube Cylinder Drill Sphere Torus " ]] || fail "sorted by name: $said"
said="$(do_it --do "$(drop "$cone" "$before"); wait 1; key ctrl+z; dump")"; [[ "$(order)" == "Cube Sphere Torus Cylinder Cone Drill " ]] || fail "the order, undone: $said"
said="$(do_it sorted.bee --do "click Open Shapes; wait 1; dump")"; shapes="$(mid Shapes)"
said="$(do_it sorted.bee --do "click Open Shapes; wait 1; move $(mid Sphere); press left; move 1040 90; move $shapes; wait 0.3; dump; key Escape; release left")"; [[ "$(order)" != *Torus* ]] || fail "a folder opens at once: $said"
said="$(do_it sorted.bee --do "click Open Shapes; wait 1; dump")"
said="$(do_it sorted.bee --do "click Open Shapes; wait 1; move $(mid Sphere); press left; move 1040 90; move $shapes; wait 1; dump; release left; run scene.list")"; [[ "$(order)" == *Torus* && "$(line Sphere 1)" == *'folder="Shapes"'* ]] || fail "a shut folder opens under what is dragged: $said"
echo "ok: an order of one's own, by dragging, and by name"

# F2 types a name in the list, Tab goes on to the next one; several get one with numbers; and the menu deletes a folder with all in it.
said="$(do_it --do "click Torus; key F2; key ctrl+a; type Ring; key Tab; key ctrl+a; type Pipe; key shift+Tab; key ctrl+a; type Hoop; key Enter; dump")"; [[ "$(order)" == "Cube Sphere Hoop Pipe Cone Drill " ]] || fail "F2 and Tab: $said"
said="$(do_it --do "click Cube; run select.object name=Cone extend=true; key F2; type Thing; key Enter; dump; key F2; type Box; click Replace only; type Thing; key Enter; dump; key ctrl+z; key ctrl+z; dump")"
[[ "$(order)" == "Thing 1 Sphere Torus Cylinder Thing 2 Drill Box 1 Sphere Torus Cylinder Box 2 Drill Cube Sphere Torus Cylinder Cone Drill " ]] || fail "several names at once: $said"
said="$(do_it sorted.bee --do "click Shapes; key F2; key ctrl+a; type Things; key Enter; move $shapes; press right; release right; dump; click Delete with all in it; run scene.list")"; has '"Things"'
[[ -z "$(line Cube 1)" && -z "$(line Torus 1)" && -n "$(line Sphere 1)" ]] || fail "a folder, deleted with all in it: $said"
echo "ok: F2, several names at once, and a folder deleted with all in it"

# A picture of what the pointer rests on, until it goes away or one doesn't want them.
said="$(do_it --do "move 500 700; wait 1; shot none.ppm; move 1030 110; wait 0.1; bench 1; shot soon.ppm; wait 1; bench 2; shot torus.ppm; move 1030 150; wait 1; bench 2; shot cone.ppm; move 500 700; wait 1; bench 1; shot gone.ppm; move $empty; press right; release right; click Preview pictures; move 1030 110; wait 1; bench 2; shot off.ppm")"
python3 -I - none soon torus cone gone off <<'P' || fail "the pictures of what the pointer rests on: $said"
import sys
# Right of the middle and above, beside the list: nothing else changes there.
def card(n):
    d = open(n + '.ppm', 'rb').read()[-1280 * 800 * 3:]
    return b''.join(d[(y * 1280 + 720) * 3:(y * 1280 + 950) * 3] for y in range(90, 230))
none, soon, torus, cone, gone, off = map(card, sys.argv[1:])
def most(d, c): return sum(1 for i in range(0, len(d), 3) if d[i + c] > 90 and d[i + c] > d[i + 2 - c] + 60)
assert none == soon == gone == off and torus != none and cone != torus, [a == none for a in (soon, torus, cone, gone, off)]
assert most(torus, 2) > 1000 and most(cone, 0) > 1000, (most(torus, 2), most(cone, 0))
P
echo "ok: a picture of what the pointer rests on"

# The filter shows less, and Ctrl+A with the pointer there takes those alone; Shift takes a row of them.
said="$(do_it --do "click Find; type c; key Enter; dump; move 1060 200; key A; run scene.list; click ×; dump; run select.none; click Sphere; move 1030 149; press shift+left; release shift+left; run scene.list")"
[[ "$(grep -c '^choice "Torus"' <<<"$said")" == 1 ]] || fail "the filter: $said"
[[ "$(line Cube 1)" == *selected* && "$(line Cone 1)" == *selected* && "$(line Torus 1)" != *selected* ]] || fail "all of what is found: $said"
[[ "$(line Cube 2)" != *selected* && "$(line Sphere 2)" == *selected* && "$(line Torus 2)" == *selected* && "$(line Cylinder 2)" == *selected* && "$(line Cone 2)" == *selected* ]] || fail "a row of them: $said"
echo "ok: the filter, and a row of objects"

# M puts what is selected in a folder; Tidy sorts what is in none.
said="$(do_it sorted.bee --do "click Cone; move 500 700; key M; click Shapes; run scene.list")"
[[ "$(line Cone 1)" == *'folder="Shapes"'* ]] || fail "M: $said"
said="$(do_it --still --do "run scene.list; click Tidy; run scene.list; key ctrl+z; run scene.list")"
[[ "$(line Camera 1)" != *folder=* && "$(line Camera 2)" == *'folder="Cameras"'* && "$(line Lamp 2)" == *'folder="Lights"'* && "$(line Table 2)" != *folder=* && "$(line Camera 3)" == "$(line Camera 1)" ]] || fail "Tidy: $said"
# The assemblies of a STEP file.
said="$(do_it "$samples/every_kind.step" --do "run scene.list; dump")"
[[ "$(line Ring 1)" == *'folder="Round things"'* ]] || fail "an assembly is no folder: $said"
echo "ok: M, Tidy, and the assemblies of a STEP file"

# ---- Properties: a tab stays when another object is chosen, and one that a light doesn't have isn't shown for it.
said="$(do_it --do "click Material tab; dump; click Sphere; dump; click View tab; dump; click Perspective; dump")"
[[ "$(grep -c '^tab "Material tab" true' <<<"$said")" == 2 ]] || fail "the tab doesn't stay: $said"
has 'checkbox "Perspective" true'; has 'checkbox "Perspective" false'
echo "ok: Properties has tabs"
if [[ -n "${1:-}" ]]; then cp ./*.ppm "$1/"; fi
