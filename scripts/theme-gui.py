#!/usr/bin/env python3
"""
J-RICE Theme GUI — zenity-based graphical theme/accent switcher.
Run from Waybar or keybinding. Falls back to wofi --dmenu if zenity missing.

Usage: python3 theme-gui.py
"""

import json
import subprocess
import sys
from pathlib import Path

ROOT        = Path.home() / "jrice"
STATE_FILE  = ROOT / "state" / "theme.json"

THEMES  = {
    "hyde":        "󰊠  HyDE Original",
    "cyberpunk":   "󰌟  Cyberpunk",
    "minimal":     "  Minimal",
    "tokyo-night": "  Tokyo Night",
}

ACCENTS = {
    "purple": "  Purple",
    "blue":   "  Blue",
    "pink":   "  Pink",
    "green":  "  Green",
}


def load_state() -> dict:
    if STATE_FILE.exists():
        try:
            return json.loads(STATE_FILE.read_text())
        except Exception:
            pass
    return {"theme": "hyde", "accent": "purple"}


def run_wofi_dmenu(options: list[str], prompt: str) -> str | None:
    listing = "\n".join(options)
    try:
        result = subprocess.run(
            ["wofi", "--dmenu", "--prompt", prompt, "--insensitive",
             "--width", "340", "--height", str(len(options) * 48 + 60),
             "--no-actions", "--gtk-dark"],
            input=listing, capture_output=True, text=True, timeout=60
        )
        return result.stdout.strip() or None
    except FileNotFoundError:
        return None


def run_zenity_list(choices: list[str], title: str, col_header: str) -> str | None:
    try:
        result = subprocess.run(
            ["zenity", "--list",
             "--title", title,
             "--column", col_header,
             "--height", "400",
             "--width",  "340",
             "--hide-header",
             *choices],
            capture_output=True, text=True, timeout=60
        )
        return result.stdout.strip() or None
    except FileNotFoundError:
        return None


def pick_option(options: list[str], prompt: str, title: str) -> str | None:
    # Try zenity first (better looking), fall back to wofi
    result = run_zenity_list(options, title, prompt)
    if result is None:
        result = run_wofi_dmenu(options, prompt)
    return result


def main():
    state   = load_state()
    current_theme  = state.get("theme",  "hyde")
    current_accent = state.get("accent", "purple")

    # ----- Pick theme -----
    theme_options = [f"{'★ ' if k == current_theme else '  '}{v}" for k, v in THEMES.items()]
    picked_theme  = pick_option(theme_options, "Select Theme", "J-RICE Theme Switcher")
    if picked_theme is None:
        return

    # Map display label back to key
    new_theme = None
    for k, v in THEMES.items():
        if v in picked_theme:
            new_theme = k
            break
    if new_theme is None:
        return

    # ----- Pick accent -----
    accent_options = [f"{'★ ' if k == current_accent else '  '}{v}" for k, v in ACCENTS.items()]
    picked_accent  = pick_option(accent_options, "Select Accent", "J-RICE Accent Colour")
    if picked_accent is None:
        return

    new_accent = None
    for k, v in ACCENTS.items():
        if v in picked_accent:
            new_accent = k
            break
    if new_accent is None:
        return

    # ----- Apply -----
    cmd = [
        "python3", str(ROOT / "scripts" / "theme.py"),
        "set",
        "--theme",  new_theme,
        "--accent", new_accent,
    ]
    result = subprocess.run(cmd, capture_output=False)
    if result.returncode != 0:
        sys.exit(result.returncode)


if __name__ == "__main__":
    main()
