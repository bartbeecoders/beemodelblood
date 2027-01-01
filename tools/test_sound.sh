#!/usr/bin/env bash
# Tries sound in BeeModel by scripts, without a window: effects and music as blocks, lines that are spoken, and films with sound. Needs ffmpeg.
# What speaks here is a stand-in, which only hums: the true voices are 0.4 GB. BEE_VOICES=/their/folder tries those as well.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
true_voices="${BEE_VOICES:-}"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
export BEE_VOICES="$HOME/none"
do_it() { timeout 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
probe() { ffprobe -v error -show_entries "$1" -of csv=p=0 "$2" | tr '\n' ' '; }
size=(--size 1600x1000)

mkdir -p "$HOME/voices/engine/bin" "$HOME/voices/kokoro"
touch "$HOME/voices/kokoro/voices.bin" "$HOME/voices/kokoro/model.onnx"
cat >"$HOME/voices/engine/bin/sherpa-onnx-offline-tts" <<'P'
#!/usr/bin/env python3
# Hums a twentieth of a second for each letter, and notes what it was asked.
import math, os, struct, sys, wave
to = next(a.split("=", 1)[1] for a in sys.argv if a.startswith("--output-filename="))
open(os.path.join(os.path.dirname(__file__), "asked"), "a").write(" ".join(sys.argv[1:]) + "\n")
print("some words\n" * 3000)
f = wave.open(to, "wb"); f.setnchannels(1); f.setsampwidth(2); f.setframerate(24000)
f.writeframes(b"".join(struct.pack("<h", int(9000 * math.sin(i * 0.05))) for i in range(1200 * len(sys.argv[-1])))); f.close()
P
chmod +x "$HOME/voices/engine/bin/sherpa-onnx-offline-tts"
asked="$HOME/voices/engine/bin/asked"
ffmpeg -v error -f lavfi -i "sine=440:duration=2:sample_rate=22050" "$HOME/beep.wav"
ffmpeg -v error -f lavfi -i "sine=220:duration=3" "$HOME/hum.mp3"

said="$(do_it voices "${size[@]}" --do "wait 1; dump; run sound.list; run voice.list; run render.film path=$HOME/all.wav")"
has 'place "Sound A tune" 1 510'; has 'sound="Pling" track=Scene start=379'; has 'who="Otto" name=George'
[[ "$(probe stream=codec_name,sample_rate,channels,duration "$HOME/all.wav")" == "pcm_s16le,48000,2,21.250000 " ]] || fail "the sound isn't as long as the film: $said"
do_it voices "${size[@]}" --do "wait 1; key ctrl+s; type $HOME/kept; key Enter; wait 1" >/dev/null
do_it "$HOME/kept.bee" --do "wait 1; run render.film path=$HOME/kept.wav" >/dev/null
cmp "$HOME/all.wav" "$HOME/kept.wav" || fail "its file doesn't sound the same"
echo "ok: a film whose lines are spoken, and its sound alone"

# From files, by dragging and by the menu; and what came of it is taken back.
said="$(do_it voices "${size[@]}" --do "wait 1; run file.sound path=$HOME/hum.mp3 track=Film start=100; bench 3; run sound.list; run file.sound path=$HOME/beep.wav track=Scene start=20 loud=0.5; bench 3; run sound.list; run file.sound path=$HOME/none.wav; bench 3; dump")"
has 'sound="hum.mp3" track=Film start=100 end=17'; has 'sound="beep.wav" track=Scene start=20 end=67 loud=0.5'
said="$(do_it voices "${size[@]}" --do "wait 1; move 400 815; press left; move 420 815; move 509 815; release left; wait 1; run sound.list; dump; key ctrl+z; wait 1; run sound.list; move 1262 815; press left; move 1200 815; move 1100 815; release left; wait 1; run sound.list; key x; wait 1; run sound.list; key ctrl+z; run sound.list")"
starts="$(grep -oE 'sound="A tune" track=Film start=[0-9]+ end=[0-9]+' <<<"$said" | grep -oE 'start.*' | tr '\n' ';')"
[[ "$starts" =~ ^"start=5"[0-9]\ end=5[5-9][0-9]\;"start=1 end=510;start=1 end=4"[0-9][0-9]\;"start=1 end=4" ]] || fail "dragging does something else: $starts"
[[ "$(grep -c 'A tune' <<<"$(grep '^id=' <<<"$said")")" == 4 ]] || fail "X doesn't take it away, or it doesn't come back: $said"
has 'slider "Loudness" 0.35'; has 'number "Fades out" 2.00'; has 'slider "Volume here" 0.80'
said="$(do_it voices "${size[@]}" --do 'wait 1; move 400 815; press left; release left; wait 1; click Fades out; key ctrl+a; type 1; key Enter; wait 1; run sound.list; move 400 815; press right; release right; wait 1; click Remove it; wait 1; dump; run sound.list')"
has 'fall=1'; [[ "$(grep -c 'sound="A tune"' <<<"$said")" == 1 ]] || fail "the menu doesn't take it away: $said"
echo "ok: sounds from files, dragged, changed, taken away and brought back"

said="$(do_it faces "${size[@]}" --do 'wait 1; run voice.speak all=true')"
has "./run.sh get-voices"
export BEE_VOICES="$HOME/voices"
said="$(do_it faces "${size[@]}" --do "wait 1; run voice.set who=Otto name=Lewis pitch=-3; run voice.speak all=true; run shot.list; run render.film path=$HOME/spoken.wav; run voice.speak all=true; run shot.set name=Crumbs lines=\"Mika: Crumbs!\"; run voice.speak name=Crumbs; key ctrl+z; wait 1; run action.list who=Mika")"
has "5 lines are being spoken"; has 'words="There are crumbs in your moustache!"'; hasnt 'words="Crumbs!"'
[[ "$(wc -l <"$asked")" == 6 ]] || fail "not only what is new is spoken: $(cat "$asked")"
grep -q -- "--sid=2[0-9] .*Cookie" "$asked" || fail "Otto has another voice: $(cat "$asked")"
[[ "$(probe format=duration "$HOME/spoken.wav" | cut -d. -f1)" -ge 16 ]] || fail "the shots didn't get longer: $said"
echo "ok: lines are spoken, each once, and the shots wait for them"
: >"$asked"
said="$(do_it script "${size[@]}" --do 'wait 1; reveal Say all the lines; click Say all the lines; wait 1; dump')"
[[ -s "$asked" ]] || fail "the Script doesn't have them spoken: $said"
echo "ok: the Script has them spoken too"

