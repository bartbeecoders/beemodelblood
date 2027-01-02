#!/usr/bin/env bash
# Exports Blender files from BeeModel, without a window, and looks at them in Blender: cameras, places, movement and shapes, and what comes of them when
# they are opened in BeeModel again. Takes the `blender` of this computer, that of BEE_BLENDER, or a Python that has the module bpy: BEE_BPY=/path/to/python.
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"; model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
python3 tools/gen_make.py --check || fail "the script for Blender isn't the one of BeeModel/ops/blender"
blender="${BEE_BLENDER:-$(command -v blender || true)}"; python="${BEE_BPY:-}"
if [[ -z "$blender" && -z "$python" ]] && python3 -c 'import bpy' 2>/dev/null; then python="$(command -v python3)"; fi
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 300 "$model" "$@" 2>&1; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }

# From the window, where there is no Blender.
export BEE_BLENDER=/nowhere/blender
said="$(do_it --preferences "$HOME/likes" --size 1280x1100 --do "click File; click Export…; click Kind; click Blender; dump; type thing; key Enter; wait 1; dump")"
has 'menu "Kind" Blender'
[[ ! -e thing.blend ]] || fail "a Blender file without Blender"
echo "ok: the kind Blender is there, and nothing is written without Blender"

if [[ -z "$blender" && -z "$python" ]]; then echo "left out: making such files needs Blender 4.2 or newer, or BEE_BPY=/path/to/a/python with bpy"; exit 0; fi
if [[ -z "$blender" ]]; then
    # Blender's own module for Python runs the script in its place.
    printf '#!/bin/sh\nwhile [ $# -gt 0 ]; do case "$1" in --python) s="$2"; shift;; --) shift; break;; esac; shift; done\nexec "%s" "$s" -- "$@"\n' "$python" >blender; chmod +x blender
    blender="$HOME/blender"
fi
export BEE_BLENDER="$blender"

out() { do_it "$1" --do "run file.export path=$HOME/$1.blend; title" >"$1.said" || fail "$1: $(cat "$1.said")"; [[ -s "$1.blend" ]] || fail "$1.blend isn't there: $(cat "$1.said")"; }
# Two at a time.
out cartoon & jobs=($!); out animals & jobs+=($!)
for j in "${jobs[@]}"; do wait "$j" || exit 1; done
out cartoonsky & jobs=($!); out poses & jobs+=($!)
do_it --do "run select.all; run object.delete; run object.add kind=Cube name=Box at=1,2,3 turn=10,20,30 color=0.8,0.2,0.1; run modifier.add kind=Bevel; run object.add kind=Sphere name=Ball; run select.object name=Ball; run file.export path=$HOME/one.blend objects=Selected; title" >one.said & jobs+=($!)
for j in "${jobs[@]}"; do wait "$j" || exit 1; done
echo "ok: four samples and a selection are written"

# How it is here: in the middle of every shot of the cartoon, where all is that hangs on nothing, and which camera the shot has.
do_it cartoon --do "run shot.list" >shots
python3 -I - >steps <<'P'
import re
for name, a, b in re.findall(r'^"([^"]*)" start=(\d+) end=(\d+)', open("shots", encoding="utf-8").read(), re.M): print(f'run shot.go name="{name}"; run time.go to={(int(a) + int(b)) // 2}; run scene.list; title;')
P
do_it cartoon --do "$(cat steps)" >here
cat >look.py <<'P'
import bpy, math, re, sys
from mathutils import Euler, Matrix, Vector
def need(ok, *why):
    if not ok: print("LOOK wrong:", *why, flush=True); sys.exit(1)
def opened(name):
    bpy.ops.wm.open_mainfile(filepath=name); return bpy.context.scene
S = opened("cartoon.blend")
shots = re.findall(r'^"([^"]*)" start=(\d+) end=(\d+).*? camera="([^"]*)"', open("shots", encoding="utf-8").read(), re.M)
marks = sorted((m.frame, m.name, m.camera.name) for m in S.timeline_markers)
need(marks == [(int(a), n, c) for n, a, b, c in shots], "markers", marks, shots)
need((S.frame_start, S.frame_end, S.render.engine.startswith("BLENDER_EEVEE")) == (1, int(shots[-1][2]), True), "the film", S.frame_start, S.frame_end, S.render.engine)
parts = open("here", encoding="utf-8").read().split(" - BeeModel\n")
count = 0
for (name, a, b, camera), part in zip(shots, parts):
    f = (int(a) + int(b)) // 2
    S.frame_set(f); need(S.camera.name == camera, "camera at", f, S.camera.name, camera)
    for l in part.splitlines():
        m = re.match(r'"([^"]*)" at=(\S+) turn=(\S+) scale=(\S+) faces=\d+(.*)', l)
        if not m or "parent=" in m[5] or "hidden" in m[5] or "length=" in m[5]: continue
        o = S.objects.get(m[1]); need(o is not None, m[1], "isn't there")
        at, turn, size = ([float(x) for x in m[k].split(",")] for k in (2, 3, 4))
        want = Matrix.LocRotScale(Vector(at), Euler([math.radians(x) for x in turn]), Vector(size))
        off = max(abs(o.matrix_world[i][k] - want[i][k]) for i in range(3) for k in range(4))
        # The list has three decimals, and Blender turns a camera and a light as we do.
        need(off < 3e-3 * max(1.0, *map(abs, size)), m[1], "at frame", f, "is off by", off); count += 1
