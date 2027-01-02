#!/usr/bin/env bash
# Exports files for other programs from BeeModel, by scripts without a window: from the page and by a command; what is written is
# looked into and imported again, and nothing of others is written over. In a folder of its own.
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"; model="$PWD/build/beemodel"
fail() { echo "FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { "$model" "$@" 2>&1; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# What a file has, by a reader of its own: objects, triangles and how far it reaches along each axis.
look() { python3 -I - "$1" <<'P'
import json, struct, sys
p = sys.argv[1]; d = open(p, "rb").read()
if p.endswith(".stl"):
    n, = struct.unpack_from("<I", d, 80); assert len(d) == 84 + 50 * n
    v = [struct.unpack_from("<3f", d, 84 + 50 * i + 12 * k) for i in range(n) for k in (1, 2, 3)]; count = 1
elif p.endswith(".obj"):
    l = d.decode().split("\n"); n = sum(len(x.split()) - 3 for x in l if x.startswith("f "))
    v = [tuple(map(float, x.split()[1:4])) for x in l if x.startswith("v ")]; count = sum(x.startswith("o ") for x in l)
elif p.endswith(".step"):
    t = d.decode("ascii"); assert t.startswith("ISO-10303-21;") and t.endswith("END-ISO-10303-21;\n")
    n = t.count("=ADVANCED_FACE("); count = t.count("=PRODUCT(")
    v = [tuple(map(float, x.split("(")[2].split(")")[0].split(","))) for x in t.split("\n") if "=CARTESIAN_POINT(" in x]
else:
    magic, version, size, long, kind = struct.unpack_from("<4sIIII", d); assert (magic, version, size, kind) == (b"glTF", 2, len(d), 0x4E4F534A)
    j = json.loads(d[20:20 + long]); a = j["accessors"]; count = sum("mesh" in x for x in j["nodes"])
    n = sum(a[q["indices"]]["count"] // 3 for m in j["meshes"] for q in m["primitives"])
    v = [x for m in j["meshes"] for q in m["primitives"] for x in (a[q["attributes"]["POSITION"]]["min"], a[q["attributes"]["POSITION"]]["max"])]
    print("animations", len(j.get("animations", [])), "images", len(j.get("images", [])), end=" ")
print("objects", count, "faces", n, "reach", *["%.2f" % (max(x[k] for x in v) - min(x[k] for x in v)) for k in range(3)])
P
}

# From the page: the kind says how the name ends, and the choices are kept. The sample's drill is hidden, and only cuts.
said="$(do_it --preferences "$HOME/likes" --do "click File; click Export…; dump; click Kind; click STL; click Up; click Y; click Scale; click × 1000 (metres to mm); type part; dump; key Enter; dump; title")"
has 'menu "Kind" GLB'; has 'menu "Kind" STL'; has 'menu "Up" Y'; hasnt "* Untitled"
[[ -f part.stl ]] || fail "part.stl isn't there: $said"
grep -qxF "export 2 0 1 1" likes || fail "the choices weren't kept: $(cat likes)"
said="$(do_it --preferences "$HOME/likes" --do "click File; click Export…; dump; type part; key Enter; dump; key Escape; key Escape")"
has 'menu "Kind" STL'; has 'menu "Objects" All shown'; has 'item "Replace it"'
echo "ok: from the page, with how it was done the last time; it asks before it writes over a file"

# Every kind, with the same things in it.
do_it --do "run file.export path=all.glb; run file.export path=all.obj up=Z; run file.export path=all.stl; run file.export path=all.step" >/dev/null
glb="$(look all.glb)"; obj="$(look all.obj)"; stl="$(look all.stl)"; step="$(look all.step)"
[[ "$glb" == *"objects 5 "* && "$obj" == "objects 5 "* && "$step" == "objects 5 "* ]] || fail "not five things: $glb / $obj / $step"
[[ "${obj#*reach}" == "${stl#*reach}" ]] || fail "the OBJ and the STL aren't as large: $obj / $stl"
[[ "$(sed 's/.*faces \([0-9]*\).*/\1/' <<<"$glb")" == "$(sed 's/.*faces \([0-9]*\).*/\1/' <<<"$stl")" ]] || fail "not as many triangles: $glb / $stl"
[[ "$(head -c 10 all.mtl)" == "# BeeModel" ]] || fail "no colours beside the OBJ"
big="$(look part.stl)"
python3 -I -c 'import sys
a, b = [[float(x) for x in s.split("reach")[1].split()] for s in sys.argv[1:]]
assert abs(b[0] - 1000 * a[0]) < 10 and abs(b[1] - 1000 * a[2]) < 10 and abs(b[2] - 1000 * a[1]) < 10' "$stl" "$big" || fail "not in millimetres with Y up: $stl / $big"
echo "ok: GLB, OBJ, STL and STEP"

# They come back as they were.
where() { grep ' at=' <<<"$1" | grep -v '"Drill"' | sed 's/ linked=.*//; s/ selected.*//; s/ hidden.*//' | sort; }
was="$(where "$(do_it --do "run scene.list")")"
new="$(where "$(do_it all.glb --do "run scene.list")")"
python3 -I - "$was" "$new" <<'P' || fail "a GLB isn't read as it was written: $was / $new"
import re, sys
a, b = [{l.split('"')[1]: [float(x) for x in re.findall(r"-?\d+\.\d+", l.split('"')[2])] for l in s.split("\n")} for s in sys.argv[1:]]
assert a.keys() == b.keys(), (a.keys(), b.keys())
for k in a: assert all(abs(x - y) < 0.002 for x, y in zip(a[k], b[k])), (k, a[k], b[k])
P
for f in all.obj all.stl all.step; do said="$(do_it $f --do "run scene.list; title")"; has " at="; hasnt "can't be"; done
echo "ok: read again"

# What is selected, and what can't go.
do_it --do "run select.none; run select.object name=Sphere; run file.export path=one.glb objects=Selected" >/dev/null
[[ "$(look one.glb)" == *"objects 1 "* ]] || fail "not only the sphere: $(look one.glb)"
said="$(do_it --do "run select.none; try file.export path=none.stl objects=Selected; try file.export path=x.3ds; try file.export path=x.stl scale=0; try file.export path=$HOME/nowhere/x.stl; title; run file.export path=x.obj; run scene.list")"
has "its name has to end with .glb, .obj, .stl, .step, .3mf, .usdz, .html or .blend"; has "the scale has to be more than 0"; has '"Cube"'; hasnt "* Untitled"
[[ ! -e none.stl && ! -e x.stl && ! -e x.3ds && -e x.obj ]] || fail "something was written that shouldn't be, or not what should: $(ls)"
echo "ok: only what is selected, and nothing for what can't be"

# Nothing of others is written over, and what is replaced is so as a whole.
before="$(cksum < all.stl)"
do_it --do "run select.object name=Cube; run file.export path=all.stl objects=Selected" >/dev/null
[[ "$(cksum < all.stl)" == "$before" ]] || fail "it wrote over a file unasked"
do_it --do "run select.none; run select.object name=Cube; run file.export path=all.stl objects=Selected replace=true" >/dev/null
[[ "$(cksum < all.stl)" != "$before" ]] || fail "it didn't replace the file"
printf 'mine' > a.mtl; printf 'newmtl theirs\n' > b.mtl; printf 'old' > b.obj
do_it --do "run file.export path=a.obj" >/dev/null
do_it --do "run file.export path=b.obj replace=true" >/dev/null
[[ "$(cat a.mtl b.mtl b.obj)" == "minenewmtl theirs"$'\n'"old" && ! -e a.obj ]] || fail "another program's colours were written over"
! ls -A | grep -q "blood-tmp" || fail "something was left behind: $(ls -A)"
echo "ok: files that are there already"

# Pictures go with it: in a GLB, and beside an OBJ.
do_it "$root/BeeModel/exchange/samples/crates.obj" --do "run file.export path=crates.glb; run file.export path=new.obj" >/dev/null
[[ "$(look crates.glb)" == *"images 3"* ]] || fail "not three pictures: $(look crates.glb)"
for f in $(grep map_Kd new.mtl | cut -d' ' -f2); do [[ -s "$f" ]] || fail "no $f beside new.obj"; done
[[ "$(grep -c map_Kd new.mtl)" == 3 ]] || fail "not three pictures: $(cat new.mtl)"
said="$(do_it new.obj --do "dump")"; hasnt 'item "Close"'
cmp -s "$root/BeeModel/exchange/samples/tiles.png" new_tiles.png || fail "a picture isn't as it was"
echo "ok: pictures"

# What moves is in a GLB frame by frame, by keys and as it falls.
do_it moving --do "run file.export path=film.glb" >/dev/null; do_it falling --do "run file.export path=falls.glb" >/dev/null
[[ "$(look film.glb)" == "animations 1 "* && "$(look falls.glb)" == "animations 1 "* ]] || fail "nothing moves: $(look film.glb) / $(look falls.glb)"
at() { grep '"Lift"\|"Sweeper"' <<<"$(do_it "$@" --do "run time.go to=40; run scene.list")" | sed 's/ faces.*//' | sort; }
python3 -I - "$(at moving)" "$(at film.glb)" <<'P' || fail "it moves otherwise when it is read again"
import re, sys
a, b = [[float(x) for x in re.findall(r"-?\d+\.\d+", s)] for s in sys.argv[1:]]
assert len(a) == len(b) == 18 and all(abs(x - y) < 0.01 for x, y in zip(a, b)), (a, b)
P
# Blender's own file, from the command line, with its picture, light and camera.
said="$(do_it "$root/BeeModel/gltf/samples/toys.glb" --do "dump; run scene.list; key ctrl+s; type ~/toys; key Enter; title")"
hasnt 'item "Close"'; hasnt '"Cube"'; has '"Small crate" at=-1.800,0.100,1.900'; has '"Camera"'; has "toys.bee - BeeModel"
echo "ok: what moves, and a GLB from Blender"

# Somebody for a game: bones, a movement for each of its actions, and a face; from the page, which keeps how it was done, and by a command.
said="$(do_it --preferences "$HOME/games" --do "run character.add like=Mika; click File; click Export…; click Kind; click GLB; click Objects; click Selected; click Movement; click Each ready action; click Bones; click Mixamo; type hero; dump; key Enter; dump")"
has 'menu "Movement" Each ready action'; has 'menu "Bones" Mixamo'; [[ -f hero.glb ]] || fail "hero.glb isn't there: $said"
do_it --do "run character.add like=Mika; run file.export path=two.glb objects=Selected clips=Walk,Wave" >/dev/null
parts() { python3 -I -c 'import json, struct, sys
d = open(sys.argv[1], "rb").read(); j = json.loads(d[20:20 + struct.unpack_from("<I", d, 12)[0]]); n = j["nodes"]
print(len(j["skins"]), len(j["skins"][0]["joints"]), ",".join(a["name"] for a in j["animations"]), any("mixamorig:Hips" == x.get("name") for x in n), "BlinkLeft" in str(j["meshes"]))' "$1"; }
[[ "$(parts two.glb)" == "1 17 Walk,Wave False True" ]] || fail "not its bones, two movements and a face: $(parts two.glb)"
[[ "$(parts hero.glb)" == "1 17 "*Walk*Laugh*" True True" ]] || fail "not every movement, with Mixamo's names: $(parts hero.glb)"
said="$(do_it two.glb --do "run scene.list; try file.export path=x.glb clips=Moonwalk")"; has '"Mika Top"'; has "there is no ready action Moonwalk"
echo "ok: somebody for a game"

# For a 3D printer, in two colours, and what it would make badly; and for a phone.
said="$(do_it print --do "run file.export path=coaster.3mf bed=180,180,180; try file.export path=no.3mf fit=true; run file.export path=coaster.usdz")"; has "say how much room the printer has too"
python3 -I - <<'P' || fail "the 3MF or the USDZ isn't as it should be"
import re, zipfile
z = zipfile.ZipFile("coaster.3mf"); assert z.testzip() is None
m = z.read("3D/3dmodel.model").decode(); c = z.read("Metadata/Slic3r_PE_model.config").decode()
v = [[float(x) for x in t] for t in re.findall(r'<vertex x="([^"]+)" y="([^"]+)" z="([^"]+)"', m)]
low, high = [min(p[k] for p in v) for k in range(3)], [max(p[k] for p in v) for k in range(3)]
# In millimetres, in the middle of the bed and on it; one thing, whose place is in its points.
assert all(abs(a - b) < 0.02 for a, b in zip(low + high, [44, 44, 0, 136, 136, 8.1])), (low, high)
assert m.count("<object ") == 1 and m.count("displaycolor=") == 2 and "transform=" not in m and c.count("<volume ") == 13
z = zipfile.ZipFile("coaster.usdz"); assert z.testzip() is None and z.infolist()[0].filename == "model.usda"
d = open("coaster.usdz", "rb").read()
for i in z.infolist(): assert i.compress_type == 0 and (i.header_offset + 30 + sum(int.from_bytes(d[i.header_offset + k:i.header_offset + k + 2], "little") for k in (26, 28))) % 64 == 0
assert z.read("model.usda").decode().count("def Mesh ") == 13
P
said="$(do_it coaster.3mf --do "run scene.list; try file.export path=x.3mf bed=60,60,60; wait 1")"; has '"Wing.L"'
[[ "$(grep -c ' at=' <<<"$said")" == 13 ]] || fail "not its thirteen parts: $said"
echo "ok: for a 3D printer and for a phone"