# Atlas, here one that hums too: it is chosen in the settings, kept, and speaks for whom nobody chose a voice.
mkdir -p "$HOME/small/atlas"
touch "$HOME/small/atlas/"{weights.bin,front.bin,size.txt}
cat >"$HOME/small/atlas/atlas" <<'P'
#!/usr/bin/env python3
import math, os, struct, sys
n = struct.unpack("<I", sys.stdin.buffer.read(4))[0]
text = sys.stdin.buffer.read()
assert len(text) == n and sys.argv[2] == sys.argv[1] + "/front.bin"
open(sys.argv[1] + "/asked", "ab").write(text + b"\n")
for k in range(n):
    sys.stdout.buffer.write(struct.pack("<I", 2400) + b"".join(struct.pack("<h", int(9000 * math.sin((k * 1200 + i) * 0.05))) for i in range(1200)))
sys.stdout.buffer.write(bytes(4))
P
chmod +x "$HOME/small/atlas/atlas"
export BEE_VOICES="$HOME/small"
said="$(do_it faces "${size[@]}" --preferences "$HOME/prefs" --do "wait 1; bench 2; click Edit; click Settings…; wait 1; reveal Voices; click Voices; click Atlas TTS; wait 1; dump; run voice.list; run voice.speak all=true; run render.film path=$HOME/small.wav; run film.credits; run voice.all with=Kokoro; run voice.list; run voice.speak all=true")"
has 'menu "Voices" Atlas TTS'; has 'who="Otto" name=Atlas'; has "5 lines are being spoken"; has "Atlas TTS by devpatel19"; has 'who="Otto" name=George'; has "./run.sh get-voices brings them"
[[ "$(wc -l <"$HOME/small/atlas/asked")" == 5 ]] || fail "not all is spoken: $(cat "$HOME/small/atlas/asked")"
grep -qx "speech Atlas" "$HOME/prefs" || fail "the choice isn't kept"
[[ "$(ls -A "$HOME/small")" == atlas ]] || fail "something was left behind: $(ls -A "$HOME/small")"
said="$(do_it faces "${size[@]}" --preferences "$HOME/prefs" --do "wait 1; bench 2; run voice.list")"
has 'who="Otto" name=Atlas'
echo "ok: Atlas is chosen in the settings, kept, and speaks"
export BEE_VOICES="$HOME/voices"

