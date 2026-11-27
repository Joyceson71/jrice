#!/usr/bin/env python3
"""
J-RICE Wallpaper Manager.

Usage:
  python3 wallpaper.py list
  python3 wallpaper.py status
  python3 wallpaper.py next    [--dry-run]
  python3 wallpaper.py prev    [--dry-run]
  python3 wallpaper.py random  [--dry-run]
  python3 wallpaper.py apply   [--dry-run]
  python3 wallpaper.py gallery   # opens graphical picker (requires zenity)
  python3 wallpaper.py set N     # apply wallpaper by 1-based index

Requires: hyprctl (inside Hyprland session), hyprpaper running with IPC.
"""

import argparse
import json
import os
import random
import subprocess
import sys
from pathlib import Path

ROOT       = Path.home() / "jrice"
THEME_STATE = ROOT / "state" / "theme.json"
WALL_STATE  = ROOT / "state" / "wallpaper.json"
EXTENSIONS  = {".jpg", ".jpeg", ".png", ".webp"}


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

def load_json(path: Path, default):
    if path.exists():
        try:
            return json.loads(path.read_text())
        except json.JSONDecodeError:
            pass
    return default


def save_json(path: Path, data) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=4) + "\n")


def get_wallpapers():
    theme  = load_json(THEME_STATE, {"theme": "hyde"})["theme"]
    folder = ROOT / "wallpapers" / theme
    if not folder.is_dir():
        raise RuntimeError(f"Wallpaper directory not found: {folder}")
    files = sorted(
        p for p in folder.iterdir()
        if p.is_file() and p.suffix.lower() in EXTENSIONS
    )
    if not files:
        raise RuntimeError(f"No wallpapers found in {folder}")
    return theme, files


def get_selection():
    theme, files = get_wallpapers()
    state = load_json(WALL_STATE, {})
    index = state.get(theme, 0)
    index = max(0, min(index, len(files) - 1))
    return theme, files, state, index


# ---------------------------------------------------------------------------
# Hyprpaper IPC
# ---------------------------------------------------------------------------

def get_monitors() -> list[str]:
    """Return list of active monitor names via hyprctl."""
    try:
        result = subprocess.run(
            ["hyprctl", "monitors", "-j"],
            capture_output=True, text=True, check=True, timeout=3
        )
        monitors = json.loads(result.stdout)
        return [m["name"] for m in monitors]
    except (FileNotFoundError, subprocess.CalledProcessError,
            json.JSONDecodeError, subprocess.TimeoutExpired) as e:
        raise RuntimeError(
            f"Could not get monitors from hyprctl: {e}\n"
            "Make sure you are inside a running Hyprland session."
        )


