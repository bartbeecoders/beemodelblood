#!/usr/bin/env bash
# Tries characters from drawings by scripts, without a window. In place of TRELLIS.2 and SkinTokens it has a stand-in, which makes a body of round shapes and bones without names.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fake="$PWD/tools/fake_drawing.py"
picture="$PWD/BeeModel/ops/samples/drawing/robin.png"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME BEE_DRAWING FAKE_DRAWING_LOG
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
export BEE_CHARACTERS="$HOME/lib"
do_it() { timeout 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# Without the bar at the top, which has what was done last.
same() { cmp -s <(tail -c +500000 "$1") <(tail -c +500000 "$2"); }
# How often it was asked for something.
asked() { [[ "$(grep -c -e "$1" "$d/asked.txt" || true)" == "$2" ]] || fail "'$1' wasn't asked for $2 times: $(cat "$d/asked.txt")"; }

said="$(do_it robin --size 900x600 --do 'wait 1; run scene.list; run action.list; run time.go to=90; wait 1; shot a.ppm; run time.go to=170; wait 1; shot b.ppm')"
has '"Robin Forearm.L" at='; has '"Robin Mouth" at='; has 'act=Jump'
! same a.ppm b.ppm || fail "the boy of the sample does nothing"
said="$(do_it robin --do "wait 1; run character.draw path=$picture; wait 1; dump" --size 1500x1000)"; hasnt '"Robin 2 Head"'
[[ ! -e lib ]] || fail "something was made without the programs"
said="$(do_it --do 'run character.draw path=notes.txt')"; has 'a drawing is a PNG or JPEG file'
said="$(do_it --do "run character.draw path=$picture height=5000")"; has 'metres tall'
said="$(do_it --do "run character.draw path=$picture name=a/b")"; has 'it needs a name'
said="$(do_it --do 'run character.draw_stop')"; has 'nobody is being made'
echo "ok: the sample has a boy who was drawn, and what can't be made isn't"

d="$HOME/.local/share/beemodel-blood/drawing"
mkdir -p "$d/body" "$d/bones" "$d/models/body" "$d/models/bones"
cp "$fake" "$d/body/trellis-cli"; cp "$fake" "$d/bones/skintokens-cli"; touch "$d/ready"
mkdir pics; cp "$picture" pics/my_hero.png; cp "$picture" pics/refuse.png

# A script waits by itself until somebody is made.
said="$(do_it --size 900x600 --do "wait 1; run character.draw path=$HOME/pics/my_hero.png face=Mouth height=1.5; wait 1; run action.add who=\"My hero\" act=Wave start=1; run time.go to=1; wait 1; shot a.ppm; run time.go to=30; wait 1; shot b.ppm; run scene.list; key ctrl+s; type ~/s; key Enter; wait 1")"
has '"My hero Body" at='; has '"My hero Hand.R" at='; has '"My hero Mouth" at='; hasnt 'My hero Brow'
! same a.ppm b.ppm || fail "nobody waves"
[[ -s "lib/My hero.bee" ]] || fail "it isn't in the library: $(ls lib)"
asked '^trellis-cli .*my_hero.png .*--res 1024 --faces 50000 --atlas 2048 --seed [0-9]* --require-gpu$' 1; asked '^skintokens-cli rig .*--device vulkan$' 1
[[ -z "$(find "$d" -name '.made*')" ]] || fail "something is left behind: $(ls -a "$d")"
echo "ok: a drawing becomes somebody in the library and in the film, who waves"

said="$(do_it s.bee --do 'wait 1; run action.list; run scene.list; run character.add like="My hero" name=Twin; run action.add who=Twin act=Sit start=1; run scene.list')"
has 'act=Wave'; has '"Twin Head" at='
said="$(do_it --size 900x600 --do "wait 1; run character.draw path=$HOME/pics/my_hero.png detail=Quick face=New; wait 1; run scene.list")"
has '"My hero 2 Mouth"'; has '"My hero 2 Brow'; asked '--res 512 --faces 20000 --atlas 1024' 1
echo "ok: it stays in the file and the library, and a second one gets another name"