need(count >= 80, "only", count, "places")
# Somebody's bones move, and bend what they wear.
def ends(o):
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); return [e.matrix_world @ v.co for v in e.data.vertices]
def most(o, a, b):
    S.frame_set(a); one = ends(o); S.frame_set(b); return max((p - q).length for p, q in zip(one, ends(o)))
bent = [o for o in S.objects if o.type == "MESH" and any(m.type == "ARMATURE" for m in o.modifiers)]
need(len(bent) >= 3 and max(most(o, 20, 120) for o in bent) > 0.005, "nobody moves", len(bent))
toons = [n for m in bpy.data.materials if m.node_tree for n in m.node_tree.nodes if n.type == "GROUP" and n.node_tree.name.startswith("BeeModel Cartoon")]
need(len(toons) > 10, "the cartoon look", len(toons))
# The head in `poses` has its shapes by name.
S = opened("poses.blend")
need(any(k.name == "jawOpen" for o in S.objects if o.type == "MESH" and o.data.shape_keys for k in o.data.shape_keys.key_blocks), "jawOpen")
# The sky of each time of day is there from the first frame of its shot to the last.
S = opened("cartoonsky.blend"); W = S.world.node_tree
def sky(f):
    return [round(c.evaluate(f), 3) for c in curves]
act = W.animation_data.action
curves = list(act.fcurves) if hasattr(act, "fcurves") else [c for l in act.layers for s in l.strips for b in s.channelbags for c in b.fcurves]
for a, b in ((1, 48), (49, 96), (97, 144), (145, 192), (193, 240)): need(sky(a) == sky(b), "the sky changes from", a, "to", b)
need(len({tuple(sky(f)) for f in (1, 49, 97, 145, 193, 241)}) == 6, "every shot has its own sky")
# One that is selected, with its modifier left to change.
S = opened("one.blend"); need([o.name for o in S.objects if o.type == "MESH"] == ["Ball"], [o.name for o in S.objects])
print("LOOK well:", count, "places")
P
"$blender" --background --factory-startup --python-exit-code 3 --python look.py -- >look.said 2>&1 || true
grep -q "LOOK well" look.said || fail "in Blender: $(grep "LOOK\|Error\|line" look.said || tail -5 look.said)"
echo "ok: the shots are markers with their cameras, and all is where it is here"

# Opened again: the same things, places and materials.
list="run scene.list; run select.all; run material.list"
for one in cartoon animals; do do_it $one --do "$list" >$one.before & do_it $one.blend --do "$list" >$one.after & wait; done
python3 -I - <<'P' || fail "what comes back isn't the same"
import math, re, sys
def read(name):
    things, looks = {}, {}
    for l in open(name, encoding="utf-8"):
        m = re.match(r'"([^"]*)" at=(\S+) turn=(\S+) scale=(\S+) (.*)', l)
        if m: things[m[1]] = ([[float(x) for x in m[k].split(",")] for k in (2, 3, 4)], re.sub(r" ?\b(selected|active|hidden)\b", "", m[5]).strip()); continue
        m = re.match(r'"([^"]*)" slot=(\d+) faces=\d+ material="[^"]*" (.*)', l)
        if m: looks[m[1], m[2]] = {k: [float(x) for x in v.split(",")] for k, v in re.findall(r"(\w+)=(\S+)", m[3])}
    return things, looks
def turned(t):
    (a, b, c) = (math.radians(x) for x in t); ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
    return [cb * cc, sa * sb * cc - ca * sc, ca * sb * cc + sa * sc, cb * sc, sa * sb * sc + ca * cc, ca * sb * sc - sa * cc, -sb, sa * cb, ca * cb]
# What hangs on an Expression, and how a tail swings, is there as the movement that comes of it.
kept = lambda t: re.sub(r'parent="[^"]*Expression"| swings( \w+=[\d.]+)+', "", t).split()
off = lambda a, b: max((abs(x - y) for x, y in zip(a, b)), default=0.0)
bad = []
for one in ("cartoon", "animals"):
    (a, la), (b, lb) = read(one + ".before"), read(one + ".after")
    assert len(a) > 30, one
    for n, ((at, turn, size), rest) in a.items():
        # What a face is moved by is in the shapes of its parts there.
        if "Expression" in n: continue
        if n not in b: bad.append((one, n, "is gone")); continue
        (at2, turn2, size2), rest2 = b[n]
        if off(at, at2) > 2e-3 or off(turned(turn), turned(turn2)) > 2e-3 or off(size, size2) > 2e-3 * max(1, *size) or kept(rest) != kept(rest2): bad.append((one, n, a[n], b[n]))
    bad += [(one, n, "is new") for n in b if n not in a]
    for k, l in la.items():
        if k not in lb or set(l) != set(lb[k]) or any(off(v, lb[k][w]) > 2e-3 * max(1, *map(abs, v)) for w, v in l.items()): bad.append((one, k, l, lb.get(k)))
    print(f"   {one}: {len(a)} things and {len(la)} materials")
for l in bad[:12]: print(*l)
sys.exit(len(bad) > 0)
P
echo "ok: what comes back has the same things, places and materials"
