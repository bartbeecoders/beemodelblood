#!/usr/bin/env bash
# Tries animals on four legs and birds by scripts, without a window: the library, the actions that fit each body, the sample, and bones for one of one's own.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }

said="$(do_it --do 'run character.list; run character.add like=Bruno; run character.add like=Kiki at=1,0,0; run character.list; try action.add who=Bruno act=Fly; try action.add who=Kiki act=Sit; try action.add who=Bruno act=Wave')"
has '"Bruno": a friendly brown dog'; has '[Four legs]'; has '[Bird]'; has 'In the film: "Kiki" [Bird]'; has 'Four legs can: Stand, Walk, Run, Sneak'
has "Bruno is somebody on four legs, and can't do Fly"; has "Kiki is a bird, and can't do Sit"; has "can't do Wave"
echo "ok: each body does what it can, and says what that is"

# The menu of actions has only what fits.
menu() { do_it animals --size 1600x1900 --do "wait 1; click Add an action for $1; wait 1; dump"; }
said="$(menu Kiki)"; has '"Fly"'; has '"Land"'; hasnt '"Sit"'; hasnt '"Wave"'
said="$(menu Bruno)"; has '"Sit"'; hasnt '"Fly"'; hasnt '"Dance"'
echo "ok: the menus show what fits"

# The film: the dog sits before the child, and the bird is on the hand.
said="$(do_it animals --size 900x600 --do 'wait 1; run action.list; run time.go to=1; shot a.ppm; run time.go to=300; shot b.ppm; run shot.check all=true; key ctrl+s; type ~/s; key Enter; wait 1')"
has 'who="Bruno" id=3 act=Sit'; has 'who="Kiki"'; has 'to="Nora Hand.R"'
! cmp -s a.ppm b.ppm || fail "nothing moves"
said="$(do_it s.bee --do 'run action.list; run character.list')"; has 'act=Glide'; has 'In the film: "Juno" [Four legs]'
echo "ok: the film is as it was made, and a file keeps it"

said="$(do_it --size 1500x900 --do 'run select.all; run object.delete; run character.add like=Kiki name=Tip; run character.save name=Tip; run character.list; run select.all; run object.delete; run character.add like=Tip name=Top; run action.add who=Top act=Fly at=2,0,1')"
has '"Tip": a small brown bird with a red breast, who can fly [Bird]'; has "Top: Fly, frames"
echo "ok: one of your own in the library keeps its body"
