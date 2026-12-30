#!/usr/bin/env bash
# Opens and saves files in BeeModel, by scripts without a window: what is saved comes back, the file before it is kept,
# nothing is lost without a question, and what isn't ours isn't written over. In a folder of its own.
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

said="$(do_it --do "title; click Show Torus; click Torus; click Add modifier; click Mirror; click File; click Save as…; type ~/Models/first; key Enter; title; close")"
has "Untitled - BeeModel"; has "first.bee - BeeModel"; line "closed"
said="$(cd Models; do_it first.bee --do "title; dump")"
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
