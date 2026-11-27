#!/bin/sh
# J-RICE cycle-theme: advance to the next theme in sequence, keeping accent.
# Themes cycle: hyde → cyberpunk → minimal → tokyo-night → hyde

set -e

STATE="$HOME/jrice/state/theme.json"
THEMES="hyde cyberpunk minimal tokyo-night"

# Read current theme
if [ -f "$STATE" ]; then
    CURRENT=$(python3 -c "import json,sys; print(json.load(open('$STATE'))['theme'])")
    ACCENT=$(python3  -c "import json,sys; print(json.load(open('$STATE'))['accent'])")
else
    CURRENT="hyde"
    ACCENT="purple"
fi

# Find next theme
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
[ -z "$NEXT" ] && NEXT="hyde"   # wrap around

echo "Theme: $CURRENT → $NEXT (accent: $ACCENT)"
python3 "$HOME/jrice/scripts/theme.py" set --theme "$NEXT" --accent "$ACCENT"
