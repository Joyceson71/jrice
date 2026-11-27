#!/usr/bin/env python3
"""
J-RICE Theme GUI — zenity / wofi theme + accent switcher.
"""

import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(os.environ.get("JRICE_ROOT") or Path(__file__).resolve().parent.parent)
STATE_FILE = ROOT / "state" / "theme.json"

THEMES = {
    "hyde":        "HyDE Original",
    "cyberpunk":   "Cyberpunk",
    "minimal":     "Minimal",
    "tokyo-night": "Tokyo Night",
}

ACCENTS = {
    "purple": "Purple",
    "blue":   "Blue",
    "pink":   "Pink",
    "green":  "Green",
}


def load_state() -> dict:
    if STATE_FILE.exists():
        try:
            return json.loads(STATE_FILE.read_text(encoding="utf-8"))
        except Exception:
            pass
    return {"theme": "hyde", "accent": "purple"}


def run_wofi_dmenu(options: list[str], prompt: str) -> str | None:
    if not shutil.which("wofi"):
        return None
    result = subprocess.run(
        ["wofi", "--dmenu", "--prompt", prompt, "--insensitive",
         "--width", "340", "--height", str(len(options) * 48 + 60),
         "--no-actions", "--gtk-dark"],
        input="\n".join(options), capture_output=True, text=True, timeout=60
    )
    if result.returncode != 0:
        return None
    return result.stdout.strip() or None


def run_zenity_list(choices: list[str], title: str, col_header: str) -> str | None:
    if not shutil.which("zenity"):
        return None
    result = subprocess.run(
        ["zenity", "--list",
         "--title", title,
         "--column", col_header,
         "--height", "320",
         "--width", "320",
         "--hide-header",
         *choices],
        capture_output=True, text=True, timeout=60
    )
    if result.returncode != 0:
        return None
    return result.stdout.strip() or None


def pick_option(options: list[str], prompt: str, title: str) -> str | None:
    if shutil.which("zenity"):
        picked = run_zenity_list(options, title, prompt)
        if picked is not None:
            return picked
        return None
    return run_wofi_dmenu(options, prompt)


def notify_error(message: str) -> None:
    print(message, file=sys.stderr)
    if shutil.which("notify-send"):
        subprocess.run(["notify-send", "-u", "critical", "J-RICE Theme Error", message])
    elif shutil.which("zenity"):
        subprocess.run(["zenity", "--error", "--title=J-RICE Theme Error", f"--text={message}"])


def main():
    state = load_state()
    current_theme = state.get("theme", "hyde")
    current_accent = state.get("accent", "purple")

    theme_options = [f"{'* ' if k == current_theme else '  '}{v}" for k, v in THEMES.items()]
    picked_theme = pick_option(theme_options, "Select Theme", "J-RICE Theme Switcher")
    if picked_theme is None:
        return

    new_theme = next((k for k, v in THEMES.items() if v in picked_theme), None)
    if new_theme is None:
        return

    accent_options = [f"{'* ' if k == current_accent else '  '}{v}" for k, v in ACCENTS.items()]
    picked_accent = pick_option(accent_options, "Select Accent", "J-RICE Accent Colour")
    if picked_accent is None:
        return

    new_accent = next((k for k, v in ACCENTS.items() if v in picked_accent), None)
    if new_accent is None:
        return

    env = os.environ.copy()
    env["JRICE_ROOT"] = str(ROOT)
    res = subprocess.run(
        [
            "python3", str(ROOT / "scripts" / "theme.py"),
            "set", "--theme", new_theme, "--accent", new_accent,
        ],
        capture_output=True, text=True, env=env
    )
    if res.stdout:
        print(res.stdout)
    if res.returncode != 0:
        notify_error((res.stderr or res.stdout or f"exit {res.returncode}").strip())
        sys.exit(res.returncode)

    if shutil.which("notify-send"):
        subprocess.run([
            "notify-send", "J-RICE Theme Applied",
            f"{THEMES[new_theme]} / {ACCENTS[new_accent]}"
        ])


if __name__ == "__main__":
    main()