def preload_wallpaper(path: Path, dry_run: bool = False) -> None:
    """Preload a wallpaper into hyprpaper's cache via IPC."""
    cmd = ["hyprctl", "hyprpaper", "preload", str(path)]
    if dry_run:
        print(f"DRY RUN preload: {' '.join(cmd)}")
        return
    try:
        subprocess.run(cmd, check=True, timeout=5,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except subprocess.CalledProcessError:
        pass  # Already preloaded — that's fine


def apply_wallpaper(path: Path, dry_run: bool = False) -> None:
    """
    Apply wallpaper to all active monitors via hyprpaper IPC.
    Correct syntax: hyprctl hyprpaper wallpaper "MONITORNAME,FILEPATH"
    The 'cover' scaling mode is set in hyprpaper.conf, not via IPC.
    """
    if dry_run:
        print(f"DRY RUN: would apply wallpaper {path}")
        return

    monitors = get_monitors()
    if not monitors:
        raise RuntimeError("No active monitors found.")

    # Preload first (required by hyprpaper IPC)
    preload_wallpaper(path, dry_run)

    for monitor in monitors:
        # IPC format: "MONITOR,/path/to/image"  (no scaling keyword via IPC)
        ipc_arg = f"{monitor},{path}"
        cmd = ["hyprctl", "hyprpaper", "wallpaper", ipc_arg]
        try:
            result = subprocess.run(cmd, capture_output=True, text=True,
                                    check=True, timeout=5)
        except subprocess.CalledProcessError as e:
            raise RuntimeError(
                f"hyprctl hyprpaper wallpaper failed for {monitor}: {e.stderr}"
            )

    print(f"✓ Wallpaper applied to {len(monitors)} monitor(s): {path.name}")


# ---------------------------------------------------------------------------
# Gallery (zenity file chooser fallback)
# ---------------------------------------------------------------------------

def run_gallery(dry_run: bool = False) -> None:
    """Open a graphical wallpaper picker using zenity or wofi."""
    theme, files = get_wallpapers()

    # Build a list for wofi --dmenu (shows filenames, user picks one)
    names = [f.name for f in files]
    listing = "\n".join(names)

    try:
        result = subprocess.run(
            ["wofi", "--dmenu", "--prompt", f"Wallpaper [{theme}]",
             "--insensitive", "--allow-images"],
            input=listing, capture_output=True, text=True, timeout=60
        )
        chosen_name = result.stdout.strip()
    except FileNotFoundError:
        # Fallback: zenity file chooser
        try:
            wall_dir = ROOT / "wallpapers" / theme
            result = subprocess.run(
                ["zenity", "--file-selection", "--title", "Select wallpaper",
                 f"--filename={wall_dir}/"],
                capture_output=True, text=True, timeout=60
            )
            chosen_name = Path(result.stdout.strip()).name
        except FileNotFoundError:
            print("Neither wofi nor zenity found. Use 'list' + 'set N' instead.",
                  file=sys.stderr)
            return

    if not chosen_name:
        return

    # Find the full path
    match = next((f for f in files if f.name == chosen_name), None)
    if not match:
        print(f"Wallpaper not found: {chosen_name}", file=sys.stderr)
        return

    # Update state and apply
    state = load_json(WALL_STATE, {})
    state[theme] = files.index(match)
    save_json(WALL_STATE, state)
    apply_wallpaper(match, dry_run)


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

def main():
    parser = argparse.ArgumentParser(description="J-RICE wallpaper manager")
    parser.add_argument(
        "action",
        choices=["list", "status", "next", "prev", "random", "apply",
                 "gallery", "set"]
    )
    parser.add_argument("index", nargs="?", type=int,
                        help="1-based wallpaper index (for 'set')")
    parser.add_argument("--dry-run", action="store_true",
                        help="Print what would happen without doing it")
    args = parser.parse_args()

    if args.action == "gallery":
        run_gallery(args.dry_run)
        return

    theme, files, state, index = get_selection()

    if args.action == "list":
        for i, path in enumerate(files):
            marker = "  ◀" if i == index else ""
            print(f"{i + 1:02d}. {path.name}{marker}")
        return

    if args.action == "status":
        print(f"Theme     : {theme}")
        print(f"Wallpaper : {files[index].name}")
        print(f"Position  : {index + 1}/{len(files)}")
        return

    if args.action == "set":
        if args.index is None:
            print("Error: 'set' requires an index argument.", file=sys.stderr)
            sys.exit(1)
        index = max(0, min(args.index - 1, len(files) - 1))

    elif args.action == "next":
        index = (index + 1) % len(files)

    elif args.action == "prev":
        index = (index - 1) % len(files)

    elif args.action == "random":
        choices = [i for i in range(len(files)) if i != index]
        if choices:
            index = random.choice(choices)

    # Save state and apply for navigation/set/apply
    if args.action in {"next", "prev", "random", "set"}:
        state[theme] = index
        save_json(WALL_STATE, state)

    selected = files[index]
    print(f"Selected: {selected.name}")

    if args.action in {"apply", "next", "prev", "random", "set"}:
        apply_wallpaper(selected, args.dry_run)


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, KeyError, json.JSONDecodeError) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        sys.exit(1)
