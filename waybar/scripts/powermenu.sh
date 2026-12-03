#!/usr/bin/env bash

options=$'  Lock\n󰍃  Logout\n󰒲  Suspend\n󰜉  Reboot\n  Shutdown'

choice=$(printf '%s\n' "$options" | \
    wofi \
        --dmenu \
        --insensitive \
        --prompt "Power" \
        --style ~/.config/wofi/style.css \
        --conf ~/.config/wofi/config \
        --width 260 \
        --height 260)

case "$choice" in
    *"Lock")
        hyprlock
        ;;
    *"Logout")
        hyprctl dispatch exit
        ;;
    *"Suspend")
        systemctl suspend
        ;;
    *"Reboot")
        systemctl reboot
        ;;
    *"Shutdown")
        systemctl poweroff
        ;;
esac
