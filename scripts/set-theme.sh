#!/bin/sh
# J-RICE set-theme wrapper
JRICE="$(cd "$(dirname "$0")/.." && pwd)"
JRICE_ROOT="$JRICE" exec python3 "$JRICE/scripts/theme.py" set "$@"
