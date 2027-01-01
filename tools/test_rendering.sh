#!/usr/bin/env bash
# Makes pictures in BeeModel, by scripts without a window, and compares them with what beemodelrt makes of the same scenes.
#
#   tools/test_rendering.sh [quick | BEEMODELRT]    beemodelrt's checkout (../beemodelrt); `quick`: without comparing
#
# beemodelrt's code is built by rustc, as its own `./run.sh rust` does, so this needs no Rattle, and proves nothing about it.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp"; unset XDG_CONFIG_HOME
do_it() { (cd "$tmp" && timeout 120 "$model" "$@" 2>&1) || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
# How wide and high a PNG is, whether it is whole, and its mean from 0 to 255.
png() { python3 -I - "$1" <<'P'
import sys, zlib, struct
d = open(sys.argv[1], 'rb').read(); assert d[:8] == b'\x89PNG\r\n\x1a\n'; at = 8; z = b''
while at < len(d):
    n, k = struct.unpack('>I4s', d[at:at + 8]); b = d[at + 8:at + 8 + n]
    assert zlib.crc32(k + b) == struct.unpack('>I', d[at + 8 + n:at + 12 + n])[0]; at += 12 + n
    if k == b'IHDR': w, h = struct.unpack('>II', b[:8])
    if k == b'IDAT': z += b
z = zlib.decompress(z); assert len(z) == (w * 3 + 1) * h; total = 0
for y in range(h):
    r = z[y * (w * 3 + 1):(y + 1) * (w * 3 + 1)]; assert r[0] == 1; last = [0, 0, 0]
    for x in range(w * 3): last[x % 3] = (last[x % 3] + r[x + 1]) & 255; total += last[x % 3]
print(w, h, total // (w * h * 3))
P
}
small="run render.set width=160 height=90 samples=16"

said="$(do_it --still --do "$small; key F12; run render.told; reveal Save picture; click Save picture; reveal Save picture; click Save picture; dump; reveal Replace it; click Replace it; run render.set exposure=2; run render.save path=~/bright; run render.save path=~/bright.png; run render.told; run render.save path=/no/such/a.png; run render.told")"
has "160 × 90    16 of 16 samples"; hasnt "No lights"; has 'button "Replace it"'; has "/bright.png is there already"; has "there is no such folder"
read -r w h dark <<<"$(png "$tmp/Untitled.png")"; read -r _ _ bright <<<"$(png "$tmp/bright.png")"
[[ "$w $h" == "160 90" ]] && ((dark > 20 && bright > dark + 20)) || fail "the pictures: $w $h, $dark and $bright"
echo "ok: F12 makes a picture, and it is saved; another exposure changes it at once"

said="$(do_it --do "run render.set width=300 height=200; run render.size to=HD; try render.size percent=9000; try render.set samples=0; try render.set film=Filmic look=Punchy; key F11; click Look; click Punchy; click Take out the grain; dump; key ctrl+z; key ctrl+z; dump; key ctrl+s; type ~/set; key Enter; title")"
has "1280 by 853 pixels"; has "from 4 to 8192"; has "samples is from 1 to 65536"; has "Filmic has no look Punchy"; has 'menu "Look" Punchy'; has 'checkbox "Take out the grain" false'; has 'menu "Look" None'
said="$(do_it --do "run render.set width=77 height=55 samples=9 film=Standard; key ctrl+s; type ~/other; key Enter; title")"; has "other.bee"
said="$(do_it other.bee --do "key F11; dump")"; has 'number "Width" 77'; has 'number "Samples" 9'; has 'menu "Film" Standard'
echo "ok: settings are steps to undo, and are saved with the scene"

said="$(do_it --do "$small; run render.start; run render.told; shot a.ppm; key Escape; shot b.ppm; key F11; shot c.ppm; try render.stop")"
has "No lights in the scene"; has "nothing is being rendered"
cmp -s "$tmp/a.ppm" "$tmp/c.ppm" || fail "the picture isn't there any more"
! cmp -s "$tmp/a.ppm" "$tmp/b.ppm" || fail "Escape doesn't lead back to the scene"
echo "ok: a scene without lights and camera, and the way back"

# A view follows light on the graphics card, where that can, and shows what F12 makes.
crates="$PWD/BeeModel/exchange/samples/crates.obj"
said="$(do_it "$crates" --size 400x478 --do "run app.fill; run select.none; run view.grid; run render.set width=400 height=400 samples=100 bounces=4; run view.shading kind=Rendered; bench 2; dump; bench 160; shot view.ppm; key F12; run render.save path=~/view.png; dump")"
if grep -q "can't follow light" <<<"$said"; then echo "left out: this graphics card can't follow light"; else
    python3 -I - "$tmp/view.ppm" "$tmp/view.png" <<'P'
import sys, zlib, struct
d = open(sys.argv[1], 'rb').read()[-400 * 478 * 3:]
e = open(sys.argv[2], 'rb').read(); at = 8; z = b''
while at < len(e):
    n, k = struct.unpack('>I4s', e[at:at + 8]); z += e[at + 8:at + 8 + n] if k == b'IDAT' else b''; at += 12 + n
z = zlib.decompress(z); total = 0; many = 0
for y in range(120, 390):
    r = z[y * 1201 + 1:(y + 1) * 1201]; last = [0, 0, 0]
    for x in range(1200):
        last[x % 3] = (last[x % 3] + r[x]) & 255
        if x >= 90 * 3 and x < 390 * 3: total += abs(last[x % 3] - d[((y + 54) * 400) * 3 + x]); many += 1
assert total / many < 4, f'{total / many} of 255 off on average'
print(f'ok: a rendered view shows what F12 makes: {total / many:.2f} of 255 off on average')
P
fi
# A film: a picture of each frame, as F12 makes that frame. Those that are there stay.
film="run render.set width=160 height=91 samples=8 bounces=2"
said="$(do_it moving --do "$film; run render.film path=~/m.png start=20 end=22; run render.told; run render.film path=~/m.png start=19 end=23; run render.told; run time.go to=22; key F12; run render.save path=~/at22.png; try render.film path=~/m.txt; try render.film path=~/m.png start=9 end=3; run render.film path=~/no/m.mp4; run render.told")"
has "The film is ready: 3 pictures in $tmp/m"; has "The film is ready: 2 pictures in $tmp/m; 3 were there already"; has "has to end with .mp4"; has "the last frame comes before the first"; has "The film wasn't finished: there is no folder $tmp/no"
# Things bounce there, so what is heard lies beside the pictures; without bumps there are only the pictures.
[[ "$(ls "$tmp/m" | tr '\n' ' ')" == "m.wav m_0019.png m_0020.png m_0021.png m_0022.png m_0023.png " ]] || fail "the pictures of the film: $(ls "$tmp/m")"
do_it moving --do "$film; run sound.effects bumps=0; run render.film path=~/quiet.png start=19 end=20" >/dev/null
[[ "$(ls "$tmp/quiet" | tr '\n' ' ')" == "quiet_0019.png quiet_0020.png " ]] || fail "the pictures of the silent film: $(ls "$tmp/quiet")"
cmp "$tmp/m/m_0022.png" "$tmp/at22.png" || fail "a frame of the film isn't what F12 makes of it"
! cmp -s "$tmp/m/m_0020.png" "$tmp/m/m_0022.png" || fail "nothing moves in the film"
echo "ok: a film as pictures, which goes on where it was stopped"
if command -v ffmpeg >/dev/null; then
    said="$(do_it falling --do "$film; run render.film path=~/f.mp4 start=1 end=5; run render.told; run render.film path=~/f.mp4 start=1 end=5; run render.told; run render.film path=~/f.webm start=1 end=3; run render.film path=~/f.gif start=1 end=3; run render.film path=~/f.mkv start=1 end=3")"
    has "f.mp4 with 5 frames"; has "f.mp4 is there already: replace=true"
    for f in mp4:5:160x90 webm:3:160x90 gif:3:160x91 mkv:3:160x90; do IFS=: read -r end many size <<<"$f"
        got="$(ffmpeg -v error -i "$tmp/f.$end" -fps_mode passthrough -f framemd5 - </dev/null)"
        [[ "$(grep -vc '^#' <<<"$got")" == "$many" ]] && grep -qF "dimensions 0: $size" <<<"$got" || fail "f.$end: $got"
    done
    ! compgen -G "$tmp/.*.part" >/dev/null || fail "a part of a film is left"
    said="$(BEE_FFMPEG=/bin/false do_it falling --do "$film; run render.film path=~/g.mp4 start=1 end=3; run render.told")"
    has "The film wasn't finished: ffmpeg couldn't make it"; [[ ! -e "$tmp/g.mp4" ]] || fail "half a film is left"
    echo "ok: films as MP4, WebM, GIF and MKV"
else echo "left out: there is no ffmpeg here"; fi

# The graphics card makes the same pictures as the processor, also one after another in a film, with what bends and what lies on things.
off="$(cat <<'P'
import sys, zlib, struct
def read(p):
    d = open(p, 'rb').read(); at = 8; z = b''
    while at < len(d):
        n, k = struct.unpack('>I4s', d[at:at + 8]); b = d[at + 8:at + 8 + n]; at += 12 + n
        if k == b'IHDR': w, h = struct.unpack('>II', b[:8])
        if k == b'IDAT': z += b
    z = zlib.decompress(z); out = []
    for y in range(h):
        r = z[y * (w * 3 + 1) + 1:(y + 1) * (w * 3 + 1)]; last = [0, 0, 0]
        for x in range(w * 3): last[x % 3] = (last[x % 3] + r[x]) & 255; out.append(last[x % 3])
    return out
worst = 0
for a, b in zip(sys.argv[2::2], sys.argv[3::2]):
    a, b = read(a), read(b); assert len(a) == len(b); worst = max(worst, sum(abs(x - y) for x, y in zip(a, b)) / len(a))
assert worst < 1, f'{worst} of 255 off on average'
print(f'ok: {sys.argv[1]}: at most {worst:.4f} of 255 off on average')
P
)"
said="$(do_it --still --do "run render.set width=160 height=90 samples=16 turn=70; run file.sky path=\"$PWD/BeeModel/exchange/samples/sky_piz.exr\"; run render.start device=GPU; run render.told; run render.save path=~/gpu.png; run render.start device=CPU; run render.save path=~/cpu.png")"
if ! grep -q "on the graphics card" <<<"$said"; then echo "left out: this graphics card can't make pictures"; else
    for f in paint:1:2 bones:10:12 breaking:40:42; do IFS=: read -r scene a b <<<"$f"
        said="$(do_it "$scene" --do "$film; run render.film path=~/${scene}_gpu.png start=$a end=$b device=GPU; run render.told; run render.film path=~/${scene}_cpu.png start=$a end=$b device=CPU")"; has "The film is ready"
    done
    pairs=("$tmp/gpu.png" "$tmp/cpu.png"); for f in "$tmp"/*_gpu/*.png; do pairs+=("$f" "${f//_gpu/_cpu}"); done
    python3 -I -c "$off" "${#pairs[@]} pictures by the graphics card and the processor" "${pairs[@]}"
fi
[[ "${1:-}" != quick ]] || exit 0

rt="$(realpath "${1:-../beemodelrt}")"
[[ -f "$rt/BeeModel/render/src/film.rt" ]] || fail "no beemodelrt at $rt"
blood build bee_render_interop.main -o "$tmp/blood"
libs=(-L "$tmp")
for c in BeeUi/calc BeeUi/wire BeeUi/commands BeeUi/mcp BeeModel/files BeeModel/exchange BeeModel/physics BeeModel/scene BeeModel/render BeeModel/ops; do
    n="bee_$(basename "$c")"; mkdir "$tmp/$n"
    for f in "$rt/$c"/src/*.rt; do sed '/^#!\[\(dialect(Rust)\|never_panics\)\]$/d' "$f" > "$tmp/$n/$(basename "$f" .rt).rs"; done
    if [[ -d "$rt/$c/plain" ]]; then cp "$rt/$c"/plain/*.rs "$tmp/$n/"; fi
    rustc --edition 2024 -O -Awarnings --crate-type rlib --crate-name "$n" "$tmp/$n/lib.rs" "${libs[@]}" -o "$tmp/lib$n.rlib"
    libs+=(--extern "$n=$tmp/lib$n.rlib")
done
rustc --edition 2024 -O BeeModel/render_interop/rattle/picture.rs "${libs[@]}" -o "$tmp/rattle"
"$tmp/blood" still "$tmp/grain.bee" 480 270 32 0 0
"$tmp/blood" still "$tmp/calm.bee" 480 270 128 0.03 1
do_it --do "run render.set width=480 height=270 samples=32 film=Filmic look=\"High Contrast\" exposure=0.5; key ctrl+s; type ~/studio; key Enter; title" >/dev/null
do_it --still --do "run render.set width=270 height=480 samples=32 film=Standard gamma=1.2 sky=0.5,0.1,0.1 strength=2 bounces=2 denoise=false; key ctrl+s; type ~/red; key Enter; title" >/dev/null
# Pictures on things: by a map, and with holes, before something that glows.
python3 -I - "$tmp" <<'P'
import sys, zlib, struct
def part(k, b): return struct.pack('>I', len(b)) + k + b + struct.pack('>I', zlib.crc32(k + b))
rows = b''.join(b'\0' + b''.join(bytes([230, 90, 40, 255] if (x // 8 + y // 8) & 1 else [240, 235, 220, 60 if x > 32 else 255]) for x in range(64)) for y in range(64))
open(sys.argv[1] + '/dots.png', 'wb').write(b'\x89PNG\r\n\x1a\n' + part(b'IHDR', struct.pack('>IIBBBBB', 64, 64, 8, 6, 0, 0, 0)) + part(b'IDAT', zlib.compress(rows)) + part(b'IEND', b''))
open(sys.argv[1] + '/dots.mtl', 'w').write('newmtl dots\nKd 1 1 1\nmap_Kd dots.png\nnewmtl glow\nKd 0 0 0\nKe 6 5 4\nmap_Kd dots.png\n')
open(sys.argv[1] + '/dots.obj', 'w').write('mtllib dots.mtl\nvt 0 0\nvt 1 0\nvt 1 1\nvt 0 1\nusemtl dots\no Wall\nv 0 0 0\nv 2 0 0\nv 2 2 0\nv 0 2 0\nf 1/1 2/2 3/3 4/4\no Floor\nv -2 0 -2\nv 4 0 -2\nv 4 0 3\nv -2 0 3\nf 5 8 7 6\no Glow\nusemtl glow\nv -1 0.1 1\nv -0.5 0.1 1\nv -0.5 1 1\nv -1 1 1\nf 9/1 10/2 11/3 12/4\n')
P
do_it dots.obj --do "run view.all; run render.set width=480 height=270 samples=32 denoise=false; key ctrl+s; type ~/dots; key Enter; title" >/dev/null
# A photograph all around, turned, with a sun in it.
do_it --still --do "run render.set width=480 height=270 samples=32 bounces=3 denoise=false turn=70 strength=1.5; run file.sky path=\"$PWD/BeeModel/exchange/samples/sky_dwab.exr\"; key ctrl+s; type ~/sky; key Enter; title" >/dev/null
for f in grain calm studio red dots sky; do
    a="$("$tmp/blood" "$tmp/$f.bee" "$tmp/a.ppm" 2>&1)"; b="$("$tmp/rattle" "$tmp/$f.bee" "$tmp/b.ppm" 2>&1)"
    python3 -I - "$tmp/a.ppm" "$tmp/b.ppm" "$f: $a here, $b in beemodelrt" <<'P'
import sys
a, b = (open(p, 'rb').read() for p in sys.argv[1:3])
assert len(a) == len(b), 'other sizes'
off = [abs(x - y) for x, y in zip(a, b) if x != y]
assert len(off) < len(a) / 1000 and max(off, default=0) < 40, f'{len(off)} of {len(a)} differ, by up to {max(off, default=0)}'
print(f'ok: {sys.argv[3]}; {len(off)} of {len(a)} bytes differ, by up to {max(off, default=0)}')
P
done
