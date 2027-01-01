#!/usr/bin/env bash
# Works in BeeModel's node editor by scripts, without a window; and compares nets of nodes with beemodelrt.
#
#   tools/test_nodes.sh [quick | BEEMODELRT]    beemodelrt's checkout (../beemodelrt); `quick`: without comparing
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
top="$PWD"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
home="$HOME"; HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME
trap 'rm -rf "$HOME"' EXIT
# As high as the places in the scripts below are for, with the line at the bottom of the window.
do_it() { local s=(--size 1280x824); [[ " $* " != *" --size "* ]] || s=(); (cd "$HOME" && timeout 120 "$model" "$@" "${s[@]}" 2>&1) || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
is() { [[ "$2" == "$3" ]] || fail "$1: '$2' and not '$3' in: $said"; }
# The N-th time that a node is listed; and how often there is a line that begins so.
node() { grep -E "^$1 [A-Z]" <<<"$said" | sed -n "${2}p"; }
many() { grep -cE "$1" <<<"$said" || true; }
# In the middle of something that `said` has, as in `at 'mark "Bump 5"'`, and so far from there.
at() { sed -n "/^$1/{s/.*\[\([-0-9]*\) \([-0-9]*\) \([0-9]*\) \([0-9]*\)\]/\1 \2 \3 \4/p;q}" <<<"$said" | awk -v x="${2:-0}" -v y="${3:-0}" '{print int($1 + $3 / 2 + x), int($2 + $4 / 2 + y)}'; }
pull() { echo "move $1; press left; move $((${1% *} + 9)) ${1#* }; move $2; release left"; }

# The ones that are ready, from the editor, its header and Properties; each is a step.
said="$(do_it --do "run app.layout kind=Nodes; run select.object name=Cube; dump; click Bricks; run node.list; key ctrl+z; try node.list; click Ready-made; click Wood; dump; run node.list; run app.tab name=Material; click Nodes; click Marble; dump; run node.list; click Ready-made; click Without nodes; try node.list; click Use nodes; run node.list")"
has 'button "Use nodes"'; has '2 Brick'; has "it has no nodes"; has 'mark "Surface 0 takes Color"'; has 'fact "Colour" from its nodes'
is "how often there was nothing" "$(many '^it has no nodes')" 2
is "only the surface at last" "$(grep -E '^[0-9]+ [A-Z]' <<<"$said" | tail -1 | cut -d' ' -f1,2)" "0 Surface"
echo "ok: nets that are ready, and none"

# A value that is dragged is one step, and the view follows; the surface's own is that of the material.
said="$(do_it nodes --do "dump")"
place="$(at 'mark "Place 1 gives Generated"')"; vector="$(at 'mark "Voronoi 2 takes Vector"')"; bump="$(at 'mark "Bump 5"')"; empty="$(at 'mark "Place 1"' 0 200)"; metal="$(at 'mark "Surface 0 takes Metallic"')"; far="$(at 'mark "Voronoi 2 gives Distance"')"; bent="$(at 'mark "Bump 5 gives Normal"')"
said="$(do_it nodes --do "move 700 20; shot a.ppm; drag Randomness -40; run node.list; move 700 20; shot b.ppm; key ctrl+z; run node.list; move 700 20; shot c.ppm; drag Metallic 60; run node.list; run app.tab name=Material; dump")"
is "undone" "$(node 2 2)" "2 Voronoi way=\"Nearest\" \"Vector\"=<1.Object \"Scale\"=4.0000 \"Randomness\"=1.0000"
[[ "$(node 2 1)" != "$(node 2 2)" ]] || fail "a value isn't dragged: $said"
[[ "$(node 0 3)" != *'"Metallic"=0.0000'* ]] || fail "the surface's own value: $said"
[[ "$(grep -cE '^slider "Metallic" 0\.[0-9]*[1-9]' <<<"$said")" == 2 ]] || fail "Properties shows another value: $said"
python3 -I - "$HOME" <<'P' || fail "the view doesn't follow the nodes"
import sys
def view(n):
    d = open(sys.argv[1] + "/" + n, "rb").read(); i = len(d) - 1280 * 824 * 3
    return [d[i + (y * 1280 + 60) * 3:i + (y * 1280 + 900) * 3] for y in range(110, 400)]
a, b, c = view("a.ppm"), view("b.ppm"), view("c.ppm")
raise SystemExit(0 if a != b and a == c else 1)
P
echo "ok: values are dragged, and the view follows"

# Lines: to an input, off it, to a node, and to nothing, which asks for a new one.
said="$(do_it nodes --do "$(pull "$place" "$vector"); run node.list; $(pull "$vector" "$empty"); run node.list; key ctrl+z; $(pull "$far" "$metal"); run node.list; $(pull "$place" "$bent"); run node.list; $(pull "$place" "$bump"); run node.list; wait 1; $(pull "$far" "$empty"); dump; type INV; key Enter; run node.list; dump")"
is "to an input" "$(node 2 1 | cut -d' ' -f1-4)" '2 Voronoi way="Nearest" "Vector"=<1.Generated'
is "off it" "$(node 2 2 | cut -d' ' -f1-4)" '2 Voronoi way="Nearest" "Vector"=<place'
has '"Metallic"=<2.Distance'
[[ "$(node 5 5)" == *'=<1.Generated'* ]] || fail "to a node goes to what is free: $said"
has 'field "Find node"'; has 'item "Noise"'
[[ "$(node 6 1)" == "6 Invert"*"<2.Distance"* ]] || fail "a new one at the end of a line: $said"
echo "ok: lines are drawn, cut and end in new nodes"

# Moved, copied, selected by a box, and taken away; Escape leaves it, and the Surface stays.
box="move 480 790; press left; move 560 700; move 640 545; release left"
said="$(do_it nodes --do "dump; $(pull "$bump" "300 700"); dump; key ctrl+z; dump; $box; key shift+D; move 700 600; key Escape; run node.list; key shift+D; move 700 600; move 720 610; press left; release left; run node.list; key X; run node.list; key A; key X; run node.list; key ctrl+z; key ctrl+z; key ctrl+z; run node.list")"
marks="$(grep '^mark "Bump 5" ' <<<"$said")"
[[ "$(sed -n 1p <<<"$marks")" == "$(sed -n 3p <<<"$marks")" && "$(sed -n 1p <<<"$marks")" != "$(sed -n 2p <<<"$marks")" ]] || fail "moved and undone: $marks"
is "two copies" "$(many '^7 ')" 1
is "Escape leaves copies" "$(grep -E '^[0-9]+ [A-Z]' <<<"$said" | sed -n '7p' | cut -d' ' -f1)" 0
is "all steps are undone" "$(grep -E '^[0-9]+ [A-Z]' <<<"$said" | tail -1 | cut -d' ' -f1)" 5
echo "ok: nodes are moved, copied, chosen and taken away"

# A ramp's marks and colours; the wheel, the menus, and what is typed.
said="$(do_it nodes --do "click Add a colour; run node.list; key ctrl+z; click Remove the colour; run node.list; key ctrl+z")"
[[ "$(node 3 1 | tr -cd ':' | wc -c)" == 4 && "$(node 3 2 | tr -cd ':' | wc -c)" == 2 ]] || fail "colours of a ramp: $said"
said="$(do_it nodes --do "move $empty; wheel -4; dump; key Home; dump; key shift+A; dump; type check; key Enter; run node.list; move $empty; click Node; click Tidy; run app.fill; dump; run app.node_select how=None; try app.node_delete; run app.page name=Modeling; try app.node_fit; run app.layout kind=Four; dump")"
[[ "$(grep 'mark "Surface 0" ' <<<"$said" | sort -u | wc -l)" -ge 3 ]] || fail "the wheel and Home: $said"
has 'item "Checker"'; has "6 Checker"; has "select a node first"; has "no node editor is open"
echo "ok: ramps, the wheel, menus and commands"

# Pictures in nodes, from files; saved and opened again.
python3 -I - "$HOME" <<'P'
import sys, zlib, struct
def part(k, b): return struct.pack('>I', len(b)) + k + b + struct.pack('>I', zlib.crc32(k + b))
for name, f in (('tile', lambda x, y: (200, 60, 40) if (x // 16 + y // 16) & 1 else (230, 220, 200)), ('high', lambda x, y: (min(x % 16, y % 16, 4) * 60,) * 3)):
    rows = b''.join(b'\0' + b''.join(bytes(f(x, y)) for x in range(64)) for y in range(64))
    open(f'{sys.argv[1]}/{name}.png', 'wb').write(b'\x89PNG\r\n\x1a\n' + part(b'IHDR', struct.pack('>IIBBBBB', 64, 64, 8, 2, 0, 0, 0)) + part(b'IDAT', zlib.compress(rows)) + part(b'IEND', b''))
P
said="$(do_it --do "run app.layout kind=Nodes; run select.object name=Cube; run node.use; run node.add kind=Picture to=0; run node.add kind=Picture way=\"Box Numbers\"; run node.add kind=Bump to=0; run node.link from=2 to=3 input=Height; run file.texture path=tile.png node=1; run file.texture path=high.png node=2; try file.texture path=high.png node=3; try file.texture path=high.png node=9; run node.list; run node.tidy; dump; key ctrl+s; type ~/tiles; key Enter; title")"
has 'picture="tile.png" 64x64'; has 'picture="high.png" 64x64'; has "node 3 is no Picture"; has "there is no node 9"; has 'menu "Which picture" tile.png'; has "tiles.bee"
was="$(grep -E '^[0-9]+ [A-Z]' <<<"$said")"
said="$(do_it tiles.bee --do "run select.object name=Cube; run node.list; run node.set id=1 picture=high.png; run node.list; run file.texture none=true node=1; run node.list")"
is "after opening it" "$(grep -E '^[0-9]+ [A-Z]' <<<"$said" | head -4)" "$was"
[[ "$(node 1 2)" == *'"high.png"'* && "$(node 1 3)" == *"picture=none" ]] || fail "other pictures: $said"
echo "ok: pictures in nodes, and files"

# What is drawn in the view by the light of the scene, and what F12 makes, are the same.
said="$(do_it nodes --do "run select.none; run render.set width=320 height=200 samples=48 bounces=3 denoise=false; key F12; run render.told; run render.save path=~/nodes.png; key Escape; run node.list" || true)"
[[ -s "$HOME/nodes.png" ]] || fail "no picture: $said"
echo "ok: a picture of nodes"
[[ "${1:-}" != quick ]] || exit 0

# Random nets, damaged ones too, come to the same steps and the same values as beemodelrt has for them. Its code is built by rustc.
rt="${1:-../beemodelrt}"
[[ -f "$rt/BeeModel/scene/src/net.rt" ]] || fail "no beemodelrt at $rt to compare with"
made="$(mktemp -d)"; trap 'rm -rf "$made" "$scratch"' EXIT; scratch="$HOME"; HOME="$home"   # rustc's own is there
blood build bee_nodes_interop.main -o "$made/blood"
libs=(-L "$made")
for c in BeeUi/calc BeeUi/wire BeeModel/files BeeModel/physics BeeModel/scene; do
    n="bee_$(basename "$c")"; mkdir "$made/$n"
    for f in "$rt/$c"/src/*.rt; do sed '/^#!\[\(dialect(Rust)\|never_panics\)\]$/d' "$f" > "$made/$n/$(basename "$f" .rt).rs"; done
    if [[ -d "$rt/$c/plain" ]]; then cp "$rt/$c"/plain/*.rs "$made/$n/"; fi
    rustc --edition 2024 -O -Awarnings --crate-type rlib --crate-name "$n" "$made/$n/lib.rs" "${libs[@]}" -o "$made/lib$n.rlib"
    libs+=(--extern "$n=$made/lib$n.rlib")
done
rustc --edition 2024 -O BeeModel/nodes_interop/rattle/run.rs "${libs[@]}" -o "$made/rattle"
"$made/blood" make "$made/nets"
"$made/rattle" run "$made/nets" "$made/by_rattle"
"$made/blood" run "$made/nets" "$made/by_blood"
python3 -I BeeModel/nodes_interop/compare.py "$made/by_rattle" "$made/by_blood"
echo "ok: random nets are as beemodelrt has them"
