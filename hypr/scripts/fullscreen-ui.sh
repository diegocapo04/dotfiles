#!/usr/bin/env bash

set -u

STATE_FILE="${XDG_RUNTIME_DIR:-/tmp}/hypr-waybar-hidden-fullscreen"
SOCKET="${XDG_RUNTIME_DIR:-/tmp}/hypr/${HYPRLAND_INSTANCE_SIGNATURE}/.socket2.sock"

hide_waybar() {
    if [[ ! -f "$STATE_FILE" ]]; then
        pkill -SIGUSR1 -x waybar 2>/dev/null || true
        touch "$STATE_FILE"
    fi
}

show_waybar() {
    if [[ -f "$STATE_FILE" ]]; then
        pkill -SIGUSR1 -x waybar 2>/dev/null || true
        rm -f "$STATE_FILE"
    fi
}

cleanup() {
    show_waybar
}

trap cleanup EXIT INT TERM

if [[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" || ! -S "$SOCKET" ]]; then
    echo "Errore: socket eventi Hyprland non trovato." >&2
    exit 1
fi

while IFS= read -r event; do
    case "$event" in
        fullscreen\>\>1)
            hide_waybar
            ;;
        fullscreen\>\>0)
            show_waybar
            ;;
    esac
done < <(socat -U - UNIX-CONNECT:"$SOCKET")