said="$(do_it --size 1500x1100 --do "wait 1; run app.layout kind=Characters; wait 1; reveal From a drawing…; click From a drawing…; wait 1; type ~/pics/my_hero.png; key Enter; wait 1; dump; reveal Make it; click Make it; wait 1; dump; run scene.list")"
has 'fact "Drawing" my_hero.png'; has 'field "Name" My hero'; has 'menu "Face" As drawn'; has 'menu "Detail" Fine'; has '"My hero 3 Head"'; hasnt '"My hero 3 Mouth"'
echo "ok: the library asks for the drawing, the name and the face"

before="$(ls lib | wc -l)"
said="$(do_it --size 1500x1100 --do "wait 1; run app.layout kind=Characters; run character.draw path=$HOME/pics/refuse.png; wait 1; run scene.list; run character.draw path=$HOME/pics/gone.png; wait 1; run scene.list")"
hasnt 'Refuse'; hasnt 'Gone'
[[ "$(ls lib | wc -l)" == "$before" && -z "$(find "$d" -name '.made*')" ]] || fail "what can't be made leaves something: $(ls -a "$d" lib)"
echo "ok: what can't be made leaves nothing behind"

# The script that brings the programs, without the net and without building: what it would call only notes that, and the stand-in is what comes of it.
rm -rf "$d"; mkdir bin; : >calls
cat >bin/curl <<'X'
#!/usr/bin/env bash
echo "curl ${*: -1}" >>~/calls
while [[ "$1" != -o ]]; do shift; done; echo weights >"$2"
X
cat >bin/sha256sum <<'X'
#!/usr/bin/env bash
read -r sum file; [[ "$sum" != "$(cat ~/bad 2>/dev/null)" && -s "$file" ]]
X
cat >bin/git <<'X'
#!/usr/bin/env bash
case "$3" in rev-parse) exit 1 ;; init) mkdir -p "$2/.git" ;; fetch) echo "git ${*: -2}" >>~/calls ;; esac
X
cat >bin/cmake <<'X'
#!/usr/bin/env bash
[[ "$1" == --build ]] || { echo "cmake ${*: 6}" >>~/calls; exit 0; }
to="$2"; [[ "$4" == skintokens-cli ]] && to="$to/bin"
mkdir -p "$to"; cp "$FAKE" "$to/$4"
X
printf '#!/bin/sh\n' | tee bin/ninja bin/glslc bin/c++ >/dev/null
printf '#!/bin/sh\necho x x x x; echo x x x 99999999\n' >bin/df
chmod +x bin/*
for h in vulkan/vulkan.h spirv/unified1/spirv.hpp nlohmann/json.hpp; do mkdir -p "headers/$(dirname $h)"; touch "headers/$h"; done
get="$(dirname "$fake")/drawing.sh"
bring() { said="$(FAKE="$fake" CPATH="$HOME/headers" PATH="$HOME/bin:$PATH" "$get" "$@" 2>&1)"; }
sum=7d0e9903bf132a5d78f289eaa2fa4050bcd52c689716406cbf66b76cdfa4656c
echo $sum >bad; ! bring || fail "a file that is another one is taken"; has "the fine shape, 2.6 GB isn't what it should be"; [[ ! -e "$d/ready" ]] || fail "it says that it is ready"
rm bad; bring || fail "it doesn't go on: $said"
has 'the shape, 2.6 GB is there already'; has 'It made a body in'; has 'It made its bones in'; has 'Characters from drawings are ready'
[[ -e "$d/ready" && "$(grep -c '^curl' calls)" == 14 && "$(grep -c '^git' calls)" == 4 && "$(grep -c '^cmake' calls)" == 2 ]] || fail "it calls otherwise: $(cat calls)"
bring small || fail "the small one doesn't come: $said"
[[ "$(grep -c '^curl.*/q8/' calls)" == 8 && "$(grep -c '^cmake' calls)" == 2 ]] || fail "the small one is other files: $(cat calls)"
said="$(do_it --do "wait 1; run character.draw path=$picture; wait 1; run scene.list")"; has '"Robin'
echo "ok: the script fetches, checks and goes on where it was, and BeeModel finds what it brought"
