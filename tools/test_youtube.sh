#!/usr/bin/env bash
# Says in BeeModel where things come from, and makes the folder for YouTube, by scripts and without a window.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"; samples="$PWD/BeeModel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }

# A GLB as Sketchfab gives them, which says who made it, music that does too, and two pictures of one name.
python3 - "$samples/gltf/samples/toys.glb" toys.glb <<'P'
import json, struct, sys
d = open(sys.argv[1], 'rb').read()
n = struct.unpack('<I', d[12:16])[0]
j = json.loads(d[20:20 + n])
j['asset']['extras'] = {'author': 'Jo Bee (https://example.org/jo)', 'license': 'CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/)', 'source': 'https://example.org/toys', 'title': 'Wooden toys'}
b = json.dumps(j).encode()
b += b' ' * (-len(b) % 4)
rest = d[20 + n:]
open(sys.argv[2], 'wb').write(b'glTF' + struct.pack('<IIII', 2, 20 + len(b) + len(rest), len(b), 0x4e4f534a) + b + rest)
P
ffmpeg -v error -f lavfi -i "sine=440:d=2" -metadata title="Tip toe" -metadata artist="Ann Example" tune.mp3
mkdir a b; cp "$samples/exchange/samples/tiles.png" a/wood.png; cp "$samples/exchange/samples/lattice.png" b/wood.png

said="$(do_it --do "run file.import path=toys.glb; key Escape; run object.add kind=Cube name=One; run file.texture path=a/wood.png; run source.set of=Picture name=wood.png by=Tim licence=CC0; run object.add kind=Cube name=Two; run file.texture path=b/wood.png; run shot.add name=Only start=1 seconds=0.25 here=true; run file.sound path=tune.mp3 track=Film; bench 2; run source.list; run film.credits; key ctrl+s; type ~/toys; key Enter")"
has 'name="toys.glb" title="Wooden toys" by="Jo Bee (https://example.org/jo)" from="https://example.org/toys" licence="CC BY 4.0"'
has 'of=Picture id='; has 'name="wood.png" by="Tim" licence="CC0"'
has 'of=Picture name="wood 2.png"  To look at: Picture "wood 2.png": nobody said under which licence it is'
has 'name="tune.mp3" title="Tip toe" by="Ann Example"  To look at: Sound "tune.mp3"'
has '"Wooden toys" by Jo Bee (https://example.org/jo) (https://example.org/toys), CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/)'
has '"wood" by Tim, CC0'; hasnt '"Tip toe" by Ann'
was="$(grep '^of=' <<<"$said")"
said="$(do_it toys.bee --do "run source.list; title")"
[[ "$(grep '^of=' <<<"$said")" == "$was" ]] || fail "after opening: $said and not $was"
hasnt "* toys"
echo "ok: files say themselves where they are from, two pictures of one name aren't mixed up, and it is saved"

# In Properties: a licence is chosen, a name typed, and all of it taken back.
said="$(do_it toys.bee --do "run app.tab name=Film; reveal Source tune.mp3; click Source tune.mp3; reveal Licence; click Licence; click CC BY 3.0: the same, an older one; reveal Made by; click Made by; key ctrl+a; type Bo; key Enter; run source.list; key ctrl+z; key ctrl+z; run source.list; run source.set id=1 licence=\"CC BY-ND 4.0\"; run source.list")"
has 'title="Tip toe" by="Bo" licence="CC BY 3.0"'
[[ "$(grep -c 'title="Tip toe" by="Ann Example"  To look at' <<<"$said")" == 2 ]] || fail "not taken back: $said"
has "CC BY-ND 4.0 lets one share it only unchanged"
echo "ok: what is known of a thing is changed in Properties, and taken back"

