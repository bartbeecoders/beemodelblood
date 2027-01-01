#!/usr/bin/env bash
# Goes to the window of BeeModel, or starts it.
set -euo pipefail
program="$HOME/.local/lib/beemodel-blood/beemodel"
# The Rattle version calls its window "BeeModel" too, so it is the program behind a window that counts. One from `run.sh` is fine as well.
while read -r pid address; do
    exe=$(readlink "/proc/$pid/exe") || continue
    exe=${exe% (deleted)} # it was installed again since
    if [[ $exe == "$program" || $exe == */build/beemodel ]]; then
        hyprctl dispatch "hl.dsp.focus({ window = \"address:$address\" })" >/dev/null 2>&1 || hyprctl dispatch focuswindow "address:$address"
        exit 0
    fi
done < <(hyprctl clients -j | jq -r '.[] | select(.class == "BeeModel") | "\(.pid) \(.address)"')
exec setsid uwsm-app -- "$program"
