#!/usr/bin/env bash
# Tries drafts, which are drawn without following rays, in pictures and films, by scripts, without a window.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: $*" >&2; exit 1; }
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME
trap 'rm -rf "$HOME"' EXIT
cd "$HOME"
do_it() { timeout 170 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "'$1' in: $said"; }
same() { cmp -s "$1" "$2"; }
apart() { ffmpeg -hide_banner -i "$1" -i "$2" -lavfi psnr -f null - 2>&1 | grep -o 'average:[a-z0-9.]*' | cut -d: -f2; }

# A cartoon, in a room with several lights: as a draft, as one again, and by rays.
small='run render.set width=320 height=180 samples=16 noise=0 denoise=false'
said="$(do_it cartoon --do "$small; run render.start quality=Draft; run render.save path=~/a.png; run render.set quality=Draft; run render.start; run render.save path=~/b.png; run render.start quality=Final device=CPU; run render.told; run render.save path=~/c.png")"
has 'as a draft'; has 'Rendering 320 × 180'
for f in a b c; do [[ -s $f.png ]] || fail "there is no $f.png: $said"; done
same a.png b.png || fail "asked for once, a draft is another picture than as a setting"
! same a.png c.png || fail "a draft is made by rays"
if command -v ffmpeg >/dev/null; then
    psnr="$(apart a.png c.png)"
    awk "BEGIN { exit !($psnr > 28) }" || fail "a draft of a cartoon looks otherwise: $psnr dB"
    echo "ok: a draft of a cartoon looks as rays make it ($psnr dB)"
fi

# In the window, and in a file.
said="$(do_it draft --size 1500x1100 --do 'wait 1; run app.tab name=Render; wait 1; dump; click Made as; wait 1; click Final; wait 1; dump; run edit.undo; wait 1; key ctrl+s; type ~/s; key Enter; wait 1')"
has 'menu "Made as" Draft'; has 'menu "Made as" Final'
said="$(do_it s.bee --size 1500x1100 --do 'wait 1; run app.tab name=Render; wait 1; dump; run render.set quality=Final; key ctrl+s; wait 1')"
has 'menu "Made as" Draft'
said="$(do_it s.bee --size 1500x1100 --do 'wait 1; run app.tab name=Render; wait 1; dump')"
has 'menu "Made as" Final'
said="$(do_it --do 'run render.set quality=Best')"; has 'Draft'
echo "ok: Properties shows and changes it, and a file keeps it"

# Films: with motion blur, and with the shots of both kinds beside each other.
said="$(do_it blur --do "$small; run render.film path=~/m.png start=43 end=43 quality=Draft; run render.film path=~/n.png start=43 end=43 device=CPU; run film.motion blur=0; run render.film path=~/o.png start=43 end=43 quality=Draft; run shot.set name=\"With motion blur\" blur=0; run render.film path=~/p.png start=43 end=43 quality=Draft")"
has ', as a draft'
for f in m n o p; do [[ -s $f/${f}_0043.png ]] || fail "there is no frame $f: $said"; done
! same m/m_0043.png p/p_0043.png || fail "a draft smears nothing"
if command -v ffmpeg >/dev/null; then
    psnr="$(apart m/m_0043.png n/n_0043.png)"
    awk "BEGIN { exit !($psnr > 28) }" || fail "a draft with motion blur looks otherwise: $psnr dB"
    tiny='run render.set width=64 height=36 samples=2 noise=0 denoise=false; run shot.remove name="Running along"; run shot.remove name="On every second frame"; run shot.remove name="Round to Mika"'
    said="$(do_it blur --do "$tiny; run render.film path=~/f.mp4 device=CPU; run render.film path=~/f.mp4 quality=Draft replace=true; run render.told")"
    hasnt 'were there already'
    [[ -d f.parts && -d f.draft.parts ]] || fail "the shots of a draft aren't kept apart: $(ls)"
    said="$(do_it blur --do "$tiny; run render.film path=~/f.mp4 device=CPU replace=true; run render.told; run render.film path=~/f.mp4 quality=Draft replace=true; run render.told")"
    [[ "$(grep -c 'no shot looks otherwise than before' <<<"$said")" -ge 2 ]] || fail "a draft undoes the shots of the final film: $said"
    echo "ok: films are made as drafts, smeared as by rays ($psnr dB), and keep their shots beside the final ones"
fi

# By the graphics card, which here only does it when asked to: rays are followed, and it looks as Final.
small='run render.set width=160 height=90 samples=16 noise=0'
said="$(do_it cartoon --do "$small; run render.start quality=Draft; run render.told; run render.save path=~/q.png; run render.start quality=Draft device=GPU; run render.told; run render.save path=~/r.png; run render.start quality=Draft; run render.save path=~/s.png; run render.start quality=Final device=CPU; run render.save path=~/t.png")"
if grep -q 'on the graphics card' <<<"$said"; then
    [[ "$(grep -c 'on the graphics card' <<<"$said")" == 1 ]] || fail "a slow card makes drafts without being asked: $said"
    same q.png s.png || fail "a draft by the card changes the next one by the processor"
    ! same q.png r.png || fail "the card's draft is the drawn one"
    if command -v ffmpeg >/dev/null; then
        psnr="$(apart r.png t.png)"
        awk "BEGIN { exit !($psnr > 32) }" || fail "a draft by the card looks otherwise than Final: $psnr dB"
        # A film: all of it again when another makes it, and nothing when the same does.
        few="run render.set width=64 height=36 samples=2 noise=0; $(for n in "The garden" "The flower" "Oh!"; do echo "run shot.remove name=\"$n\"; "; done)run shot.set name=\"In the hive\" end=160"
        said="$(do_it film --do "$few; run render.film path=~/g.mp4 quality=Draft; run render.told; run render.film path=~/g.mp4 quality=Draft device=GPU replace=true; run render.told")"
        hasnt 'no shot looks otherwise than before'
        said="$(do_it film --do "$few; run render.film path=~/g.mp4 quality=Draft device=GPU replace=true; run render.told")"
        has 'no shot looks otherwise than before'
        echo "ok: the graphics card makes drafts that look as Final ($psnr dB), and films of them"
    fi
fi