# Films: what is heard is as long as what is seen, and a part of it has the sound of that part.
small='wait 1; run render.set width=160 height=90 samples=1'
do_it voices --do "$small; run render.film path=$HOME/a.mp4 start=80 end=103" >/dev/null &
do_it voices --do "$small; run render.film path=$HOME/b.webm start=20 end=31" >/dev/null &
do_it voices --do "$small; run render.film path=$HOME/c.gif start=20 end=22; run render.film path=$HOME/d.png start=20 end=22" >/dev/null &
wait
[[ "$(probe stream=codec_name,sample_rate "$HOME/a.mp4")" == "h264 aac,48000 " ]] || fail "the MP4 has $(probe stream=codec_name,sample_rate "$HOME/a.mp4")"
[[ "$(probe stream=codec_name,sample_rate "$HOME/b.webm")" == "vp9 opus,48000 " ]] || fail "the WebM has $(probe stream=codec_name "$HOME/b.webm")"
[[ "$(probe stream=codec_name "$HOME/c.gif")" == "gif " && -s "$HOME/d/d.wav" && "$(ls "$HOME"/d/*.png | wc -l)" == 3 ]] || fail "no GIF, or no sound beside the pictures"
[[ "$(probe format=duration "$HOME/d/d.wav")" == "0.125000 " ]] || fail "the sound beside the pictures is longer than those"
! compgen -G "$HOME/*.part*" || fail "something was left behind"
python3 -I - "$HOME" <<'P'
import struct, subprocess, sys
def heard(f):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-ac", "1", "-ar", "8000", "-f", "s16le", "-"], capture_output=True, check=True).stdout
    return struct.unpack("<%dh" % (len(b) // 2), b)
whole = heard(sys.argv[1] + "/all.wav")
for name, first, long in ("a.mp4", 80, 1.0), ("b.webm", 20, 0.5):
    part = heard(sys.argv[1] + "/" + name)
    assert abs(len(part) / 8000 - long) < 0.03, f"{name} is heard for {len(part) / 8000} s"
    a = part[400:3600]; at = int((first - 1) / 24 * 8000) + 400
    def like(o):
        b = whole[at + o:at + o + len(a)]
        return sum(x * y for x, y in zip(a, b)) / (sum(x * x for x in a) * sum(x * x for x in b)) ** 0.5
    best = max(range(-400, 401), key=like)
    assert abs(best) <= 8 and like(best) > 0.8, f"{name} is {best / 8} ms late, and {like(best):.2f} like it"
P
echo "ok: MP4, WebM, GIF and pictures with their sound, in time"

if [[ -x "$true_voices/engine/bin/sherpa-onnx-offline-tts" ]]; then
    export BEE_VOICES="$true_voices"
    said="$(do_it faces "${size[@]}" --do "wait 1; run voice.set who=Mika name=Siwis; run shot.set name=Crumbs lines=\"Mika: Bonjour, il y a des miettes dans ta moustache!\"; run voice.speak name=Crumbs; run render.film path=$HOME/true.wav start=121 end=170")"
    loud="$(ffmpeg -hide_banner -i "$HOME/true.wav" -af volumedetect -f null - 2>&1 | grep -oE 'max_volume: -[0-9]+' | grep -oE '[0-9]+$')"
    ((loud < 25)) || fail "nothing is heard: $said"
    echo "ok: the true voices speak, also French"
fi
if [[ -x "$true_voices/atlas/atlas" ]]; then
    export BEE_VOICES="$true_voices"
    do_it faces "${size[@]}" --do "wait 1; bench 2; run app.speech with=Atlas; run voice.speak all=true; run render.film path=$HOME/atlas.wav" >/dev/null
    loud="$(ffmpeg -hide_banner -i "$HOME/atlas.wav" -af volumedetect -f null - 2>&1 | grep -oE 'max_volume: -[0-9]+' | grep -oE '[0-9]+$')"
    ((loud < 25)) || fail "nothing is heard of the true Atlas"
    echo "ok: the true Atlas speaks"
fi
