#!/bin/bash
# ==========================================================================
# Fetch verified wallpapers from official HyDE-Project/hyde-themes branches
# WITHOUT deleting or overwriting your existing ~/jrice/wallpapers/ files.
#
# Official theme mapping used here:
#   hyde        <- HyDE-Project/hyde-themes @ Catppuccin-Mocha
#   cyberpunk   <- HyDE-Project/hyde-themes @ Edge-Runner
#   minimal     <- HyDE-Project/hyde-themes @ Graphite-Mono
#   tokyo-night <- HyDE-Project/hyde-themes @ Tokyo-Night
# ==========================================================================

set -euo pipefail

DEST_ROOT="$HOME/jrice/wallpapers-hyde-official"
TMP_ROOT="/tmp/jrice-hyde-fetch-$$"
REPO="https://github.com/HyDE-Project/hyde-themes.git"

cleanup() { rm -rf "$TMP_ROOT"; }
trap cleanup EXIT

fetch_branch() {
    local jrice_theme="$1"
    local branch="$2"
    local theme_dir_name="$3"

    echo "==> Fetching $branch wallpapers -> $DEST_ROOT/$jrice_theme/"
    mkdir -p "$DEST_ROOT/$jrice_theme" "$TMP_ROOT/$branch"
    git clone --depth 1 --branch "$branch" --filter=blob:none --sparse "$REPO" "$TMP_ROOT/$branch"
    (
        cd "$TMP_ROOT/$branch"
        git sparse-checkout set "Configs/.config/hyde/themes/$theme_dir_name/wallpapers"
    )
    cp -n "$TMP_ROOT/$branch/Configs/.config/hyde/themes/$theme_dir_name/wallpapers/"* "$DEST_ROOT/$jrice_theme/" 2>/dev/null || true
    ls -lh "$DEST_ROOT/$jrice_theme/"
}

fetch_branch "hyde"        "Catppuccin-Mocha" "Catppuccin Mocha"
fetch_branch "cyberpunk"   "Edge-Runner"      "Edge Runner"
fetch_branch "minimal"     "Graphite-Mono"    "Graphite Mono"
fetch_branch "tokyo-night" "Tokyo-Night"      "Tokyo Night"

echo ""
echo "Done. Official HyDE wallpapers saved in: $DEST_ROOT"
echo "Your existing wallpapers in ~/jrice/wallpapers/ were untouched."
echo "To copy them into ~/jrice/wallpapers/<theme>/, copy only the images you want."
