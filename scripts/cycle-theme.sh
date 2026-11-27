#!/bin/sh
# J-RICE cycle-theme: advance to the next theme in sequence, keeping accent.
set -eu

JRICE="$(cd "$(dirname "$0")/.." && pwd)"
STATE="$JRICE/state/theme.json"
THEMES="hyde cyberpunk minimal tokyo-night"

if [ -f "$STATE" ]; then
    CURRENT=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["theme"])' "$STATE")
    ACCENT=$(python3  -c 'import json,sys; print(json.load(open(sys.argv[1]))["accent"])' "$STATE")
else
    CURRENT="hyde"
    ACCENT="purple"
fi

NEXT=""
FOUND=0
for t in $THEMES; do
    if [ "$FOUND" -eq 1 ]; then
        NEXT="$t"
        break
    fi
    if [ "$t" = "$CURRENT" ]; then
        FOUND=1
    fi
done
[ -z "$NEXT" ] && NEXT="hyde"

echo "Theme: $CURRENT -> $NEXT (accent: $ACCENT)"
JRICE_ROOT="$JRICE" exec python3 "$JRICE/scripts/theme.py" set --theme "$NEXT" --accent "$ACCENT"
