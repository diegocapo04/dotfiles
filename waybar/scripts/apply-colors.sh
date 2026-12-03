#!/usr/bin/env bash
set -euo pipefail

WALLPAPER="${1:-}"
STYLE_FILE="$HOME/.config/waybar/style.css"

if [[ -z "$WALLPAPER" || ! -f "$WALLPAPER" ]]; then
    echo "Uso: $0 /percorso/al/wallpaper.jpg" >&2
    exit 1
fi

if command -v wallust >/dev/null; then
    wallust run "$WALLPAPER" -s
    COLORS_FILE="$HOME/.cache/wallust/colors.json"
elif command -v wal >/dev/null; then
    wal -i "$WALLPAPER" -n
    COLORS_FILE="$HOME/.cache/wal/colors.json"
else
    echo "Nessun tool di color-generation trovato (installa wallust o pywal)." >&2
    exit 1
fi

python3 - "$COLORS_FILE" "$STYLE_FILE" <<'PYEOF'
import json, re, sys

colors_file, style_file = sys.argv[1], sys.argv[2]

with open(colors_file) as f:
    data = json.load(f)

palette = data.get("colors", data)

mapping = {
    "bg":      palette.get("color0", "#181825"),
    "fg":      palette.get("color15", "#cdd6f4"),
    "accent":  palette.get("color4", "#89b4fa"),
    "accent2": palette.get("color5", "#f5c2e7"),
    "green":   palette.get("color2", "#a6e3a1"),
    "yellow":  palette.get("color3", "#f9e2af"),
    "red":     palette.get("color1", "#f38ba8"),
    "orange":  palette.get("color9", "#fab387"),
}

with open(style_file, "r") as f:
    css = f.read()

for name, value in mapping.items():
    css = re.sub(
        rf"(@define-color {name}\s+)[^;]+;",
        rf"\g<1>{value};",
        css,
    )

with open(style_file, "w") as f:
    f.write(css)

print("Colori aggiornati in", style_file)
PYEOF

pkill -SIGUSR2 waybar || true