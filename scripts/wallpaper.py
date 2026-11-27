#!/usr/bin/env python3
"""
J-RICE Wallpaper Manager.

Usage:
  python3 wallpaper.py list
  python3 wallpaper.py status
  python3 wallpaper.py next      [--dry-run]
  python3 wallpaper.py prev      [--dry-run]
  python3 wallpaper.py random    [--dry-run]
  python3 wallpaper.py apply     [--dry-run]
  python3 wallpaper.py gallery   [--dry-run]   # GTK3 thumbnail grid, Wofi img: fallback
  python3 wallpaper.py set N     [--dry-run]   # 1-based index in active theme
  python3 wallpaper.py set-path PATH [--dry-run]
"""

import argparse
import hashlib
import json
import os
import random
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(os.environ.get("JRICE_ROOT") or Path(__file__).resolve().parent.parent)
THEME_STATE = ROOT / "state" / "theme.json"
WALL_STATE = ROOT / "state" / "wallpaper.json"
THUMB_CACHE = Path(os.environ.get("XDG_CACHE_HOME") or (Path.home() / ".cache")) / "jrice" / "thumbs"
EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}


def load_json(path: Path, default):
    if path.exists():
        try:
            return json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            pass
    return default


def save_json(path: Path, data) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=4) + "\n", encoding="utf-8")


def get_wallpapers(theme_override: str | None = None):
    theme = theme_override or load_json(THEME_STATE, {"theme": "hyde"})["theme"]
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
    if isinstance(index, str):
        matches = [i for i, p in enumerate(files) if p.name == index]
        index = matches[0] if matches else 0
    index = max(0, min(int(index), len(files) - 1))
    return theme, files, state, index


def sync_generated_configs(path: Path) -> None:
    """Keep hypr/hyprpaper.conf and hypr/hyprlock.conf aligned with active wallpaper."""
    sys.path.insert(0, str(ROOT / "scripts"))
    import theme as theme_mgr  # noqa: E402

    themes, palettes, tstate = theme_mgr.load_settings()
    theme_mgr.generate_wallpaper_configs(
        path,
        themes[tstate["theme"]],
        palettes[tstate["accent"]],
    )


def _ensure_thumb_for_wofi(img_path: Path) -> Path:
    """Generate a cached 160x90 thumbnail for Wofi --allow-images fallback."""
    THUMB_CACHE.mkdir(parents=True, exist_ok=True)
    st = img_path.stat()
    key = f"{img_path.as_posix()}|{st.st_mtime_ns}|{st.st_size}|160x90"
    thumb = THUMB_CACHE / f"wofi-{hashlib.sha1(key.encode()).hexdigest()[:16]}.png"
    if thumb.exists():
        return thumb

    try:
        from PIL import Image  # type: ignore
        with Image.open(img_path) as im:
            im = im.convert("RGB")
            im.thumbnail((160, 90))
            im.save(thumb, "PNG")
        return thumb
    except Exception:
        pass

    converter = shutil.which("magick") or shutil.which("convert")
    if converter:
        res = subprocess.run(
            [converter, str(img_path), "-thumbnail", "160x90^",
             "-gravity", "center", "-extent", "160x90", str(thumb)],
            capture_output=True, text=True
        )
        if res.returncode == 0 and thumb.exists():
            return thumb

    return img_path


def get_monitors() -> list[str]:
    try:
        result = subprocess.run(
            ["hyprctl", "monitors", "-j"],
            capture_output=True, text=True, check=True, timeout=3
        )
        monitors = json.loads(result.stdout)
        return [m["name"] for m in monitors]
    except (FileNotFoundError, subprocess.CalledProcessError,
            json.JSONDecodeError, subprocess.TimeoutExpired) as exc:
        raise RuntimeError(
            f"Could not query Hyprland monitors: {exc}\n"
            "Run inside an active Hyprland session."
        )


