#!/usr/bin/env bash
# Puts BeeModel on the bar of Omarchy, in the place of the BeeModel that is there now. Run it again to put a newer build there.
#
#   ./omarchy-install.sh                    build it, install it, and give it the button; a button that is there stays in its place
#   ./omarchy-install.sh --section left     the button at the left: left, centerBegin, center, centerEnd or right (where a new one goes)
#   ./omarchy-install.sh --no-build         with the program as it was built last
#   ./omarchy-install.sh --uninstall        takes that away, and gives the button back to the BeeModel that had it before
#
# The plugin that it replaces is kept in ~/.local/state/beemodel-blood/omarchy, with a copy of shell.json, where the bar is described.
# The Rattle version itself stays installed, as beemodel-rt.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

id=bart.beemodel
plugin="$HOME/.config/omarchy/plugins/$id"
bar="$HOME/.config/omarchy/shell.json"
program="$HOME/.local/lib/beemodel-blood/beemodel"
kept="${XDG_STATE_HOME:-$HOME/.local/state}/beemodel-blood/omarchy"
# Another one than the Rattle version's, so that neither script takes the other's plugin for its own.
mark=".by-beemodel-blood"

say() { printf '==> %s\n' "$*"; }
fail() { printf 'omarchy-install.sh: %s\n' "$*" >&2; exit 1; }
usage() { sed -n '2,10p' omarchy-install.sh | sed 's/^# \{0,1\}//'; }

section="" build=1 remove=0
while (($#)); do
    case "$1" in
        --section) shift; section="${1:-}"; [[ $section =~ ^(left|centerBegin|center|centerEnd|right)$ ]] || fail "--section needs left, centerBegin, center, centerEnd or right" ;;
        --no-build) build=0 ;;
        --uninstall) remove=1 ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
    shift
done

for need in omarchy omarchy-shell jq; do command -v "$need" >/dev/null || fail "$need isn't there: this is for Omarchy"; done
# A reload of all plugins takes longer than the shell usually gets.
export OMARCHY_SHELL_IPC_TIMEOUT="${OMARCHY_SHELL_IPC_TIMEOUT:-15s}"
# Of the plugin: "known" or "enabled".
plugin_is() { omarchy plugin list --json 2>/dev/null | jq -e --arg id "$id" --arg what "$1" 'any(.[]; .id == $id and ($what == "known" or .enabled))' >/dev/null; }
there() { [[ -e $1 || -L $1 ]]; }
ours() { [[ ! -L $plugin && -f $plugin/$mark ]]; }
rescan() { omarchy-shell shell rescanPlugins >/dev/null || fail "Omarchy's shell doesn't answer: try omarchy restart shell, and then this again"; }

if ((remove)); then
    ours || fail "the button isn't from this script, so there is nothing to take away"
    if there "$kept/$id"; then
        say "Giving the button back to the BeeModel that had it"
        rm -rf "$plugin"
        mv "$kept/$id" "$plugin"
    else
        say "Taking the button off the bar"
        if plugin_is enabled; then omarchy plugin disable "$id"; fi
        rm -rf "$plugin"
    fi
    rescan
    rm -f "$program"
    rmdir "$(dirname "$program")" 2>/dev/null || true
    say "Done. Your scenes and settings are as they were"
    exit 0
fi

if ((build)); then say "Building"; ./run.sh build; fi
[[ -x build/beemodel ]] || fail "it isn't built yet: run this without --no-build"
omarchy plugin validate "$PWD/omarchy" >/dev/null || fail "Omarchy doesn't take the plugin in omarchy/"

say "Installing the program"
# Beside the old one and then in its place, as that may be running.
install -Dm755 build/beemodel "$program.new"
mv -f "$program.new" "$program"

if there "$plugin" && ! ours; then
    say "Keeping the plugin that has the button now in $kept"
    mkdir -p "$kept"
    if there "$kept/$id"; then mv "$kept/$id" "$kept/$id.$(date +%s)"; fi
    # Settings of other plugins are in it, and those can be secret.
    if [[ -f $bar ]]; then install -m600 "$bar" "$kept/shell.json"; fi
    mv "$plugin" "$kept/$id"
fi
mkdir -p "$plugin"
touch "$plugin/$mark"
install -m644 omarchy/manifest.json omarchy/Widget.qml "$plugin/"
install -m755 omarchy/open.sh "$plugin/"
rescan
for _ in $(seq 60); do if plugin_is known; then break; fi; sleep 0.25; done
plugin_is known || fail "Omarchy's shell didn't find the plugin: try omarchy restart shell, and then this again"
if ! plugin_is enabled; then omarchy plugin enable "$id" --section "${section:-right}"
elif [[ -n $section ]]; then omarchy bar move "$id" --section "$section"; fi
say "BeeModel $("$program" --version | sed 's/^BeeModel //') is on the bar: a click starts it, or goes to its window"
