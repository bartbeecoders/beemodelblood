#!/usr/bin/env bash
# Tests the first window without a screen or a GPU: a picture without a window, then a real window in a
# headless Sway, where a pointer clicks the button and drags the slider and Escape closes it.
# Leaves its pictures in build/. Needs what tools/deps_ubuntu.sh installs.
set -euo pipefail
cd "$(dirname "$0")/.."
app="$PWD/build/first"
fail() { echo "FAIL: $*" >&2; exit 1; }
# The colour at x,y of a picture, as "r g b" of 0 to 255.
at() { convert "$1" -format "%[fx:round(255*p{$2}.r)] %[fx:round(255*p{$2}.g)] %[fx:round(255*p{$2}.b)]" info:; }
is() { local got; got="$(at "$1" "$2")"; [[ "$got" == "$3" ]] || fail "$1 at $2 is $got, not $3"; }
honey="242 178 26" light="255 209 89" dark="31 31 36" panel="48 48 56"

p=wlr-virtual-pointer-unstable-v1
wayland-scanner client-header tools/pointer/$p.xml build/$p.h; wayland-scanner private-code tools/pointer/$p.xml build/$p.c
"${CC:-clang-19}" -std=gnu23 -Wall -Wextra -Ibuild build/$p.c tools/pointer/pointer.c -lwayland-client -o build/pointer
"$app" --shot build/shot.ppm
is build/shot.ppm 128,68 "$honey"; is build/shot.ppm 100,172 "$honey"; is build/shot.ppm 300,172 "$dark"; is build/shot.ppm 700,400 "$dark"
echo "ok: a picture without a window"

run="$(mktemp -d)"; app_pid=0
export XDG_RUNTIME_DIR="$run" WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1
printf 'output HEADLESS-1 mode 1000x700 position 0 0\noutput * bg #000000 solid_color\ndefault_border none\nfor_window [app_id=".*"] floating enable, resize set 800 480, move absolute position 0 0\n' >"$run/config"
sway --unsupported-gpu -c "$run/config" >build/sway.log 2>&1 & sway_pid=$!
trap 'kill $app_pid $sway_pid 2>/dev/null || true; wait 2>/dev/null || true; rm -rf "$run"' EXIT
for _ in $(seq 100); do ls "$run"/wayland-? >/dev/null 2>&1 && ls "$run"/sway-ipc.* >/dev/null 2>&1 && break; sleep 0.1; done
WAYLAND_DISPLAY="$(basename "$(ls -d "$run"/wayland-? | head -1)")"; SWAYSOCK="$(ls "$run"/sway-ipc.*)"; export WAYLAND_DISPLAY SWAYSOCK
"$app" & app_pid=$!
for _ in $(seq 100); do swaymsg -t get_tree | grep -q '"Beemodel in Blood"' && break; sleep 0.1; done
sleep 1
grim build/window.png; is build/window.png 128,68 "$honey"; is build/window.png 54,118 "$panel"
echo "ok: a window"
build/pointer 1000 700  move 60 60 down up  move 208 172 down move 288 172 up  move 60 60 wait 1500 & pointer_pid=$!
sleep 1.3; grim build/clicked.png; wait $pointer_pid
is build/clicked.png 128,68 "$light"; is build/clicked.png 54,118 "$honey"; is build/clicked.png 72,118 "$panel"
is build/clicked.png 280,172 "$honey"; is build/clicked.png 300,172 "$dark"
echo "ok: a click and a drag"
wtype -k Escape
for _ in $(seq 50); do kill -0 $app_pid 2>/dev/null || break; sleep 0.1; done
kill -0 $app_pid 2>/dev/null && fail "Escape did not close it"
wait $app_pid || fail "it ended with an error"
echo "ok: Escape closes it"
