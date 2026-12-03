#!/usr/bin/env bash
set -euo pipefail

TERMINAL="${TERMINAL:-kitty}"

if command -v btop >/dev/null; then
    MONITOR_CMD="btop"
elif command -v htop >/dev/null; then
    MONITOR_CMD="htop"
else
    MONITOR_CMD="top"
fi

"$TERMINAL" --class "floating-monitor" -e "$MONITOR_CMD" &