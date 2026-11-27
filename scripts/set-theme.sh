#!/bin/sh
# J-RICE set-theme wrapper
# Usage: set-theme.sh --theme THEME --accent ACCENT
# Both arguments are optional; omit to reload current state.

exec python3 "$HOME/jrice/scripts/theme.py" set "$@"
