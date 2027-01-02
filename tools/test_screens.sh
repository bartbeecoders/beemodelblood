#!/usr/bin/env bash
# Areas of BeeModel in windows of their own on a second monitor, which has one and a half pixels in a point: in a headless Sway with two,
# where a pointer goes from one window to the other. Leaves its pictures in build/. Needs what tools/deps_ubuntu.sh installs.
set -euo pipefail
cd "$(dirname "$0")/.."
model="$PWD/build/beemodel"
fail() { echo "FAIL: $*" >&2; exit 1; }
# Waits up to ten seconds for a command to succeed.
soon() { for _ in $(seq 100); do "$@" >/dev/null 2>&1 && return; sleep 0.1; done; fail "in vain: $*"; }
colours() { convert "$1" -crop "$2" +repage -format %k info:; }
differs() { [[ "$(compare -metric AE "$1" "$2" null: 2>&1 || true)" -gt "${3:-10000}" ]]; }

p=wlr-virtual-pointer-unstable-v1
wayland-scanner client-header tools/pointer/$p.xml build/$p.h; wayland-scanner private-code tools/pointer/$p.xml build/$p.c
"${CC:-clang-19}" -std=gnu23 -Wall -Wextra -Ibuild build/$p.c tools/pointer/pointer.c -lwayland-client -o build/pointer_screens
run="$(mktemp -d)"; app_pid=0
export XDG_STATE_HOME="$run/state" XDG_RUNTIME_DIR="$run" WLR_BACKENDS=headless WLR_HEADLESS_OUTPUTS=2 WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1
cat >"$run/config" <<'C'
output HEADLESS-1 mode 1400x900 position 0 0
output HEADLESS-2 mode 1800x1200 position 1400 0 scale 1.5
output * bg #000000 solid_color
default_border none
focus_follows_mouse no
for_window [title=" - BeeModel$"] floating enable
for_window [title="^(\* )?[a-zA-Z]*(\.bee)? - BeeModel$"] resize set 1280 800, move absolute position 0 0
for_window [title="^(Outliner|3D View|Properties).* - BeeModel$"] resize set 900 600, move absolute position 1500 50
C
sway --unsupported-gpu -c "$run/config" >build/sway_screens.log 2>&1 & sway_pid=$!
trap 'kill $app_pid $sway_pid 2>/dev/null || true; wait 2>/dev/null || true; rm -rf "$run"' EXIT
soon compgen -G "$run/wayland-?"; soon compgen -G "$run/sway-ipc.*"
WAYLAND_DISPLAY="$(basename "$(ls -d "$run"/wayland-? | head -1)")"; SWAYSOCK="$(ls "$run"/sway-ipc.*)"; export WAYLAND_DISPLAY SWAYSOCK
point() { build/pointer_screens 2600 900 "$@"; }
named() { swaymsg -t get_tree | grep -q "\"$1 - BeeModel\""; }
no() { ! named "$1"; }
kept() { grep -q "$1" "$run/layout"; }
lacks() { ! kept "$1"; }
main() { grim -o HEADLESS-1 "build/$1.png"; }
second() { grim -o HEADLESS-2 "build/$1.png"; }
"$model" --layout "$run/layout" --preferences "$run/preferences" & app_pid=$!
soon named Untitled; sleep 2
main screens_before
# The button in the head of the 3D view.
point move 859 42 down up wait 500
soon named "3D View"; sleep 2
second screens_view; main screens_main
[[ "$(colours build/screens_view.png 1200x700+200+150)" -gt 500 ]] || fail "there is no model in the second window"
differs build/screens_before.png build/screens_main.png || fail "the main window still has the view"
soon kept '^window 1 .* 3D_View | 1 beside 0.75 first 2 3 | Modeling'
echo "ok: the 3D view is in a window on the second monitor"
# Turned there, and only there.
point move 1950 400 middown move 2000 420 move 2080 440 midup wait 300; sleep 1
second screens_turned; main screens_main_2
differs build/screens_view.png build/screens_turned.png || fail "a drag in the second window did not turn the model"
! differs build/screens_main.png build/screens_main_2.png 2000 || fail "the main window changed by a turn in the other"
echo "ok: a drag turns it there"
# A name chosen in the main window's list is outlined in the other, and a drag that leaves a window doesn't touch what is in the other.
point move 300 91 down up wait 500; sleep 1
second screens_chosen
differs build/screens_turned.png build/screens_chosen.png 500 || fail "a choice in the main window isn't seen in the other"
point move 2000 62 wait 300 move 640 600 down move 1000 600 move 2000 400 up wait 300; sleep 1
second screens_after
! differs build/screens_chosen.png build/screens_after.png 3000 || fail "a drag from the main window did something in the other"
echo "ok: the windows show the same scene, and a drag belongs to one of them"
# Keys go to the window that is in front.
point move 2200 560 down up wait 1500 & pointer_pid=$!
sleep 1; wtype -s 100 -k a -s 100; wait $pointer_pid; sleep 1
second screens_keys
differs build/screens_after.png build/screens_keys.png 500 || fail "a key in the second window did nothing"
echo "ok: keys reach the second window"
# Closed by the desktop: the view is back. Then the list by dragging its head over to the other monitor, and ended with both.
swaymsg '[title="^3D View - BeeModel$"] kill' >/dev/null
soon no "3D View"; sleep 1.5; main screens_back
soon lacks '^window'
[[ "$(colours build/screens_back.png 900x700+10+80)" -gt 500 ]] || fail "the view isn't back in the main window"
point move 1090 42 down move 1100 60 move 1300 200 move 1900 300 up wait 500
soon named Outliner; sleep 1.5; second screens_list
[[ "$(colours build/screens_list.png 400x200+150+110)" -gt 20 ]] || fail "the list isn't in the second window"
echo "ok: closed it goes back, and a dragged head makes a window too"
wtype -M ctrl -s 100 -k q -s 100 -m ctrl; sleep 1
if kill -0 $app_pid 2>/dev/null; then
    # Something was changed, and it asks.
    main screens_asks; kill $app_pid; fail "it did not end"
fi
wait $app_pid || fail "it ended with an error"
"$model" --layout "$run/layout" --preferences "$run/preferences" & app_pid=$!
soon named Outliner; soon named Untitled; sleep 1.5; second screens_again
[[ "$(colours build/screens_again.png 400x200+150+110)" -gt 20 ]] || fail "the second window isn't there the next time"
swaymsg '[title="^Untitled - BeeModel$"] kill' >/dev/null
gone() { ! kill -0 $app_pid 2>/dev/null; }
soon gone; wait $app_pid || fail "it ended with an error"
echo "ok: the windows are there the next time, and go with the main one"