def _ensure_hyprpaper_running() -> None:
    if not shutil.which("hyprpaper"):
        raise RuntimeError("hyprpaper executable not found")
    pg = subprocess.run(["pgrep", "-x", "hyprpaper"], capture_output=True)
    if pg.returncode != 0:
        subprocess.Popen(["hyprpaper"], stdout=subprocess.DEVNULL,
                         stderr=subprocess.DEVNULL, start_new_session=True)
        time.sleep(0.8)


def apply_wallpaper(path: Path, dry_run: bool = False, sync_configs: bool = True) -> str:
    """
    Apply wallpaper across active monitors via hyprpaper IPC.
    Supports both Hyprpaper 0.8+ ("MONITOR,PATH,cover") and 0.7 fallback (preload + "MONITOR,PATH").
    """
    if sync_configs and not dry_run:
        sync_generated_configs(path)

    if dry_run:
        msg = f"DRY RUN: would apply {path}"
        print(msg)
        return msg

    _ensure_hyprpaper_running()
    monitors = get_monitors()
    if not monitors:
        raise RuntimeError("No active Hyprland monitors found.")

    applied = []
    for monitor in monitors:
        # Try Hyprpaper 0.8+ syntax first: "MONITOR,PATH,cover"
        cmd_v8 = ["hyprctl", "hyprpaper", "wallpaper", f"{monitor},{path},cover"]
        res = subprocess.run(cmd_v8, capture_output=True, text=True, timeout=5)
        out = (res.stdout + " " + res.stderr).strip()

        if res.returncode != 0 or ("ok" not in out.lower() and out != ""):
            # Fallback for Hyprpaper <= 0.7: preload + wallpaper "MONITOR,PATH"
            subprocess.run(["hyprctl", "hyprpaper", "preload", str(path)],
                           capture_output=True, text=True, timeout=5)
            res2 = subprocess.run(
                ["hyprctl", "hyprpaper", "wallpaper", f"{monitor},{path}"],
                capture_output=True, text=True, timeout=5
            )
            out2 = (res2.stdout + " " + res2.stderr).strip()
            if res2.returncode != 0 or ("err" in out2.lower() or "invalid" in out2.lower()):
                raise RuntimeError(
                    f"hyprpaper IPC failed on {monitor}: v0.8=[{out}] v0.7=[{out2}]"
                )
        applied.append(monitor)

    msg = f"applied {path.name} to {', '.join(applied)}"
    print(f"[OK] {msg}")
    return msg


def _apply_chosen_path(chosen: Path, dry_run: bool = False) -> None:
    if not chosen.is_file():
        raise RuntimeError(f"Selected wallpaper does not exist: {chosen}")

    theme_state = load_json(THEME_STATE, {"theme": "hyde", "accent": "purple"})
    wall_theme = chosen.parent.name
    valid_themes = {"hyde", "cyberpunk", "minimal", "tokyo-night"}

    # If user picked a wallpaper from another theme directory, update state appropriately
    active_theme = theme_state.get("theme", "hyde")
    if wall_theme in valid_themes:
        _, files = get_wallpapers(wall_theme)
        idx = next((i for i, f in enumerate(files) if f.resolve() == chosen.resolve()), 0)
        state = load_json(WALL_STATE, {})
        state[wall_theme] = idx
        save_json(WALL_STATE, state)

        if wall_theme != active_theme and not dry_run:
            # Switch active theme folder context or regenerate configs directly
            sys.path.insert(0, str(ROOT / "scripts"))
            import theme as theme_mgr  # noqa: E402
            themes, palettes, tstate = theme_mgr.load_settings()
            theme_mgr.generate_wallpaper_configs(
                chosen, themes[tstate["theme"]], palettes[tstate["accent"]]
            )
            apply_wallpaper(chosen, dry_run=dry_run, sync_configs=False)
            return

    apply_wallpaper(chosen, dry_run=dry_run, sync_configs=True)


