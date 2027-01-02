#!/usr/bin/env bash
# Tries the magnet by scripts, without a window: with the mouse, a cup goes on a table, a wall against another one and a lantern on a roof.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 100 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
# A number of an object in the last list: at 1 to 3, or turn 4 to 6.
of() { sed -n "s/^\"$1\" at=\([^ ]*\) turn=\([^ ]*\) .*/\1,\2/p" <<<"$said" | tail -1 | cut -d, -f"$2"; }
is() { python3 -I -c 'import sys; sys.exit(abs(float(sys.argv[1]) - float(sys.argv[2])) > float(sys.argv[3]))' "$1" "$2" "${3:-0.0011}" || fail "$4: $1, and not $2, in: $said"; }

# What is clicked and taken with G goes where the pointer is, and a click leaves it there.
size="--size 1500x900"
said="$(do_it magnet $size --do 'wait 1; move 270 542; press left; release left; wait 1; key g; move 470 470; wait 1; shot cup.ppm; press left; release left; wait 1; run scene.list')"
top="$(do_it magnet $size --do 'run object.put name=Cup on=Table; run scene.list' | sed -n 's/^"Cup" at=[^,]*,[^,]*,\([^ ]*\) .*/\1/p')"
[[ -n "$top" && "$top" != 0.000 ]] || fail "the command doesn't put the cup on the table: $top"
is "$(of Cup 3)" "$top" 0.0011 "the cup isn't on the table"
echo "ok: a cup is set down on a table, as high as the command puts it"

# Only along X: the wall keeps its height, and where the other one begins it ends.
said="$(do_it magnet $size --do 'wait 1; move 700 350; press left; release left; wait 1; key g; key x; move 520 300; wait 1; shot wall.ppm; press left; release left; wait 1; run scene.list')"
is "$(of 'Loose wall' 1)" -0.84 0.0005 "there is a gap between the walls"; is "$(of 'Loose wall' 2)" 1.5 0 "it went aside"; is "$(of 'Loose wall' 3)" 1.1 0 "it went up"
echo "ok: a wall is set against another one without a gap"

# In the head of the view: lie flat. By a drag with the tool, and then back in one step.
said="$(do_it magnet $size --do 'wait 1; click Snap to; wait 1; click Lie flat on faces; wait 1; run tool.move; wait 1; move 582 670; press left; move 600 650; move 890 450; wait 1; shot lamp.ppm; release left; wait 1; run scene.list; key ctrl+z; run scene.list')"
n="$(grep -c '^"Lantern"' <<<"$said" || true)"; [[ "$n" == 2 ]] || fail "$said"
is "$(grep '^"Lantern"' <<<"$said" | head -1 | sed 's/.*turn=\([^, ]*\),.*/\1/')" 28 0.01 "the lantern doesn't lie on the roof"
is "$(of Lantern 1)" 1.5 0 "one step back isn't enough"
echo "ok: a lantern is dragged on a roof, where it lies flat"

# Ctrl turns the magnet round for a moment; Shift+Tab, and the menu, turn it on and off.
said="$(do_it magnet $size --do 'wait 1; move 270 542; press left; release left; wait 1; key g; hold ctrl; move 470 470; wait 1; press left; release left; free ctrl; wait 1; run scene.list; key shift+Tab; wait 1; dump; click Snap to; wait 1; click Edges; wait 1; dump')"
[[ "$(of Cup 3)" != "$top" && "$(of Cup 3)" != 0.000 ]] || fail "with Ctrl the cup isn't free"
grep -q '^tab "Magnet" false' <<<"$said" && grep -q '^tab "Magnet" true' <<<"$said" || fail "the magnet isn't turned on and off: $said"; has 'menu "Snap to" Edges'
echo "ok: Ctrl, Shift+Tab and the head of the view turn it"

# What is selected goes on the one that was clicked last, by the menu.
said="$(do_it magnet $size --do 'wait 1; run select.object name=Bottle; run select.object name=Table extend=true; wait 1; click Object; wait 1; click Put on the active one; wait 1; click On top of it; wait 1; run scene.list; run edit.history')"
is "$(of Bottle 3)" "$top" 0.0011 "the bottle isn't on the table"; has "Put on the active one"
echo "ok: the menu puts one thing on another"
