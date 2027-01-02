#!/usr/bin/env bash
# Tries poses, and the face shapes of GLB files, in BeeModel by scripts, without a window.
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"; model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"; export BEE_POSES="$HOME/poses"
do_it() { timeout 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
empty='run select.all; run object.delete; '

said="$(do_it poses --size 1500x1500 --do 'run action.list who=Nib; run time.go to=35; shot a.ppm; run time.go to=41; shot b.ppm; run select.object name=Skin; run app.tab name=Object; wait 1; click What they mean; wait 1; dump')"
has 'act=Pose'; has 'Hero'; has 'mirror=true'; has 'slider "jawOpen" 0.00'; has 'menu "means" Open'
! cmp -s a.ppm b.ppm || fail "nobody moves"
echo "ok: the sample has poses as actions, and a head whose shapes mean something"

# A pose of one's own stays in the library when the program is opened again.
said="$(do_it --do "$empty run character.add like=Mika; run pose.paste who=Mika name=Hero; run pose.save name=Goal who=Mika; run pose.list")"
has 'Goal'; has 'Cheering'
said="$(do_it --size 1500x900 --do "$empty run character.add like=Nib; run pose.paste who=Nib name=Goal mirror=true; run pose.list")"
has 'Goal'; hasnt 'no pose'
said="$(do_it --do "run pose.forget name=Goal; run pose.list")"
has 'Cheering'
said="$(do_it --do "run pose.list")"; hasnt '"Goal"'
echo "ok: poses of one's own are kept between films, until they are taken out"

# Out as GLB and back, by the command line and by hand.
said="$(do_it --do "$empty run character.add like=Mika; run file.export path=mika.glb")"
said="$(do_it --do "$empty run file.import path=mika.glb; bench 2; run shape.list on=Mika; run face.set who=Mika mood=Laugh; run face.list")"
has 'name="BlinkLeft"'; has 'means="Blink left"'; hasnt 'no character'
echo "ok: Mika comes back from a GLB file with the same face"

cp "$root/BeeModel/gltf/samples/arkit_head.glb" ada.glb
said="$(do_it --size 700x700 --do "$empty run file.import path=ada.glb; bench 2; run action.add who=ada act=Say start=5 end=60 words=\"Banana, papa\"; run select.none; run app.fill; run view.bones; run view.front; run view.all; $(for f in 1 12 20 28 36 75; do echo "run time.go to=$f; shot s$f.ppm;"; done) wait 0")"
n=$(md5sum s*.ppm | cut -c1-32 | sort -u | wc -l)
(( n >= 4 )) || fail "the mouth doesn't move: $n pictures differ; $said"
echo "ok: a head with the shapes of ARKit says a line"