def run_gallery(dry_run: bool = False) -> None:
    """Open graphical GTK3 thumbnail gallery, falling back to Wofi image thumbnails."""
    theme, files, _, index = get_selection()
    active_wall = files[index]
    gallery_script = ROOT / "scripts" / "wallpaper-gallery.py"

    if gallery_script.exists():
        res = subprocess.run(
            ["python3", str(gallery_script), "--theme", theme, "--active", str(active_wall)],
            capture_output=True, text=True
        )
        if res.returncode == 0 and res.stdout.strip():
            _apply_chosen_path(Path(res.stdout.strip()), dry_run=dry_run)
            return
        if res.returncode == 1:
            return  # User cancelled GTK3 gallery
        # returncode == 2 means GTK3 unavailable; fall back to Wofi with thumbnails

    # Wofi thumbnail fallback using img:<thumb>\ttext:<filename>
    if not shutil.which("wofi"):
        raise RuntimeError("Neither GTK3 (python3-gi) nor wofi is installed.")

    entries = []
    for f in files:
        thumb = _ensure_thumb_for_wofi(f)
        entries.append(f"img:{thumb}\ttext:{f.name}")

    res = subprocess.run(
        [
            "wofi", "--dmenu", "--allow-images",
            "--prompt", f"Wallpaper [{theme}]",
            "--insensitive", "--cache-file", "/dev/null",
            "--width", "620", "--height", "480",
        ],
        input="\n".join(entries), capture_output=True, text=True, timeout=90
    )
    selected_line = res.stdout.strip()
    if not selected_line:
        return

    chosen_name = selected_line.split("text:", 1)[-1].strip()
    match = next((f for f in files if f.name == chosen_name), None)
    if not match:
        raise RuntimeError(f"Wallpaper not found: {chosen_name}")
    _apply_chosen_path(match, dry_run=dry_run)


def main():
    parser = argparse.ArgumentParser(description="J-RICE wallpaper manager")
    parser.add_argument(
        "action",
        choices=["list", "status", "next", "prev", "random", "apply",
                 "gallery", "set", "set-path"]
    )
    parser.add_argument("target", nargs="?",
                        help="1-based index (for 'set') or file path (for 'set-path')")
    parser.add_argument("--dry-run", action="store_true",
                        help="Print what would happen without calling Hyprland")
    args = parser.parse_args()

    if args.action == "gallery":
        run_gallery(args.dry_run)
        return

    if args.action == "set-path":
        if not args.target:
            raise RuntimeError("'set-path' requires a file path argument.")
        _apply_chosen_path(Path(args.target), dry_run=args.dry_run)
        return

    theme, files, state, index = get_selection()

    if args.action == "list":
        for i, path in enumerate(files):
            marker = "  <==" if i == index else ""
            print(f"{i + 1:02d}. {path.name}{marker}")
        return

    if args.action == "status":
        print(f"Theme     : {theme}")
        print(f"Wallpaper : {files[index].name}")
        print(f"Position  : {index + 1}/{len(files)}")
        return

    if args.action == "set":
        if args.target is None:
            raise RuntimeError("'set' requires a 1-based index argument.")
        index = max(0, min(int(args.target) - 1, len(files) - 1))
    elif args.action == "next":
        index = (index + 1) % len(files)
    elif args.action == "prev":
        index = (index - 1) % len(files)
    elif args.action == "random":
        choices = [i for i in range(len(files)) if i != index]
        if choices:
            index = random.choice(choices)

    if args.action in {"next", "prev", "random", "set"}:
        state[theme] = index
        save_json(WALL_STATE, state)

    selected = files[index]
    print(f"Selected: {selected.name}")

    if args.action in {"apply", "next", "prev", "random", "set"}:
        apply_wallpaper(selected, dry_run=args.dry_run, sync_configs=True)


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, ValueError, KeyError, json.JSONDecodeError) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        sys.exit(1)
