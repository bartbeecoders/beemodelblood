#!/usr/bin/env bash
# Tries films in other languages and shapes, by scripts and without a window: the page Languages, commands and files, lines that are spoken, films and what YouTube gets, and the assistant
# (a stand-in for it, tools/fake_claude.py). What speaks here is a stand-in too, which only hums: BEE_VOICES=/their/folder has the true voices speak. The parts work at the same time, each in
# a folder of its own. Needs ffmpeg.
#
#   tools/test_languages.sh [PART...]    page, commands, speaking, films, assistant
set -euo pipefail
cd "$(dirname "$0")/.."
top="$PWD"; model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: ${part:-}: $*" >&2; exit 1; }
if (($# != 1)); then
    here="$(mktemp -d)"; trap 'rm -rf "$here"' EXIT
    (($#)) && parts=("$@") || parts=(page commands speaking films assistant)
    pids=()
    for p in "${parts[@]}"; do "$0" "$p" >"$here/$p" 2>&1 & pids+=($!); done
    bad=0
    for k in "${!parts[@]}"; do wait "${pids[k]}" || bad=1; cat "$here/${parts[k]}"; done
    exit $bad
fi
part="$1"
true_voices="${BEE_VOICES:-}"
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME
trap 'rm -rf "$HOME"' EXIT
export XDG_RUNTIME_DIR="$HOME/run" BEE_CHARACTERS="$HOME/lib" BEEMODEL_CLAUDE="$top/tools/fake_claude.py" FAKE_LOG="$HOME/log" BEE_VOICES="$HOME/none"
mkdir -m 700 "$XDG_RUNTIME_DIR"; touch "$FAKE_LOG"
cd "$HOME"
do_it() { timeout 150 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
is() { [[ "$(grep -cF -- "$2" <<<"$said")" == "$1" ]] || fail "not $1 times '$2' in: $said"; }
probe() { ffprobe -v error -show_entries "$1" -of csv=p=0 "$2" | tr '\n' ' '; }

case "$part" in
page)
    said="$(do_it languages --size 1420x900 --do 'bench 2; run language.show name=French; run shot.list; key ctrl+z; wait 1; run language.list; click Film in Dutch; wait 1; run language.list; run shot.list; click Film in English; wait 1; run language.list; dump')"
    has "C'était moi !"; has "The film is in French now"; is 1 "Dutch (nl), shown now"; has "Het was stil in de keuken"; is 2 "English (en), made in it, shown now"
    echo "ok: a click on a language shows the film in it, and undo goes back"
    said="$(do_it languages --size 1420x900 --do 'bench 2; click Line 1 of Crumbs in Dutch; key ctrl+a; type Kruimels!; click Title in Dutch; wait 1; run language.list name=nl; run language.list; run shot.set name=Crumbs lines="Mika: Crumbs, there!"; run language.list name=nl; bench 1; dump')"
    has 'line=1 words="Kruimels!"'; has "1 line isn't spoken"; has 'from: Crumbs, there!'; has "was translated from older words"; has "The words that this was translated from are others now."; has "It still fits"
    echo "ok: words are typed on the page, and it says what was translated from older ones"
    said="$(do_it film --size 1420x900 --do 'bench 2; run app.layout kind=Languages; bench 1; click Another language; click Polish; wait 1; run language.list; dump')"
    has "Polish (pl)"; has "Voices"
    said="$(do_it languages --size 2400x900 --do 'bench 2; click Language and shape; wait 1; click Upright; wait 1; run render.set; dump; click Language and shape; wait 1; click German; wait 1; run language.list; run render.shape to=Wide')"
    has "720"; has 'Part to the right'; has "German (de), shown now"
    echo "ok: a language is added, and the Film has a menu for language and shape"
    ;;
commands)
    said="$(do_it film --do 'run shot.list; run language.add name=Nederlands; run language.tell name=nl of=Title words="De bloem"; try language.tell name=nl shot=Nope words=x; try language.show name=Klingon; try language.show name=French; try language.add name=Dutch; run language.list; key ctrl+s; wait 1; type ~/film; key Enter; wait 1')"
    has 'no language "Klingon"'; has "the film isn't in French yet"; has "the film is in Dutch already"; has "Dutch (nl)"
    [[ -s film.bee ]] || fail "nothing was saved: $(ls)"
    said="$(do_it film.bee --do 'run language.list name=nl; run language.show name=nl; run language.list; run language.show name=en; run language.remove name=nl; run language.list')"
    has 'words="De bloem"'; has "Dutch (nl), shown now"; is 2 "English (en), made in it"; is 1 "Dutch (nl)"
    echo "ok: commands add, tell, show and take out languages, and a saved film has them"
    # There and back: the film is what it was.
    said="$(do_it languages --do 'run shot.list; run action.list who=Otto; run sound.list')"; was="$said"
    said="$(do_it languages --do 'run language.show name=fr; run language.show name=de; run render.shape to=Square; run language.show name=en; run render.shape to=Wide; run shot.list; run action.list who=Otto; run sound.list' | sed '1,/The picture is 1280 by 720/d')"
    [[ "$(grep -F '=' <<<"$was")" == "$(grep -F '=' <<<"$said")" ]] || fail "the film isn't as it was: $(diff <(echo "$was") <(echo "$said"))"
    echo "ok: through two languages and a square, and back, the film is what it was"
    ;;
speaking)
    mkdir -p voices/engine/bin voices/supertonic
    for f in duration_predictor.int8.onnx text_encoder.int8.onnx vector_estimator.int8.onnx vocoder.int8.onnx tts.json unicode_indexer.bin voice.bin; do touch "voices/supertonic/$f"; done
    cat >voices/engine/bin/sherpa-onnx-offline-tts <<'P'
#!/usr/bin/env python3
# Hums a twentieth of a second for each letter, and notes what it was asked.
import math, os, struct, sys, wave
to = next(a.split("=", 1)[1] for a in sys.argv if a.startswith("--output-filename="))
open(os.path.join(os.path.dirname(__file__), "asked"), "a").write(" ".join(sys.argv[1:]) + "\n")
f = wave.open(to, "wb"); f.setnchannels(1); f.setsampwidth(2); f.setframerate(44100)
f.writeframes(b"".join(struct.pack("<h", int(9000 * math.sin(i * 0.03))) for i in range(2205 * len(sys.argv[-1])))); f.close()
P
    chmod +x voices/engine/bin/sherpa-onnx-offline-tts
    asked=voices/engine/bin/asked; touch "$asked"
    tell='run language.add name=nl; run language.tell name=nl shot=Crumbs words="Er zitten kruimels in je snor, en dat weet je zelf het allerbeste van iedereen hier!"'
    said="$(do_it faces --do "wait 1; $tell; run language.speak name=nl")"
    has "./run.sh get-voices languages"
    [[ -n "$true_voices" ]] && export BEE_VOICES="$true_voices" || export BEE_VOICES="$HOME/voices"
    said="$(do_it faces --do "wait 1; run shot.list; $tell; run language.speak name=nl; run language.list; run language.show name=nl; run render.film path=$HOME/nl.wav; run shot.list; run language.show name=en; run shot.list; run language.speak name=nl")"
    has "Dutch (nl)"; hasnt "isn't spoken"
    if [[ -z "$true_voices" ]]; then
        grep -q -- "--lang=nl .*kruimels" "$asked" || fail "it isn't asked for Dutch: $(cat "$asked")"
        [[ "$(sort "$asked" | sed 's/--output-filename=[^ ]*//' | uniq -d)" == "" ]] || fail "something is spoken twice: $(cat "$asked")"
    fi
    [[ "$(grep '^"Crumbs"' <<<"$said" | sort -u | wc -l)" == 2 && "$(grep '^"Crumbs"' <<<"$said" | sed '2d' | sort -u | wc -l)" == 1 ]] || fail "the shot isn't longer in Dutch only: $said"
    [[ -s nl.wav ]] || fail "nothing is heard: $said"
    echo "ok: lines are spoken in their language, each once, and the shots wait for them only there"
    ;;
films)
    small='wait 1; run render.set width=128 height=72 samples=1'
    do_it languages --do "$small; run render.film path=$HOME/fr.mp4 language=fr shape=Upright quality=Draft start=120 end=127; run render.set; run language.list" >a &
    do_it languages --do "$small; run render.package path=$HOME/tube language=nl shape=Square quality=Draft; run language.list" >b &
    do_it languages --do "$small; run render.film path=$HOME/nl.wav language=nl; run render.film path=$HOME/en.wav; run language.show name=nl; run render.film path=$HOME/nl2.wav; try render.film path=$HOME/x.wav language=pl" >c &
    wait
    said="$(cat a b c)"
    [[ "$(probe stream=width,height fr.mp4)" == "72,128"* ]] || fail "the film isn't upright: $(probe stream=width,height fr.mp4) $(cat a)"
    is 2 "English (en), made in it, shown now"; has "the film isn't in Polish yet"
    cmp nl.wav nl2.wav || fail "a film in Dutch sounds other than the film when it is shown in Dutch"
    ! cmp -s nl.wav en.wav || fail "Dutch and English sound the same"
    [[ "$(cat tube/title.txt)" == "Het laatste koekje" && "$(cat tube/title.fr.txt)" == "Le dernier biscuit" && "$(cat tube/title.en.txt)" == "The last cookie" ]] || fail "the titles aren't right: $(head tube/title*)"
    grep -q "Es war still" tube/subtitles.de.srt && grep -q "Het was stil" tube/subtitles.srt && [[ ! -e tube/subtitles.nl.srt ]] || fail "the subtitles aren't right: $(ls tube)"
    grep -q "under Languages" tube/checklist.txt && grep -q "made by a computer" tube/description.txt || fail "the list or the credits lack something: $(cat tube/checklist.txt)"
    [[ "$(probe stream=width,height tube/*.mp4)" == "72,72"* ]] || fail "the film for YouTube isn't square: $(probe stream=width,height tube/*.mp4)"
    echo "ok: films in a language and a shape while the window shows another, and what YouTube gets of all languages"
    ;;
assistant)
    echo 'change {"step":"Translate","commands":[{"do":"language.tell","name":"pl","shot":"Crumbs","line":1,"words":"Masz okruszki w wasach!"},{"do":"language.tell","name":"pl","of":"Title","words":"Ostatnie ciastko"}]}' >script
    export FAKE_SCRIPT="$HOME/script"
    said="$(do_it languages --size 1420x900 --do 'bench 2; run language.add name=pl; run app.translate name=pl; wait 1; run assistant.wait; run language.list name=pl; dump')"
    grep -q Masz <<<"$said" || fail "$(cat "$FAKE_LOG")"; has 'of=Title words="Ostatnie ciastko"'
    grep -qF "from: There are crumbs" "$FAKE_LOG" || fail "the assistant wasn't told what there is: $(cat "$FAKE_LOG")"
    # What somebody else translated isn't replaced without a question.
    echo 'change {"step":"Translate","commands":[{"do":"language.tell","name":"nl","shot":"Crumbs","words":"Anders"}]}' >script
    said="$(do_it languages --size 1420x900 --do 'bench 2; run language.tell name=nl of=Title words=""; run app.translate name=nl background=true; wait 1; run app.ai_wait seconds=3; wait 1; run language.list name=nl; dump')"
    hasnt 'line=1 words="Anders"'; has "Accept"
    echo "ok: the assistant translates what isn't yet, and asks before it changes what was translated"
    ;;
*) fail "no such part" ;;
esac
