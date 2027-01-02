#!/usr/bin/env bash
# Tries words that stand in the scene by scripts, without a window: the menu, the panel, fonts, files, letters that fall, languages, modifiers, the cartoon look and pictures by rays.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"; plain="$PWD/BeeUi/window/c/LiberationSans-Regular.ttf"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 170 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }

# The menu, the panel, undo, and a file that keeps the words and the font.
said="$(do_it --size 1280x1100 --do 'wait 1; click Add; wait 1; click Text; wait 1; dump; click Words; key ctrl+a; type Één bij; key ctrl+Enter; wait 1; click Font; wait 1; click Balsamiq Sans; wait 1; click Aligned; wait 1; click Left; wait 1; run scene.list; key ctrl+z; key ctrl+z; wait 1; run scene.list; key ctrl+shift+z; wait 1; key ctrl+s; type ~/words; key Enter; wait 1')"
has 'menu "Font" Titan One'; has 'number "Letter height"'; has 'number "Round edges"'; has 'button "Letters apart"'
has 'words="Één bij" font="Balsamiq Sans" high=1 thick=0.25 edges=0.02 space=1 lines=1 align=Left'; has 'words="Één bij" font="Titan One"'
said="$(do_it words.bee --do 'run letters.set name=Text words="Één bij en één hommel" high=0.5; run scene.list; run scene.check')"
has 'words="Één bij en één hommel" font="Balsamiq Sans" high=0.5'
echo "ok: words come from the menu Add, the panel changes them, and a file keeps them with their font"

# A font of a file, one of this computer, and letters that the font lacks.
cp "$plain" font.ttf
echo "no font" >bad.ttf
said="$(do_it --do 'wait 1; run object.add kind=Text words=Ok; run file.font path=font.ttf; bench 2; run scene.list; run object.add kind=Text words="λ and б" name=Greek; run scene.list; run letters.set words="蜂 ok"; try letters.set words=蜂; try letters.set font="Nothing at all"; run letters.fonts with=titan')"
has 'words="Ok" font="Liberation Sans"'; has 'words="λ and б" font="Titan One"'; has 'No font here has these letters'; has 'no font here has these letters: 蜂'; has 'no font is called Nothing at all'
said="$(do_it --do 'wait 1; run object.add kind=Text words=Ok; run file.font path=bad.ttf; bench 2; run scene.list')"
has 'words="Ok" font="Titan One"'
other="$(fc-list : family style file fontformat 2>/dev/null | grep 'style=Regular' | grep -E 'fontformat=(TrueType|CFF)$' | grep -v 'Liberation Sans:\|Balsamiq\|Titan\|,\|Emoji\|Symbol' | sed 's/^[^:]*: //; s/:.*//' | sort | head -1 || true)"
if [[ -n $other ]]; then
    said="$(do_it --do "wait 1; run object.add kind=Text words=Ok font=\"$other\"; bench 2; run scene.list")"
    has "font=\"$other\""
fi
echo "ok: fonts come from a file and from this computer${other:+ ($other)}, and lend each other letters"

# Letters that fall one after the other and bounce; what somebody shaped by hand isn't lost.
fall="run select.all; run object.delete; run object.add kind=Plane name=Floor; run object.set size=30,30,1; run physics.add kind=Passive bounce=0.6; run object.add kind=Text words=Bij name=Title at=0,0,2; run letters.apart fall=true every=30 bounce=0.6"
said="$(do_it --size 700x500 --do "wait 1; $fall; run view.front; shot a.ppm; run time.go to=18; shot b.ppm; run time.go to=26; shot c.ppm; run scene.list")"
has '"Title B"'; has '"Title j"'; has 'folder="Title"'
[[ $(md5sum a.ppm b.ppm c.ppm | cut -d' ' -f1 | sort -u | wc -l) = 3 ]] || fail "nothing falls"
said="$(do_it --do 'wait 1; run object.add kind=Text words=OK name=Sign; run sculpt.stroke kind=Draw at=0,-0.1,0.5 radius=0.5 strength=1; run scene.list; try letters.set words=No; run letters.set words=Yes anew=true; run scene.list')"
has 'shaped-by-hand'; has 'anew=true'; has 'words="Yes"'
echo "ok: letters go apart, fall and bounce, and what was shaped by hand isn't lost"

# Modifiers work on them, and go on when the words change; a GLB has the letters.
said="$(do_it --do 'wait 1; run select.all; run object.delete; run object.add kind=Text words=Hi name=Sign; run modifier.add kind=Array count=3; run modifier.add kind=Mirror x=true; run letters.set words="Hi there"; run file.export path=hi.glb; bench 3; run scene.list')"
has 'words="Hi there"'
python3 -I - hi.glb <<'P' || fail "the GLB hasn't got the letters: $said"
import json, struct, sys
d = open(sys.argv[1], 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n])
a = j['accessors'][j['meshes'][0]['primitives'][0]['attributes']['POSITION']]
# Three beside each other, and as wide as the words; glTF has Y up.
sys.exit(0 if a['max'][0] - a['min'][0] > 10 and 0.9 < a['max'][1] < 1.4 else 1)
P
echo "ok: modifiers go on when the words change, and a GLB has the letters"

# The sample, in two languages; pictures by rays, and as a cartoon.
small='run render.set width=320 height=180 samples=8 noise=0'
said="$(do_it letters --do "wait 1; run shot.check all=true; $small; run shot.go name=\"The shop\"; run render.start device=CPU; run render.save path=~/en.png; run language.show name=Dutch; run scene.list; run render.start device=CPU; run render.save path=~/nl.png; run select.object name=\"Name of the shop\"; run object.set steps=2 ink=0.02; run render.start device=CPU; run render.save path=~/toon.png")"
has 'Nothing wrong'; has 'words="Verse'
for f in en nl toon; do [[ -s $f.png ]] || fail "there is no $f.png: $said"; done
[[ $(md5sum en.png nl.png toon.png | cut -d' ' -f1 | sort -u | wc -l) = 3 ]] || fail "the pictures are alike"
echo "ok: a window says it in the language of the film, by rays and with the look of a cartoon"
