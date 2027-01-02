#!/usr/bin/env bash
# Tests the widgets without a screen or a GPU: by a script without a window, then in a real window in a headless
# Sway, where a pointer clicks and drags and a keyboard types. What the app keeps of its arrangement and its
# preferences tells what reached it. Leaves its pictures in build/. Needs what tools/deps_ubuntu.sh installs.
set -euo pipefail
cd "$(dirname "$0")/.."
app="$PWD/build/widgets"
fail() { echo "FAIL: $*" >&2; exit 1; }
# Waits up to ten seconds for a command to succeed.
soon() { for _ in $(seq 100); do "$@" >/dev/null 2>&1 && return; sleep 0.1; done; fail "in vain: $*"; }
# How many colours a picture has in a part of it, as WxH+X+Y: text has many, and a plain ground one.
colours() { convert "$1" -crop "$2" +repage -format %k info:; }

said="$("$app" --do "click Click me; drag Amount 60; click Name; key ctrl+a; type Zoë; key Enter; dump; shot build/shot.ppm")"
grep -q '^fact "Clicks" 1 ' <<<"$said" || fail "the click did not count"
grep -q '^field "Name" Zoë ' <<<"$said" || fail "the name was not typed"
grep -q '^slider "Amount" 0.48 ' <<<"$said" || fail "the slider did not move"
[[ "$(colours build/shot.ppm 495x20+8+93)" -gt 20 ]] || fail "there is no text on the button"
echo "ok: a script without a window"
# The 3D view: each of five shapes is there, and a drag turns them.
model="$PWD/build/beemodel"
"$model" --do "shot build/model.ppm; move 400 400; press middle; move 520 430; release middle; shot build/turned.ppm"
[[ "$(colours build/model.ppm 1000x700+10+80)" -gt 500 ]] || fail "there is no model in the 3D view"
differs() { [[ "$(compare -metric AE "$1" "$2" null: 2>&1 || true)" -gt 10000 ]]; }
differs build/model.ppm build/turned.ppm || fail "a drag did not turn the model"
echo "ok: a model without a window"
# The dialog with the settings, by its tabs; the preferences tell what was chosen.
rm -f build/settings_kept
said="$("$model" --preferences build/settings_kept --do "click Edit; click Settings…; wait 1; click Light; click Sound; wait 1; click Atlas TTS; click Mute; run app.settings page=Pictures; wait 1; click Processor; run app.settings page=Assistant; wait 1; click Haiku; wait 1; dump; click Close; wait 1; dump")"
[[ "$(grep -c '^tab "Look" ' <<<"$said")" == 2 && "$(grep -c '^button "Close" ' <<<"$said")" == 1 ]] || fail "the settings don't open, or don't close"
for l in "theme Light" "speech Atlas" "render CPU" "assistant 1 3 true"; do grep -qx "$l" build/settings_kept || fail "a setting isn't kept: $l"; done
grep -q '^volume .* off$' build/settings_kept || fail "Mute isn't kept"
grep -q '^spot "Version" ' <<<"$said" || fail "the version isn't shown"
echo "ok: the settings in their dialog are kept"