# The folder. The film is as small as it can be; what goes with it is what matters.
small="run render.set width=64 height=36 samples=1"
said="$(do_it --do "$small; run character.add like=Pip name=Mika; run shot.add name=One start=1 seconds=0.25 here=true lines=\"Mika: (softly) Hello there!\"; run shot.add name=Two start=11 seconds=0.25; run shot.speak all=true; run film.set title=\"A <small>: film\" description=\"What happens?\"; key ctrl+s; type ~/small; key Enter; run film.thumbnail name=Two frame=12; run render.package; run render.told; run render.package; run render.told; dump")"
has "The film is ready for YouTube, in $HOME/small for YouTube. One thing to look at first: checklist.txt"
has "$HOME/small for YouTube is there already, with something in it: replace=true writes over what goes there"
has 'button "Write over it"'
d="small for YouTube"
[[ "$(ls "$d" | paste -sd'|')" == "A small film.mp4|checklist.txt|credits.txt|description.txt|subtitles.srt|thumbnail.jpg|title.txt" ]] || fail "in the folder: $(ls "$d")"
[[ "$(cat "$d/title.txt")" == "A ‹small›: film" && "$(cat "$d/description.txt")" == "What happens?" ]] || fail "texts: $(cat "$d"/*.txt)"
grep -qx "Hello there!" "$d/subtitles.srt" && ! grep -q softly "$d/subtitles.srt" || fail "subtitles: $(cat "$d/subtitles.srt")"
grep -q "take A small film.mp4" "$d/checklist.txt" && grep -q "made for kids" "$d/checklist.txt" || fail "$(cat "$d/checklist.txt")"
[[ "$(ffprobe -v error -select_streams v -count_frames -show_entries stream=codec_name,nb_read_frames -of csv=p=0 "$d/A small film.mp4")" == "h264,12" ]] || fail "the film: $(ffprobe -v error -show_streams "$d/A small film.mp4")"
[[ "$(ffprobe -v error -show_entries stream=codec_name,width,height -of csv=p=0 "$d/thumbnail.jpg")" == "mjpeg,1280,720" ]] || fail "the thumbnail"
# It is that frame, and not another one: the 8th of the film.
near() { ffmpeg -v info -i "$d/thumbnail.jpg" -i "$d/A small film.mp4" -lavfi "[1:v]select=eq(n\,$1),scale=1280:720:flags=lanczos,format=yuv420p[a];[0:v]scale=out_range=tv,format=yuv420p[b];[b][a]psnr" -frames:v 1 -f null - 2>&1 | grep -o 'average:[0-9.inf]*' | cut -d: -f2; }
awk -v x="$(near 7)" 'BEGIN { exit !(x == "inf" || x > 30) }' || fail "the thumbnail is of another frame: $(near 7)"
[[ -d small.parts && ! -e small.parts/film.mp4 && ! -e small.parts/film.mp4.jpg ]] || fail "left over: $(ls small.parts)"
echo "ok: the folder has the film, its thumbnail, subtitles and texts, and isn't written over"

# Again, with nothing said any more: the old subtitles go, the shots are taken from before, and what is the user's stays.
echo mine >"$d/notes.txt"
was="$(find small.parts -name '*.mp4' -printf '%P %T@\n' | sort)"
said="$(do_it small.bee --do "$small; run action.remove who=Mika all=true; run render.package replace=true; run render.told; run render.package path=$HOME/nowhere/x; run render.told")"
has "The film is ready for YouTube"; has "$HOME/nowhere"
[[ "$(cat "$d/notes.txt")" == mine ]] || fail "the user's own file"
[[ ! -e "$d/subtitles.srt" ]] || fail "old subtitles: $(cat "$d/subtitles.srt")"
# Their names say nothing of which shot they are, so one of the two has to be there as it was.
[[ -n "$was" && "$(comm -12 <(find small.parts -name '*.mp4' -printf '%P %T@\n' | sort) <(echo "$was") | wc -l)" == 1 ]] || fail "the shot that is as before was made again: $was"
said="$(do_it small.bee --do "$small; run render.package path=$HOME/small.bee; run render.told")"
has "small.bee"; hasnt "is ready for YouTube"
[[ -f small.bee ]] || fail "the scene's file"
echo "ok: made again it leaves out what is no more, and leaves the user's files alone"
