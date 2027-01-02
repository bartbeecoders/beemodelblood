#!/usr/bin/env bash
# Tries the library as a whole in BeeModel by scripts, without a window: its materials, the names and words of the user's own, and what comes from
# free libraries on the net, which a program of ours stands in for.
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME
shops=""
trap 'if [[ -n "$shops" ]]; then kill "$shops" 2>/dev/null || true; fi; if [[ -n "${KEEP:-}" ]]; then cp -r "$HOME" "$KEEP"; fi; rm -rf "$HOME"' EXIT
cd "$HOME"
export BEE_PROPS="$HOME/props" BEE_MATERIALS="$HOME/materials"
do_it() { timeout 120 "$model" --size 1500x900 --do "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $(grep -v "^(out\|^menu\|^tab\|^mark\|^eye\|^spot\|^number" <<<"$said")"; }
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

said="$(do_it "run app.layout kind=Materials; bench 12; shot stuff.ppm; dump; click Find a material; type yellow metal; key Enter; dump; click Gold; run object.add kind=Cube name=Crown; click Make Crown of it; run material.list; bench 1")"
has 'choice "Materials" true'; has 'choice "Gold" false'; has 'choice "Marble" false'; hasnt 'no command'; has '"Crown" slot=1 faces=6 material="Gold"'
(( $(colours stuff.ppm 12 130 80 80) > 30 )) || fail "the first material has no picture"
echo "ok: the library shows its materials, and makes what is selected of one"

said="$(do_it 'run object.add kind=Cube name=Crown; run object.set color=0.9,0.1,0.1; run app.layout kind=Materials; bench 1; reveal Save Crown; click Save Crown; dump; reveal Name in the library; click Name in the library; key ctrl+a; type Ruby; key Enter; reveal What it is; click What it is; type Red and clear; key Enter; dump; bench 2; run library.list own=true')"
has 'choice "Crown" true'; has 'choice "Ruby" true'; has '"Ruby": Red and clear'
[[ -s materials/Ruby.bee && ! -e materials/Crown.bee ]] || fail "not under its new name: $(ls -R materials)"
said="$(do_it 'run object.add kind=Light name=Lamp; run object.add kind=Cube name=Crate; run app.layout kind=Materials; bench 2; click Ruby; click Make Crate of it; run material.list; run select.object name=Lamp; run app.layout kind=Props; bench 2; reveal Save Lamp; click Save Lamp; bench 2; dump; shot lamp.ppm')"
has 'choice "Lamp" true'; ! grep -q '^(out of view) choice "Lamp"' <<<"$said" || fail "what was saved isn't in view: $said"; has 'material="Ruby"'; [[ -s props/Lamp.bee ]] || fail "the lamp wasn't kept"
echo "ok: a material and a lamp of one's own are kept, and get a name and words"

python3 -I "$root/tools/fake_shops.py" "$HOME" & shops=$!
for _ in $(seq 100); do [[ -s port ]] && break; sleep 0.1; done
said="$(do_it 'run library.online find=sail; run library.get name=sail')"
has "a script gets nothing from the net"; [[ ! -e asked ]] || fail "it asked: $(cat asked)"
BEE_SHOPS="http://127.0.0.1:$(cat port)"; export BEE_SHOPS BEE_ONLINE="$HOME/online" BEE_AGENT="Tester/1"
said="$(do_it 'run app.layout kind=Props; click Online; bench 3; shot shop.ppm; dump; reveal Show more of 62; click Show more of 62; bench 2; reveal Find online; click Find online; key ctrl+a; type sea boats; key Enter; dump; click Sail; dump; click Get it into the library; bench 3; dump; click Add to the film; run scene.list; bench 2; shot sail.ppm; click Show it there; dump')"
has 'choice "Poly Haven" true'; has 'choice "Sail" false'; has 'choice "Slow boat" false'; has 'It is in the library as Sail'; has '"Sail" at='; has 'By Ann Other, from Poly Haven'; has 'choice "Props" true'; has 'choice "Sail" true'
(( $(colours shop.ppm 12 250 300 200) > 20 )) || fail "there are no pictures"
[[ -s props/Sail.bee ]] || fail "it isn't kept"
! grep -v 'by Tester/1$' asked || fail "it calls itself something else"
(( $(grep -c 'assets?type=models' asked) == 1 )) || fail "the list was asked for more than once"
[[ -z "$(find online -name 'part*')" ]] || fail "something is left over: $(ls online)"
echo "ok: a model of a free library is found, comes into the library, and into the film"

said="$(do_it 'run object.add kind=Cube name=Wall; run library.online from=ambientCG find=brick; bench 3; dump; click Bricks 001; click Get it into the library; bench 2; click Make what is selected of it; run library.get name="Oak floor" from="Poly Haven" kind=Materials as=Parquet; bench 2; run material.use like=Parquet; run material.list; run library.list own=true kind=Materials')"
has 'choice "ambientCG" true'; has 'by ambientCG, CC0, from https://ambientcg.com/a/Bricks001'; has '"Parquet"'; has 'Ben Other'
[[ -s "materials/Bricks 001.bee" && -s materials/Parquet.bee ]] || fail "they aren't kept: $(ls materials)"
echo "ok: materials of free libraries come with their pictures"

said="$(do_it 'run library.online from=Khronos; bench 3; click Talking Head; dump; click Get it into the library; bench 2; run prop.add like="Talking Head"; run film.credits; run library.list own=true kind=Props')"
has 'Cem Other'; has 'CC BY 4.0'; has 'A head that can talk.'
said="$(do_it 'run library.get name=slow_boat from="Poly Haven" background=true; bench 1; run library.stop; bench 2; dump')"
has 'Stopped'; [[ ! -e "props/Slow boat.bee" ]] || fail "it came all the same"
echo "ok: who made it and its licence come along, and what takes long can be stopped"

export XDG_RUNTIME_DIR="$HOME/run" BEEMODEL_CLAUDE="$root/tools/fake_claude.py" FAKE_LOG="$HOME/log" FAKE_SCRIPT="$HOME/orders"
mkdir -m 700 "$XDG_RUNTIME_DIR"; touch "$FAKE_LOG"; rm props/*.bee
printf '%s\n' 'library {"do":"find","find":"boat","online":true}' 'library {"do":"find","find":"sea","online":true,"kind":"Props"}' 'library {"do":"get","from":"Poly Haven","id":"sail","as":"Jib"}' 'library {"do":"get","from":"Poly Haven","id":"nowhere"}' 'change {"step":"Sail","commands":[{"do":"prop.add","like":"Jib"},{"do":"material.use","on":["Jib"],"like":"Cotton"},{"do":"material.save","name":"Sailcloth","about":"for boats"},{"do":"object.add","kind":"Cube","name":"Keel"},{"do":"prop.save","on":["Jib","Keel"],"name":"Small boat","about":"a sail on a keel"},{"do":"library.describe","kind":"Prop","name":"Small boat","about":"a small boat with a sail"}]}' 'There is a boat.' >orders
said="$(do_it 'run app.assistant; run library.ask text="Find a sail on the net and make a boat of it"; run assistant.wait; wait 1; dump; run library.list own=true')"
has 'Gets sail from Poly Haven'; has 'Searches the library and the net: boat'; has '"Small boat": a small boat with a sail'; has '"Sailcloth": for boats'; has '"Jib"'
log="$(cat "$FAKE_LOG")"
for w in 'From Poly Haven, kind Props' 'id \"slow_boat\": Slow boat' 'It is in the library as \"Jib\"' 'nothing called nowhere'; do grep -qF -- "$w" <<<"$log" || fail "the assistant isn't told '$w': $log"; done
[[ -s "props/Small boat.bee" && -s materials/Sailcloth.bee ]] || fail "it kept nothing: $(ls props materials)"
echo "ok: the assistant finds something on the net, uses it, and keeps what it makes"

kill "$shops"; wait "$shops" 2>/dev/null || true; shops=""
said="$(do_it 'run library.online from=Khronos; bench 2; dump; run library.online from="Poly Haven" kind=Materials; bench 2; dump; run library.online from=ambientCG find=sand; bench 2; dump; click Try again; bench 1')"
has 'choice "Talking Head"'; has 'choice "Oak floor"'; has "ambientCG can't be reached"
echo "ok: without the net there is what was listed before"
