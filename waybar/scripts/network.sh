#!/usr/bin/env bash
set -euo pipefail

ROFI_THEME="$HOME/.config/waybar/scripts/network-picker.rasi"
ICON_WIFI="󰤨"
ICON_LOCK="󰌾"
ICON_CONNECTED="󰄬"
ICON_REFRESH="󰑐"

notify() {
    command -v notify-send >/dev/null && notify-send -a "Network" "$1" "$2" || true
}

connect_to_network() {
    local ssid="$1"
    local security="$2"

    if nmcli -t -f NAME connection show | grep -Fxq "$ssid"; then
        if nmcli connection up id "$ssid" >/tmp/nmcli-connect.log 2>&1; then
            notify "Connesso" "Sei connesso a $ssid"
        else
            notify "Errore" "Impossibile connettersi a $ssid (rete salvata)"
        fi
        return
    fi

    if [[ "$security" == "--" || -z "$security" ]]; then
        if nmcli device wifi connect "$ssid" >/tmp/nmcli-connect.log 2>&1; then
            notify "Connesso" "Sei connesso a $ssid"
        else
            notify "Errore" "Impossibile connettersi a $ssid"
        fi
        return
    fi

    local password
    password=$(rofi -dmenu -password -i -p "Password per $ssid" -theme "$ROFI_THEME" 2>/dev/null || true)

    if [[ -z "$password" ]]; then
        notify "Annullato" "Connessione a $ssid annullata"
        return
    fi

    if nmcli device wifi connect "$ssid" password "$password" >/tmp/nmcli-connect.log 2>&1; then
        notify "Connesso" "Sei connesso a $ssid"
    else
        notify "Errore" "Password errata o connessione a $ssid fallita"
    fi
}

show_network_picker() {
    if [[ "$(nmcli radio wifi)" == "disabled" ]]; then
        nmcli radio wifi on
        sleep 1
    fi

    nmcli device wifi rescan >/dev/null 2>&1 || true
    sleep 1

    local current_ssid
    current_ssid=$(nmcli -t -f active,ssid dev wifi | awk -F: '$1=="yes"{print $2; exit}')

    local entries
    entries=$(nmcli -t -f SSID,SECURITY,SIGNAL dev wifi list \
        | awk -F: '!seen[$1]++ && $1!=""' \
        | sort -t: -k3 -nr)

    local menu_items=""
    local line ssid rest security signal lock check label
    while IFS= read -r line; do
        [[ -z "$line" ]] && continue
        ssid="${line%%:*}"
        rest="${line#*:}"
        security="${rest%%:*}"
        signal="${rest#*:}"

        lock=""
        [[ "$security" != "--" && -n "$security" ]] && lock=" ${ICON_LOCK}"

        check=""
        [[ "$ssid" == "$current_ssid" ]] && check=" ${ICON_CONNECTED}"

        label="${ICON_WIFI}  ${ssid}${lock}${check}  (${signal}%)"
        menu_items+="$label"$'\n'
    done <<< "$entries"

    menu_items+="${ICON_REFRESH}  Aggiorna elenco reti"

    local choice
    choice=$(printf '%s' "$menu_items" | rofi -dmenu -i -p "Reti Wi-Fi" -theme "$ROFI_THEME" 2>/dev/null || true)

    [[ -z "$choice" ]] && exit 0

    if [[ "$choice" == *"Aggiorna elenco reti"* ]]; then
        show_network_picker
        return
    fi

    local selected_ssid
    selected_ssid=$(printf '%s' "$choice" \
        | sed -E "s/^${ICON_WIFI}[[:space:]]+//" \
        | sed -E "s/[[:space:]]*${ICON_LOCK}//g" \
        | sed -E "s/[[:space:]]*${ICON_CONNECTED}//g" \
        | sed -E 's/[[:space:]]+\([0-9]+%\)$//')

    local selected_security
    selected_security=$(printf '%s\n' "$entries" | awk -F: -v s="$selected_ssid" '$1==s{print $2; exit}')

    connect_to_network "$selected_ssid" "$selected_security"
}

case "${1:-}" in
    --toggle)
        if [[ "$(nmcli radio wifi)" == "enabled" ]]; then
            nmcli radio wifi off
        else
            nmcli radio wifi on
        fi
        ;;
    --picker|"")
        show_network_picker
        ;;
    *)
        echo "Uso: $0 [--picker|--toggle]" >&2
        exit 1
        ;;
esac