#!/usr/bin/env bash
# Bones in BeeModel by scripts, without a window: making and growing them, binding, posing, back to rest, saving, and a Blender file.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"; samples="$PWD/BeeModel/blend/samples"
fail() { head -c 3000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# How many of 255 two pictures differ on average in the view, below the top bar and above the Timeline.
apart() { python3 -I - "$1" "$2" <<'P'
import sys
def read(p):
    b = open(p, "rb").read(); h, s, m, d = b.split(b"\n", 3); return int(s.split()[0]), d
w, a = read(sys.argv[1]); _, b = read(sys.argv[2])
n = 0; k = 0
for i in range(w * 3 * 60, w * 3 * 560, 3):
    if i // 3 % w < w * 0.6: n += abs(a[i] - b[i]) + abs(a[i + 1] - b[i + 1]) + abs(a[i + 2] - b[i + 2]); k += 3
print(f"{n / k:.4f}")
P
}
same() { [[ "$(apart "$2" "$3")" == 0.0000 ]] || fail "$1: the pictures differ by $(apart "$2" "$3")"; }
differ() { [[ "$(apart "$2" "$3")" != 0.0000 ]] || fail "$1: the pictures are the same"; }

# From the menu Add, E at its end, the length, and undo.
said="$(do_it --do "run select.none; click Add; click Bone; dump; move 600 300; key E; move 700 200; press left; release left; run scene.list; key ctrl+z; run scene.list; click Length; type 2.5; key Enter; run scene.list; click Object; click Bones; dump")"
has 'number "Length" 1.000'; has 'button "Bind to bones"'; has 'item "Bones back to rest"'; has 'bone length=2.5'
[[ "$(grep -c '"Bone.001" at=' <<<"$said")" == 1 ]] || fail "E is not one step to undo: $said"
echo "ok: bones are made, grown and measured"

# Bound from the panel, bent with R, and back with Alt+R, and with Back to rest; undone and saved it is as it was.
bar="run select.all; run object.delete; run object.add kind=Cylinder name=Bar at=0,0,2; run object.set size=0.6,0.6,4; run mesh.edit; run mesh.loop_cut edge=2 cuts=30; run mesh.edit; run bone.add name=Low from=0,0,0 to=0,0,2; run bone.grow name=High; run select.object name=Bar; run select.object name=High extend=true; run view.front"
said="$(do_it --do "$bar; run bone.bind; run app.tab name=Object; run select.object name=High; run view.all; shot a.ppm; move 500 300; key R; key X; type 60; key Enter; shot b.ppm; key alt+r; shot c.ppm; key ctrl+z; shot d.ppm; click Back to rest; shot e.ppm; key ctrl+z; run select.object name=Bar; run app.tab name=Modifiers; dump; run select.object name=High; key ctrl+s; type ~/bent; key Enter; shot f.ppm")"
has 'menu "Bones" Low'; has 'eye "Use Skeleton" true'; hasnt 'It does nothing'
differ "R on a bone bends the bar" a.ppm b.ppm; same "Alt+R" a.ppm c.ppm; same "undo" b.ppm d.ppm; same "Back to rest" a.ppm e.ppm; same "saving" b.ppm f.ppm
said="$(do_it bent.bee --do "run select.object name=High; run view.front; run view.all; shot g.ppm; run select.object name=Low; run scene.list")"
has '"High" at='; hasnt unbound
echo "ok: bones bend what is bound to them"

# With a Skeleton from the menu, one is told how it goes on.
said="$(do_it --do "run app.tab name=Modifiers; run select.object name=Cube; click Add modifier; click Skeleton; dump")"
has 'It does nothing'; has 'menu "Bones"'
# What moves by keys, and is exported as it stands.
said="$(do_it bones --do "wait 1; shot h.ppm; run time.go to=13; shot i.ppm; run time.go to=25; run select.none; shot j.ppm; run file.export path=x.glb; title")"
differ "the figure walks" h.ppm i.ppm; [[ -s x.glb ]] || fail "no GLB file: $said"
echo "ok: the figure walks"

# Bones from Blender move there too, and weights that came with it can be worked out again.
said="$(do_it "$samples/bones.blend" --do "wait 3; run select.none; run time.go to=1; shot k.ppm; run time.go to=23; shot l.ppm; run app.tab name=Modifiers; run select.object name=Tube; dump; click Work weights out again; run select.none; shot m.ppm; run select.object name=Tube; dump")"
differ "what Blender's bones move" k.ppm l.ppm; differ "other weights" l.ppm m.ppm
[[ "$(grep -c 'button "Work weights out again"' <<<"$said")" == 1 ]] || fail "weights: $said"
echo "ok: bones from Blender"
