#!/usr/bin/env bash
# Imports other programs' files in BeeModel, by scripts without a window: from the page, by a command and from the command line;
# what comes in is saved, and what can't be read changes nothing. In a folder of its own.
set -euo pipefail
cd "$(dirname "$0")/.."
samples="$PWD/BeeModel/step/samples"
model="$PWD/build/beemodel"
fail() { echo "FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"; mkdir -p "From elsewhere"
do_it() { "$model" "$@" 2>&1; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }

cat > "From elsewhere/two things.obj" <<'OBJ'
mtllib two things.mtl
o Block
v 0 0 0
v 2 0 0
v 2 1 0
v 0 1 0
v 0 0 3
usemtl red
f 1 2 3 4
usemtl blue
f 1 2 5
o Roof
usemtl blue
f 3 4 5
OBJ
printf 'newmtl red\nKd 0.8 0 0\nnewmtl blue\nKd 0 0 0.8\nmap_Kd wood.png\n' > "From elsewhere/two things.mtl"
printf 'solid flat\nfacet normal 0 0 1\nouter loop\nvertex 0 0 0\nvertex 2000 0 0\nvertex 0 0 4000\nendloop\nendfacet\nendsolid a\n' > flat.stl

# From the page: only what can be imported is there, and the choices are kept.
printf 'x' > "From elsewhere/notes.txt"
said="$(do_it --preferences "$HOME/likes" --do "click File; click Import…; type ~/From elsewhere/; key Enter; dump; click Up; click Z; type two; key Enter; dump; key Escape; run scene.list; title")"
has 'choice "two things.obj"'; hasnt notes.txt; has 'menu "Up" Usual'
# The list of what isn't taken over, here a picture, was up.
has 'item "Close"'
has '"Block" at=1.000,0.500,1.500'; has '"Roof" at='; has '"Cube"'; has '* Untitled - BeeModel'
grep -qxF "import 2 0 1 $HOME/From elsewhere" likes || fail "the choices weren't kept: $(cat likes)"
said="$(do_it --preferences "$HOME/likes" --do "click File; click Import…; dump")"
has 'choice "two things.obj"'; has 'menu "Up" Z'
echo "ok: from the page, with how it was done the last time"

said="$(do_it --do "run file.import path=flat.stl scale=0.001 up=Z; run scene.list; key ctrl+z; run scene.list; try file.import path=likes; try file.import path=flat.stl scale=0")"
[[ "$(grep -c '"flat" at=1.000,0.000,2.000' <<<"$said")" == 1 ]] || fail "by a command, and undone: $said"
has "only OBJ, STL and STEP files can be imported"; has "the scale has to be more than 0"
echo "ok: by a command, as one step to undo"

# On the command line it comes alone, with its colours, and is saved as a scene.
said="$(cd "From elsewhere"; do_it "two things.obj" --do "key Escape; run scene.list; key ctrl+s; type ~/two; key Enter; title")"
hasnt '"Cube"'; has '"Block" at=1.000,-1.500,0.500'; has "two.bee - BeeModel"
said="$(do_it two.bee --do "run scene.list; title; click File; click Import…; type ~/flat.stl; key Enter; run scene.list")"
has '"Block" at=1.000,-1.500,0.500'; has '"flat" at=1000.000,0.000,2000.000'; hasnt "* two.bee"
for w in red blue; do grep -qa "$w" two.bee || fail "the name $w isn't in the file"; done
echo "ok: from the command line, and saved"

# STEP: in metres, whatever the file is in, as fine as chosen; and parts that are there twice have one mesh.
cp "$samples/every_kind.step" "All kinds.STEP"
said="$(do_it "All kinds.STEP" --do "dump; key Escape; run scene.list; key ctrl+s; type ~/kinds; key Enter; title")"
hasnt '"Cube"'; has 'item "Close"'; has '"Ring" at=0.080,0.000,0.000'; has '"Vase é中"'; has "kinds.bee - BeeModel"
[[ "$(grep -c '"Plate.* linked=2' <<<"$said")" == 2 ]] || fail "the plates share no mesh: $said"
faces() { grep '"Ring"' <<<"$1" | sed 's/.*faces=\([0-9]*\).*/\1/'; }
said="$(do_it --preferences "$HOME/likes" --do "click File; click Import…; click Round; click Fine; type ~/All kinds.STEP; key Enter; key Escape; run scene.list")"
grep -q "^import 2 0 2 " likes || fail "how round isn't kept: $(cat likes)"
fine="$(faces "$said")"; said="$(do_it kinds.bee --do "run scene.list")"; ((fine > 2 * $(faces "$said"))) || fail "Fine isn't finer: $fine"
echo "ok: STEP, in metres and as fine as chosen"

printf 'hello' > bad.obj; printf 'hello' > bad.stp; head -c 90 /dev/zero > bad.stl
printf 'v 0 0 0\nv 9e6 0 0\nv 0 1 0\nf 1 2 3\n' > far.obj
for one in "bad.obj it isn't an OBJ file" "bad.stl it isn't an STL file" "bad.stp it isn't a STEP file" "far.obj it reaches farther than a million metres"; do
    said="$(do_it --do "click File; click Import…; type ~/${one%% *}; key Enter; dump; key Escape; key Escape; run scene.list; title")"
    has "${one%% *} can't be imported: ${one#* }"; has '"Cube"'; hasnt "* Untitled"
done
mkdir folder.obj
said="$(do_it --do "run file.import path=folder.obj; run file.import path=none.obj; title")"; hasnt "* Untitled"
# It may name files elsewhere, and gets none of them.
printf 'mtllib ../secret.mtl\nmtllib %s/secret.mtl\nv 0 0 0\nv 1 0 0\nv 0 1 0\nusemtl red\nf 1 2 3\n' "$HOME" > "From elsewhere/nosy.obj"
printf 'newmtl red\nKd 1 0 0\n' > secret.mtl
said="$(do_it "From elsewhere/nosy.obj" --do "dump")"; has 'item "Close"'
mv secret.mtl "From elsewhere/"; sed -i 's|\.\./||' "From elsewhere/nosy.obj"
said="$(do_it "From elsewhere/nosy.obj" --do "dump")"; hasnt 'item "Close"'; has '"Show nosy"'
echo "ok: what can't be read changes nothing"
