#!/usr/bin/env bash
# Tries the library of sets and props in BeeModel by scripts, without a window: their pictures, where they go, the user's own, and the assistant.
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
export BEE_SETS="$HOME/sets" BEE_PROPS="$HOME/props"
do_it() { timeout 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# How many colours a part of a picture has.
colours() { python3 -I - "$1" "$2" "$3" "$4" "$5" <<'PY'
import sys
name, x, y, w, h = sys.argv[1], *map(int, sys.argv[2:])
data = open(name, "rb").read()
head = data.split(b"\n", 3)[:3]
wide, start = int(head[1].split()[0]), sum(len(l) + 1 for l in head)
print(len({data[start + ((y + j) * wide + x + i) * 3:][:3] for j in range(0, h, 3) for i in range(0, w, 3)}))
PY
}

said="$(do_it --size 1500x900 --do "run app.layout kind=Sets; bench 8; dump; shot sets.ppm; click Street; click Called; type Elm Street; key Enter; click Add to the film; run scene.list; dump; run app.areas")"
for n in Characters Props Kitchen "Living room" Street Forest; do has "choice \"$n\" false"; done
has 'choice "Sets" true'; has '"Elm Street Bench" at='; has 'folder="Elm Street"'; has 'button "Save Elm Street"'; has "area 12 Library"
(( $(colours sets.ppm 12 104 220 130) > 100 )) || fail "the kitchen has no picture"
echo "ok: the library shows its sets, and adds one under a name"

said="$(do_it --size 1500x900 --do "run set.add like=Kitchen; run app.layout kind=Props; bench 30; shot props.ppm; dump; click Find a prop; type tea; key Enter; dump; click Teapot; run select.object name=\"Kitchen Table\"; click Put it on Kitchen Table; click Put it beside Teapot; click Add to the film; run scene.list")"
has '"Teapot" at='; has '"Teapot 2" at='; has '"Teapot 3" at='
(( $(grep -c '"Teapot.*folder="Kitchen"' <<<"$said") == 3 )) || fail "they aren't in the set: $said"
(( $(colours props.ppm 108 150 80 74) > 30 )) || fail "the chair has no picture"
echo "ok: a prop is found by a word, and goes on, beside and into what is there"

said="$(do_it --size 1500x900 --do 'run set.add like=Kitchen name=Galley; run prop.add like=Cake on="Galley Table"; run prop.save name=Gateau about="with cherries"; run app.layout kind=Sets; click Save Galley; dump; bench 2')"
has 'button "Save Galley again"'; has 'choice "Galley" false'
[[ -s sets/Galley.bee && -s props/Gateau.bee ]] || fail "no files: $(ls -R "$HOME")"
echo "nothing" >props/Bad.bee
said="$(do_it --size 1500x900 --do 'run set.add like=Galley name=Mess; run prop.add like=Gateau on="Mess Table"; run scene.list; run prop.list; run app.layout kind=Props; bench 2; dump; click Gateau; click Take out of the library; dump; bench 2')"
has '"Mess Table" at='; has '"Cake" at='; has '"Gateau" at='; has '"Gateau": with cherries'; has 'choice "Gateau"'; hasnt '"Bad"'
[[ -s "props/taken out/Gateau.bee" && ! -e props/Gateau.bee ]] || fail "it is there still: $(ls -R props)"
echo "ok: a set and a prop are kept as files, come into another film, and are taken out"

said="$(do_it --size 1500x900 --do 'run film.cast name=Garden kind=Set empty=true; run app.tab name=Film; wait 1; reveal Choose a set for Garden; click Choose a set for Garden; click Forest; dump; click Add to the film; run scene.list; run character.add like=Pip in=Garden; dump')"
has 'field "Called" Garden'; has '"Garden Campfire" at='; (( $(grep -c 'button "Choose a set for Garden"' <<<"$said") == 1 )) || fail "Garden is still to be made: $said"
echo "ok: a set that the script only named is chosen from the library"

export XDG_RUNTIME_DIR="$HOME/run" BEEMODEL_CLAUDE="$root/tools/fake_claude.py" FAKE_LOG="$HOME/log" FAKE_SCRIPT="$HOME/orders"
mkdir -m 700 "$XDG_RUNTIME_DIR"; touch "$FAKE_LOG"
printf '%s\n' 'change {"step":"Tea","commands":[{"do":"prop.add","like":"Cup","on":"Kitchen Table","color":[0,0,1]},{"do":"prop.add","like":"Stool","beside":"Kitchen Table"}]}' 'A blue cup is on the table.' >orders
said="$(do_it --size 1500x900 --do 'run set.add like=Kitchen; run app.layout kind=Props; bench 2; click Find a prop; type cup; key Enter; click What you would like; type A blue cup on the table; key Enter; click Ask the assistant; run assistant.wait; wait 1; run scene.list; dump')"
has '"Cup" at='; has '"Stool" at='; hasnt 'button "Accept"'
grep -qF 'What the user would like' "$FAKE_LOG" || fail "the assistant isn't told of it: $(cat "$FAKE_LOG")"
echo "ok: the assistant puts there what it is asked for"

said="$(do_it sets --size 1500x900 --do 'bench 6; shot film.ppm; run shot.check all=true; run shot.list')"
has "Nothing wrong was found in 6 shots"; (( $(colours film.ppm 560 200 500 500) > 200 )) || fail "the sample shows nothing"
echo "ok: the film through three sets is as it should be"
