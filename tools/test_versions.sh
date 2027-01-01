#!/usr/bin/env bash
# Tries versions of a shot, by scripts and without a window: the page that shows them side by side, by commands and in files, by an AI from outside, and by the
# assistant (a stand-in for it, tools/fake_claude.py). The parts work at the same time, each in a folder of its own.
#
#   tools/test_versions.sh [PART...]    page, commands, ai, assistant
set -euo pipefail
cd "$(dirname "$0")/.."
top="$PWD"; model="$PWD/build/beemodel"
fail() { head -c 6000 <<<"FAIL: ${part:-}: $*" >&2; exit 1; }
if (($# != 1)); then
    here="$(mktemp -d)"; trap 'rm -rf "$here"' EXIT
    (($#)) && parts=("$@") || parts=(page commands ai assistant)
    pids=()
    for p in "${parts[@]}"; do "$0" "$p" >"$here/$p" 2>&1 & pids+=($!); done
    bad=0
    for k in "${!parts[@]}"; do wait "${pids[k]}" || bad=1; cat "$here/${parts[k]}"; done
    exit $bad
fi
part="$1"
HOME="$(mktemp -d)"; export HOME; unset XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME
trap 'rm -rf "$HOME"' EXIT
export XDG_RUNTIME_DIR="$HOME/run" BEE_CHARACTERS="$HOME/lib" BEEMODEL_CLAUDE="$top/tools/fake_claude.py" FAKE_LOG="$HOME/log"
mkdir -m 700 "$XDG_RUNTIME_DIR"; touch "$FAKE_LOG"
cd "$HOME"
do_it() { timeout 120 "$model" "$@" 2>&1 || true; }
has() { grep -qF -- "$1" <<<"$said" || fail "no '$1' in: $said"; }
hasnt() { ! grep -qF -- "$1" <<<"$said" || fail "there is '$1' in: $said"; }
is() { [[ "$(grep -cF -- "$2" <<<"$said")" == "$1" ]] || fail "not $1 times '$2' in: $said"; }

case "$part" in
page)
    said="$(do_it versions --size 1420x900 --do 'bench 12; shot a.ppm; run app.compare seconds=2; bench 8; shot b.ppm; dump')"
    has "Picture of From afar"; has "Picture of Close"; has "Picture of Jump for joy"
    # The lower half of the window: three pictures, all with something in them, that are others at another time.
    python3 -I - a.ppm b.ppm <<'P' || fail "the pictures aren't there"
import sys
def read(p):
    d=open(p,'rb').read(); at=0; got=[]
    while len(got)<4:
        end=at
        while d[end:end+1] not in (b' ',b'\n'): end+=1
        got.append(d[at:end]); at=end+1
    return int(got[1]),int(got[2]),d[at:]
w,h,a=read(sys.argv[1]); _,_,b=read(sys.argv[2])
wide=w-320
for k in range(3):
    seen=set(); other=0
    for y in range(int(h*.62),int(h*.74),4):
        for x in range(int(wide*(k+.2)/3),int(wide*(k+.8)/3),4):
            i=(y*w+x)*3; seen.add(a[i:i+3]); other+=a[i:i+3]!=b[i:i+3]
    print(k,len(seen),other)
    if len(seen)<40 or other<20: sys.exit(1)
P
    echo "ok: the versions of a shot are side by side, and at another time when asked"
    said="$(do_it versions --size 1420x900 --do 'bench 4; click Use; wait 1; run version.list; key ctrl+z; wait 1; run version.list; click Keep only; wait 1; run version.list; key ctrl+z; wait 1; run version.list; click Another version; wait 1; run version.list')"
    is 1 'version="Close" seconds=2.5 camera="Close-up of Mika" used=true'
    has 'No shot has more than one version'; has 'version="Version 4"'
    echo "ok: Use, Keep only and Another version do what they say, and undo takes it back"
    ;;
commands)
    said="$(do_it film --do 'run shot.go by=1; run version.add as=Close note="nearer"; run shot.camera view=Close-up; run shot.set seconds=9; run version.list; run version.use by=1; run shot.list; try version.use version=Nope; try version.add as=Close; run version.keep version=Close; run version.list; key ctrl+z; key ctrl+s; wait 1; type ~/film; key Enter; wait 1')"
    has 'version="Close" seconds=9'; has 'no version "Nope"'; has "No shot has more than one version"
    [[ -s film.bee ]] || fail "nothing was saved: $(ls)"
    said="$(do_it film.bee --do 'run version.list; run version.use name="The flower" version=Close; run version.list')"
    has 'note="nearer"'; is 2 "used=true"
    echo "ok: commands make, use and keep versions, and a saved film has them all"
    ;;
ai)
    timeout 90 "$model" versions --size 1200x800 --do 'run app.ai may=Edit; run app.ai_wait count=4; wait 1' >window 2>&1 & w=$!
    got="$(timeout 80 python3 -I "$top/tools/ai_client.py" "$model" <<<'check {"versions":"On the way"}
check {"versions":"The present","picture":false}
check {"versions":"The present"}
look {"film":true}' 2>&1)" || fail "the AI stopped: $got"
    wait $w || fail "the window: $(cat window)"
    said="$got"
    has "has only one version"; has "Jump for joy"; has "A row for each version, from above: From afar, Close, Jump for joy"; has "picture"
    echo "ok: an AI gets all versions of a shot in one picture, with what each is"
    ;;
assistant)
    said="$(do_it versions --size 1420x900 --do 'bench 2; click How else; type from below; click Ask the assistant; wait 1; run assistant.wait; dump')"
    has "Other versions of"
    grep -qF "from below" "$FAKE_LOG" || fail "the assistant wasn't asked: $(cat "$FAKE_LOG")"
    echo "ok: the assistant is asked for other versions on the page"
    ;;
*) fail "no such part" ;;
esac
