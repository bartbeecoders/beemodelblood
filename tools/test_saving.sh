#!/usr/bin/env bash
# Opens and saves files in BeeModel, by scripts without a window: what is saved comes back, the file before it is kept,
# nothing is lost without a question, what isn't ours isn't written over, and a crash leaves a copy. In a folder of its own.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { echo "FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"; mkdir -p Models/old
do_it() { "$model" "$@" 2>&1; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
line() { grep -qxF -- "$1" <<<"$said" || fail "no line '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }

said="$(do_it --do "title; click Show Torus; click Torus; click Modifiers tab; click Add modifier; click Mirror; click File; click Save as…; type ~/Models/first; key Enter; title; close")"
has "Untitled - BeeModel"; has "first.bee - BeeModel"; line "closed"
said="$(cd Models; do_it first.bee --do "title; click Modifiers tab; dump")"
has "first.bee - BeeModel"; has 'eye "Show Torus" false'; has 'choice "Torus" true'; has 'eye "Use Mirror" true'
echo "ok: a saved scene comes back"

cp Models/first.bee was
said="$(do_it Models/first.bee --do "click Show Cube; title; key ctrl+s; title; close; key ctrl+s; close")"
has "* first.bee - BeeModel"; hasnt "not closed"
cmp -s was Models/first.bee1 && fail "a second save left the older one" || true
said="$(do_it Models/first.bee1 --do "dump")"; has 'item "Go on"'; has 'eye "Show Cube" false'
cp Models/first.bee was
do_it Models/first.bee --do "click Show Cone; key ctrl+s" >/dev/null
cmp -s was Models/first.bee1 || fail "the file before wasn't kept"
echo "ok: the file before is kept"

said="$(do_it Models/first.bee --do "click Show Cone; close; click Go back; title; key ctrl+n; click Don't save; title; click Show Cone; close; click Save them; type ~/second; key Enter; title")"
has "not closed"; has "* first.bee - BeeModel"; line "Untitled - BeeModel"; line "second.bee - BeeModel"
[[ -s second.bee ]] || fail "it wasn't saved before the end"
echo "ok: it asks before changes are lost"

cp second.bee Models/old/"boat 2.bee"; cp second.bee Models/old/"boat 10.bee"
said="$(do_it --preferences "$HOME/likes" --do "key ctrl+o; type ~/Models/; key Enter; click Favourite; type boa; dump; key Down; key Enter; title")"
has 'choice "boat 2.bee" true'; has "boat 10.bee - BeeModel"
grep -q "^recent $HOME/Models/old/boat 10.bee" likes || fail "it wasn't kept as used lately"
said="$(do_it --preferences "$HOME/likes" --do "key ctrl+o; dump")"; has 'choice "Models" false'; has 'choice "boat 10.bee" false [8 '
echo "ok: search, favourites and files used lately"

printf 'hello' >Models/text.bee; printf 'BEEM\1\0\0\0more' >Models/zig.bee; printf 'BEEM\4\0\0\0more' >Models/newer.bee; head -c 9000 second.bee >Models/cut.bee
sums="$(md5sum Models/{text,zig,newer,cut}.bee)"
for one in "text it isn't a BeeModel file" "newer a newer BeeModel made it" "cut it is damaged"; do
    said="$(do_it --do "key ctrl+o; type ~/Models/${one%% *}.bee; key Enter; dump; key Escape; key Escape; title")"
    has "can't be opened: ${one#* }"; has "Untitled - BeeModel"
done
for one in "text isn't a BeeModel scene" "newer a newer BeeModel made" "zig is the old BeeModel's"; do
    said="$(do_it --do "key ctrl+s; type ~/Models/${one%% *}.bee; key Enter; click Replace it; dump")"
    has "wasn't saved: "; has "${one#* }"
done
[[ "$sums" == "$(md5sum Models/{text,zig,newer,cut}.bee)" ]] || fail "a file that isn't ours was changed"
echo "ok: what isn't ours stays as it is"

# The picture stands in for another program that writes the file meanwhile.
said="$(do_it second.bee --do "click Show Cone; shot second.bee; key ctrl+s; dump; click Write this scene there; dump; title")"
has 'item "Write this scene there"'; has "* second.bee - BeeModel"
[[ "$(head -c 2 second.bee)" == P6 ]] || fail "it wrote over another program's file"
echo "ok: a file that another program changed isn't written over"

# A script leaves copies only where it is told to.
[[ ! -e .local ]] || fail "a script left copies in the user's folder"
export BEE_COPIES="$HOME/copies"
count() { ls copies | grep -c "$1" || true; }
# Runs a script that never ends by itself, waits until there is a copy, and kills it so that it can do nothing more.
crash() {
    local n; n="$(ls copies 2>/dev/null | grep -c 'copy$' || true)"
    "$model" "$@" >/dev/null 2>&1 & local pid=$!
    for _ in $(seq 200); do [[ "$(ls copies 2>/dev/null | grep -c 'copy$' || true)" -gt "$n" ]] && break; sleep 0.05; done
    kill -9 $pid 2>/dev/null || fail "it ended before it was killed"
    wait $pid 2>/dev/null || true
    [[ "$(count 'copy$')" -gt "$n" ]] || fail "there was no copy"
}
rm -rf Models/old; cp Models/first.bee kept.bee; cp kept.bee kept.bee1; sums="$(md5sum kept.bee kept.bee1)"; times="$(stat -c '%n %i %y' kept.bee kept.bee1)"
same() { [[ "$sums" == "$(md5sum kept.bee kept.bee1)" && "$times" == "$(stat -c '%n %i %y' kept.bee kept.bee1)" ]] || fail "$1 changed the user's file or the one before it"; }
crash kept.bee --do "run object.add kind=Torus; title; bench 100000"
same "copying"
[[ "$(stat -c %a copies/*.copy)" == 600 ]] || fail "others can read the copy"
echo "ok: a crash leaves a copy, and the user's files as they were"
said="$(do_it --do "dump; click Bring back kept.bee; title; dump; key ctrl+s; dump")"
has 'item "Bring back kept.bee" just now'; has "* Untitled - BeeModel"; has 'choice "Torus.001" '; has 'field "File name" kept.bee'
same "bringing it back"
[[ "$(count 'copy$')" == 1 ]] || fail "what was brought back and not saved is gone, or there twice"
echo "ok: it is offered and brought back, and stays until it is saved"
said="$(do_it --do "key Escape; click File; click Recover…; click Bring back kept.bee; key ctrl+s; key Enter; dump; click Replace it; title; close")"
has 'item "Replace it"'; has "kept.bee - BeeModel"; line closed
[[ -z "$(ls copies)" ]] || fail "something was left after it was saved: $(ls copies)"
cmp -s kept.bee Models/first.bee && fail "it wasn't saved" || true
cmp -s kept.bee1 Models/first.bee || fail "the one before wasn't kept"
echo "ok: once saved, the copy goes"
said="$(do_it --do "click File; click Recover…; dump; click Show Cone; wait 40; close; click Don't save")"; hasnt "Bring back"
[[ -z "$(ls copies)" ]] || fail "what the user gave up was copied"
do_it kept.bee --do "click Show Cone; wait 40; key ctrl+z; wait 40; bench 1; close" >/dev/null
[[ -z "$(ls copies)" ]] || fail "undone changes left a copy"
crash --do "click Show Cone; bench 100000"; crash kept.bee --do "key Escape; click Show Cone; bench 100000"
said="$(do_it --do "click Delete the copies; dump; click Keep; click File; click Recover…; dump; click Delete the copies; click Delete; dump; close")"
has "Bring back Untitled"; line closed
[[ -z "$(ls copies)" ]] || fail "deleted copies are still there"
echo "ok: nothing is left of what was given up, undone or deleted"
printf x >blocked; said="$(BEE_COPIES="$HOME/blocked/x" do_it --do "click Show Cone; title; close; click Don't save")"; line "* Untitled - BeeModel"
crash --do "click Show Cone; bench 100000"; printf 'BEEMbroken' >"$(ls -d copies/*.copy)"
said="$(do_it --do "click Bring back Untitled; title")"; line "Untitled - BeeModel"; [[ "$(count 'copy$')" == 1 ]] || fail "a copy that can't be read was thrown away"
echo "ok: a folder that can't be written, and a copy that can't be read"
