#!/usr/bin/env bash
# Tries the library of characters in BeeModel by scripts, without a window: the page with their pictures, the film's own, and the folder.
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

said="$(do_it --size 1500x900 --do "run app.layout kind=Characters; bench 12; dump; shot one.ppm; click Fern; click Called; type Holly; key Enter; dump; click Add to the film; run scene.list; run app.areas; dump")"
for n in Mika Nora Otto Oslo Miso Fern Nib Pip Bruno Juno Kiki; do has "choice \"$n\" false"; done
has 'choice "Fern" true'; has '"Holly Head" at='; has 'folder="Holly"'; has "area 12 Library"; has 'button "Save Holly"'
# The pictures are there: the first and the last are of many colours.
colours() { python3 -I - "$1" "$2" "$3" "$4" "$5" <<'PY'
import sys
name, x, y, w, h = sys.argv[1], *map(int, sys.argv[2:])
data = open(name, "rb").read()
head = data.split(b"\n", 3)[:3]
wide, start = int(head[1].split()[0]), sum(len(l) + 1 for l in head)
print(len({data[start + ((y + j) * wide + x + i) * 3:][:3] for j in range(0, h, 3) for i in range(0, w, 3)}))
PY
}
(( $(colours one.ppm 12 70 110 120) > 60 )) || fail "Mika has no picture"
echo "ok: the library shows who there is, and adds them under a name"

said="$(do_it --size 1500x900 --do 'run character.add like=Pip name=Zoe; run film.cast name=Zoe about="loves rain"; run app.layout kind=Characters; bench 10; reveal Save Zoe; click Save Zoe; dump; reveal Zoe; click Zoe; dump; reveal Save Zoe again; click Save Zoe again; bench 2')"
has 'button "Save Zoe again"'; has 'choice "Zoe" true'; has "loves rain"; has "Take out of the library"
[[ -s lib/Zoe.bee ]] || fail "no file: $(ls -R lib)"
said="$(do_it lib/Zoe.bee --do 'run scene.list')"; has '"Zoe Root" at=0.000,0.000,0.000 turn=0.000,0.000,0.000'
said="$(do_it --size 1500x900 --do 'run app.layout kind=Characters; bench 10; reveal Zoe; click Zoe; reveal Add to the film; click Add to the film; run scene.list; reveal Take out of the library; click Take out of the library; dump; run character.list; bench 2')"
has '"Zoe Head" at='; hasnt 'button "Take out of the library"'; hasnt '"Zoe": loves'; [[ -s "lib/taken out/Zoe.bee" && ! -e lib/Zoe.bee ]] || fail "it is there still: $(ls -R lib)"
echo "not a character" >lib/Bad.bee
said="$(do_it --do 'run character.list')"; hasnt Bad; has '"Mika"'
echo "ok: somebody is kept as a file, comes into another film, and is taken out"

said="$(do_it --size 1500x900 --do 'run film.cast name=Ada empty=true about="brave"; run film.cast name=Pip empty=true; run app.tab name=Film; wait 1; reveal Choose somebody for Ada; click Choose somebody for Ada; click Mika; dump; click Add to the film; run scene.list; run shot.list; dump')"
has 'field "Called" Ada'; has '"Ada Head" at='; has 'folder="Ada"'; (( $(grep -c 'button "Choose somebody for Ada"' <<<"$said") == 1 )) || fail "Ada is still to be made: $said"
said="$(do_it script --size 1500x900 --do 'run film.cast name=Pip2 empty=true; dump; reveal Choose who plays Pip2; click Choose who plays Pip2; dump; click Nora; dump')"
has 'Who plays Pip2?'; has 'field "Called" Pip2'
said="$(do_it --do 'run film.cast name=Nib empty=true; run app.tab name=Film; wait 1; reveal Choose somebody for Nib; click Choose somebody for Nib; dump')"
has 'choice "Nib" true'
echo "ok: who is still to be made is chosen from the library, on the page Film and in the script"

said="$(do_it characters --do 'run app.layout kind=Animation; run view.bones; shot a.ppm; run view.bones; shot b.ppm; run time.go to=57; shot c.ppm; run scene.list')"
for n in Mika Otto Pip; do has "\"$n Hand.R\" at="; done
! cmp -s a.ppm b.ppm && ! cmp -s b.ppm c.ppm || fail "bones, or a movement, make no difference"
echo "ok: all move alike, with bones that can be hidden"
