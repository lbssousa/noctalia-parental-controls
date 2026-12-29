#!/usr/bin/env bash
# Run from a fresh graphical session in a disposable Arch VM as a regular user.
set -euo pipefail
cd "$(dirname "$0")"
: "${WAYLAND_DISPLAY:?Run inside a Wayland session}"
[[ $EUID == 1000 ]] || { echo 'Use the test account with UID 1000.' >&2; exit 1; }
root=/usr/share/noctalia/plugins
noctalia plugins lint "$root/parental-controls"
cmp ../examples/1000.json /etc/noctalia-parental-controls/1000.json
config=$(mktemp -d)
export XDG_CONFIG_HOME="$config" XDG_STATE_HOME="$config/state"
mkdir -p "$config/noctalia"
sed "s|@PLUGINS@|$root|" desktop.toml > "$config/noctalia/config.toml"
noctalia &
shell_pid=$!
trap 'kill "$shell_pid" 2>/dev/null || true; rm -rf -- "$config"' EXIT
for _ in {1..60}; do
    kill -0 "$shell_pid"
    if noctalia msg theme-mode-get >/dev/null 2>&1; then break; fi
    sleep 1
done
noctalia msg panel-toggle lbssousa/parental-controls:panel
sleep 2
grim schedule.png
tesseract schedule.png stdout -l eng | grep -i Monday