p=wlr-virtual-pointer-unstable-v1
wayland-scanner client-header tools/pointer/$p.xml build/$p.h; wayland-scanner private-code tools/pointer/$p.xml build/$p.c
"${CC:-clang-19}" -std=gnu23 -Wall -Wextra -Ibuild build/$p.c tools/pointer/pointer.c -lwayland-client -o build/pointer
run="$(mktemp -d)"; app_pid=0
# Copies for a crash go there, not among the user's own.
export XDG_STATE_HOME="$run/state"
export XDG_RUNTIME_DIR="$run" WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1
printf 'output HEADLESS-1 mode 1400x900 position 0 0\noutput * bg #000000 solid_color\ndefault_border none\nfor_window [app_id=".*"] floating enable, resize set 1280 800, move absolute position 0 0\n' >"$run/config"
sway --unsupported-gpu -c "$run/config" >build/sway.log 2>&1 & sway_pid=$!
trap 'kill $app_pid $sway_pid 2>/dev/null || true; wait 2>/dev/null || true; rm -rf "$run"' EXIT
soon compgen -G "$run/wayland-?"; soon compgen -G "$run/sway-ipc.*"
WAYLAND_DISPLAY="$(basename "$(ls -d "$run"/wayland-? | head -1)")"; SWAYSOCK="$(ls "$run"/sway-ipc.*)"; export WAYLAND_DISPLAY SWAYSOCK
"$app" --layout "$run/layout" --preferences "$run/preferences" & app_pid=$!
there() { swaymsg -t get_tree | grep -q '"BeeUi widgets"'; }
soon there; sleep 1
grim build/window.png
[[ "$(colours build/window.png 495x20+8+93)" -gt 20 ]] || fail "there is no text in the window"
echo "ok: a window with text"
# The theme's tab "Black", then the edge between the left area and the others, dragged to the right.
build/pointer 1400 900  move 896 141 down up  move 512 400 down move 600 400 move 700 400 up  wait 1500
soon grep -q '^theme Black$' "$run/preferences"; soon grep -q '^beside 0.54' "$run/layout"
grim build/clicked.png
echo "ok: a click and a drag"
# Into the field "Name", whose edge has moved; Escape there only ends the typing.
build/pointer 1400 900  move 1100 95 down up  wait 1500 & pointer_pid=$!
sleep 1; wtype -k Escape; sleep 0.2; kill -0 $app_pid || fail "Escape ended it"; wait $pointer_pid
wtype -M ctrl -s 100 -k q -s 100 -m ctrl # a pause, or its new keyboard map comes after the Ctrl
gone() { ! kill -0 $app_pid 2>/dev/null; }
soon gone
wait $app_pid || fail "it ended with an error"
echo "ok: Ctrl+Q closes it"
# BeeModel in the same way, where a drag in the 3D view with the middle button turns the model.
"$model" --layout "$run/model_layout" --preferences "$run/model_preferences" & app_pid=$!
there() { swaymsg -t get_tree | grep -q ' - BeeModel"'; }
soon there; sleep 2
grim build/model_window.png
build/pointer 1400 900  move 400 400 middown move 450 420 move 520 430 midup  wait 500
sleep 1; grim build/model_turned.png
[[ "$(colours build/model_window.png 1000x700+10+80)" -gt 500 ]] || fail "there is no model in the window"
differs build/model_window.png build/model_turned.png || fail "a drag in the window did not turn the model"
echo "ok: a model in a window, and a drag turns it"
# The frame rate is there while it moves, and a dash again once it stands still.
rate() { convert "$1" -crop 56x24+1090+776 +repage "$2"; }
sleep 2; grim build/still.png
build/pointer 1400 900  $(for k in $(seq 60); do echo "move $((300 + k * 4)) 300 wait 20"; done) & pointer_pid=$!
sleep 1; grim build/moving.png; wait $pointer_pid
sleep 3; grim build/still_again.png
for n in still moving still_again; do rate build/$n.png build/rate_$n.png; done
[[ "$(compare -metric AE build/rate_still.png build/rate_moving.png null: 2>&1 || true)" -gt 20 ]] || fail "no frame rate while it moves"
[[ "$(compare -metric AE build/rate_still.png build/rate_still_again.png null: 2>&1 || true)" == 0 ]] || fail "the frame rate stays when nothing moves"
echo "ok: the frame rate, while something moves"
# The active one, moved with G and the pointer, until a click; then undone, so that nothing has to be saved.
build/pointer 1400 900  move 400 700  wait 1500 & pointer_pid=$!
sleep 1; wtype -s 100 -k g -s 100; wait $pointer_pid
build/pointer 1400 900  move 400 700 move 450 650 move 520 600  wait 200 down up  wait 500
sleep 1; grim build/model_moved.png
differs build/model_turned.png build/model_moved.png || fail "G and the pointer did not move the model"
wtype -M ctrl -s 100 -k z -s 100 -m ctrl; sleep 1
wtype -M ctrl -s 100 -k q -s 100 -m ctrl
soon gone
wait $app_pid || fail "BeeModel ended with an error"
echo "ok: an object is moved in the window, and undone"
# An AI comes in once the menu lets it, and changes the scene at once, though nobody touches the window; Accept is clicked; and the assistant answers.
export BEEMODEL_CLAUDE="$PWD/tools/fake_claude.py" FAKE_LOG="$run/log"
"$model" --layout "$run/ai_layout" --preferences "$run/ai_preferences" & app_pid=$!
soon there; sleep 2
build/pointer 1400 900  move 452 14 down up wait 300 move 520 131 down up wait 300 move 300 500 wait 200
printf 'change {"step":"Box","commands":[{"do":"object.add","kind":"Cube","name":"Box","at":[-2,3,1]}]}\npicture {"wide":320}\nchange {"step":"Less","commands":[{"do":"object.delete","on":["Torus"]}]}\nproposal\n' >"$run/asked"
(cd "$run" && timeout 60 python3 -I "$OLDPWD/tools/ai_client.py" "$model" <asked >got) & ai_pid=$!
sleep 4; grim build/ai_window.png
build/pointer 1400 900  move 1149 760 down up wait 300
wait $ai_pid || fail "the AI stopped"
grep -q '"picture": \[320, 240\]' "$run/got" || fail "no picture: $(cat "$run/got")"; grep -q "accepted your proposal" "$run/got" || fail "Accept did nothing: $(cat "$run/got")"
build/pointer 1400 900  move 452 14 down up wait 300 move 520 39 down up wait 3500 & pointer_pid=$!
sleep 1.5; wtype -s 100 "Hello there" -s 100 -k Return; wait $pointer_pid; grim build/assistant_window.png
grep -q 'heard "Hello there' "$FAKE_LOG" || fail "the assistant heard nothing"
kill $app_pid; soon gone; wait $app_pid 2>/dev/null || true
ended() { ! pgrep -f "assistant-$app_pid.sock"; }
soon ended
rm -rf "$XDG_STATE_HOME"
echo "ok: an AI works in the window, and the assistant answers"
# Saved from the window, where other threads work with the disk.
"$model" --layout "$run/model_layout" --preferences "$run/model_preferences" & app_pid=$!
soon there; sleep 2
wtype -M ctrl -s 100 -k s -s 100 -m ctrl; sleep 1
grim build/files_window.png
wtype -s 100 "$run/saved" -s 100 -k Return
soon test -s "$run/saved.bee"
soon grep -q "^recent $run/saved.bee" "$run/model_preferences"
swaymsg -t get_tree | grep -q '"saved.bee - BeeModel"' || fail "the window hasn't the name of the file"
wtype -M ctrl -s 100 -k q -s 100 -m ctrl
soon gone
wait $app_pid || fail "BeeModel ended with an error after a save"
echo "ok: a scene is saved from the window"
# A picture grows in the window by itself, and closing it doesn't wait for the rest.
"$model" --still --layout "$run/model_layout" --preferences "$run/model_preferences" & app_pid=$!
soon there; sleep 2
wtype -s 100 -k F12 -s 100; sleep 3
grim build/picture_window.png; sleep 3; grim build/picture_grows.png
[[ "$(colours build/picture_window.png 1000x560+10+140)" -gt 2000 ]] || fail "F12 shows no picture"
differs build/picture_window.png build/picture_grows.png || fail "the picture doesn't grow by itself"
wtype -M ctrl -s 100 -k q -s 100 -m ctrl
soon gone
wait $app_pid || fail "BeeModel ended with an error while it rendered"
echo "ok: a picture grows in the window"
# Killed at work, and told to end: each time the next window offers what wasn't saved.
cut_off() {
    export XDG_STATE_HOME="$run/$1"; copies="$XDG_STATE_HOME/beemodel-blood/copies"
    "$model" --layout "$run/model_layout" --preferences "$run/model_preferences" & app_pid=$!
    soon there; sleep 2
    # What is active is deleted, by its key in the view and the first item of the question.
    build/pointer 1400 900  move 400 700  wait 2500 & pointer_pid=$!
    sleep 1; wtype -s 100 -k x -s 200 -k Return -s 100; wait $pointer_pid
    [[ "$1" == TERM ]] || soon compgen -G "$copies/*.copy"
    kill -"$1" $app_pid; soon gone; wait $app_pid 2>/dev/null || true
    compgen -G "$copies/*.copy" >/dev/null || fail "no copy was left after $1"
}
cut_off TERM
cut_off KILL
"$model" --layout "$run/model_layout" --preferences "$run/model_preferences" & app_pid=$!
soon there; sleep 2; grim build/crash_window.png
wtype -s 100 -k Return -s 100; sleep 1; grim build/crash_back.png
swaymsg -t get_tree | grep -q '"[*] Untitled - BeeModel"' || fail "the copy wasn't brought back"
kill $app_pid; soon gone; wait $app_pid || fail "BeeModel ended with an error when it was told to end"
[[ "$(compgen -G "$copies/*.copy" | wc -l)" == 1 ]] || fail "it isn't kept once when the system ends BeeModel"
echo "ok: a window that is killed or told to end leaves a copy, and the next one brings it back"
