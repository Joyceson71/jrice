#!/usr/bin/env python3
"""
J-RICE Wallpaper Manager.

Manages theme-specific wallpaper collections, next/prev/random cycling,
thumbnail generation, graphical gallery selection, cross-theme wallpaper
override persistence, and Hyprpaper 0.8+ / 0.7 IPC application.
"""

import argparse
import hashlib
import json
import os
import random
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(os.environ.get("JRICE_ROOT") or Path(__file__).resolve().parent.parent)
THEME_STATE = ROOT / "state" / "theme.json"
WALL_STATE = ROOT / "state" / "wallpaper.json"
WALL_ROOT = (ROOT / "wallpapers").resolve()
THUMB_CACHE = Path(os.environ.get("XDG_CACHE_HOME") or (Path.home() / ".cache")) / "jrice" / "thumbs"
EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}


def load_json(path: Path, default):
    if path.exists():
        try:
            return json.loads(path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            pass
    return default


def save_json(path: Path, data: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    text = json.dumps(data, indent=4) + "\n"
    fd, tmp_name = tempfile.mkstemp(prefix=f".{path.name}.", dir=str(path.parent))
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        os.replace(tmp_name, path)
    except Exception:
        try:
            os.unlink(tmp_name)
        except OSError:
            pass
        raise


def get_wallpapers(theme_override: str | None = None) -> tuple[str, list[Path]]:
    theme = theme_override or load_json(THEME_STATE, {"theme": "hyde"}).get("theme", "hyde")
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


def get_selection() -> tuple[str, list[Path], dict, int, Path]:
    theme, files = get_wallpapers()
    state = load_json(WALL_STATE, {})
    val = state.get(theme, 0)
    if isinstance(val, str):
        matches = [i for i, p in enumerate(files) if p.name == val]
        index = matches[0] if matches else 0
    else:
        try:
            index = int(val)
        except (TypeError, ValueError):
            index = 0
    index = max(0, min(index, len(files) - 1))

    active_file = files[index]
    override = state.get("active_path")
    if isinstance(override, str) and override:
        cand = (WALL_ROOT / override).resolve()
        try:
            cand.relative_to(WALL_ROOT)
            if cand.is_file() and cand.suffix.lower() in EXTENSIONS:
                active_file = cand
        except ValueError:
            pass

    return theme, files, state, index, active_file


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


def ensure_thumbnail(img_path: Path, size: tuple[int, int] = (160, 90)) -> Path:
    """Generate and cache a thumbnail image for Wofi --allow-images fallback."""
    THUMB_CACHE.mkdir(parents=True, exist_ok=True)
    st = img_path.stat()
    w, h = size
    key = f"{img_path.as_posix()}|{st.st_mtime_ns}|{st.st_size}|{w}x{h}"
    thumb = THUMB_CACHE / f"wofi-{hashlib.sha1(key.encode('utf-8')).hexdigest()[:16]}.png"
    if thumb.exists():
        return thumb

    try:
        from PIL import Image  # type: ignore
        with Image.open(img_path) as im:
            im = im.convert("RGB")
            im.thumbnail((w, h))
            im.save(thumb, "PNG")
        return thumb
    except Exception:
        pass

    converter = shutil.which("magick") or shutil.which("convert")
    if converter:
        res = subprocess.run(
            [converter, str(img_path), "-thumbnail", f"{w}x{h}^",
             "-gravity", "center", "-extent", f"{w}x{h}", str(thumb)],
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
        return [m["name"] for m in monitors if "name" in m]
    except (FileNotFoundError, subprocess.CalledProcessError,
            json.JSONDecodeError, subprocess.TimeoutExpired) as exc:
        raise RuntimeError(
            f"Could not query Hyprland monitors: {exc}\n"
            "Run inside an active Hyprland session."
        )


def _ensure_hyprpaper_running() -> None:
    if not shutil.which("hyprpaper"):
        raise RuntimeError("hyprpaper executable not found")
    uid_args = ["-u", str(os.getuid())] if hasattr(os, "getuid") else []
    pg = subprocess.run(["pgrep", *uid_args, "-x", "hyprpaper"], capture_output=True)
    if pg.returncode != 0:
        subprocess.Popen(["hyprpaper"], stdout=subprocess.DEVNULL,
                         stderr=subprocess.DEVNULL, start_new_session=True)
        time.sleep(0.8)


def _ipc_failed(res: subprocess.CompletedProcess) -> bool:
    out = (res.stdout + " " + res.stderr).strip().lower()
    if res.returncode != 0:
        return True
    return any(tok in out for tok in ("error", "invalid", "fail", "unknown"))


def apply_wallpaper(path: Path, dry_run: bool = False, sync_configs: bool = True) -> str:
    """
    Apply wallpaper across active monitors via hyprpaper IPC.
    Tries Hyprpaper 0.8+ ("MONITOR,PATH,cover") then falls back to <=0.7 preload+wallpaper.
    """
    if not path.is_file():
        raise RuntimeError(f"Wallpaper file does not exist: {path}")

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
        res = subprocess.run(
            ["hyprctl", "hyprpaper", "wallpaper", f"{monitor},{path},cover"],
            capture_output=True, text=True, timeout=5
        )
        if _ipc_failed(res):
            subprocess.run(["hyprctl", "hyprpaper", "preload", str(path)],
                           capture_output=True, text=True, timeout=5)
            res2 = subprocess.run(
                ["hyprctl", "hyprpaper", "wallpaper", f"{monitor},{path}"],
                capture_output=True, text=True, timeout=5
            )
            if _ipc_failed(res2):
                out1 = (res.stdout + " " + res.stderr).strip()
                out2 = (res2.stdout + " " + res2.stderr).strip()
                raise RuntimeError(
                    f"hyprpaper IPC failed on {monitor}: v0.8=[{out1}] v0.7=[{out2}]"
                )
        applied.append(monitor)

    # Update generated files only after every monitor accepted the wallpaper.
    # This keeps a failed IPC attempt from pointing hyprpaper/hyprlock at an
    # image that is not actually displayed.
    if sync_configs:
        sync_generated_configs(path)

    msg = f"applied {path.name} to {', '.join(applied)}"
    print(f"[OK] {msg}")
    return msg


def validate_wallpaper_path(raw_path: Path) -> Path:
    """Resolve and validate that raw_path is a readable image inside wallpapers/."""
    try:
        resolved = raw_path.resolve()
    except OSError as exc:
        raise RuntimeError(f"Invalid path {raw_path}: {exc}") from exc

    try:
        resolved.relative_to(WALL_ROOT)
    except ValueError as exc:
        raise RuntimeError(f"Wallpaper path must reside inside {WALL_ROOT}: {resolved}") from exc

    if not resolved.is_file() or resolved.suffix.lower() not in EXTENSIONS:
        raise RuntimeError(f"Not a valid wallpaper image: {resolved}")
    if not os.access(resolved, os.R_OK):
        raise RuntimeError(f"Wallpaper file is not readable: {resolved}")
    return resolved


def apply_chosen_path(chosen: Path, dry_run: bool = False) -> Path:
    """
    Persist wallpaper selection cleanly, maintaining consistency even when
    selecting a wallpaper from a different theme directory.
    """
    resolved = validate_wallpaper_path(chosen)
    theme_state = load_json(THEME_STATE, {"theme": "hyde", "accent": "purple"})
    active_theme = theme_state.get("theme", "hyde")
    wall_theme = resolved.parent.name
    valid_themes = {"hyde", "cyberpunk", "minimal", "tokyo-night"}

    state = load_json(WALL_STATE, {})
    if wall_theme in valid_themes:
        _, files = get_wallpapers(wall_theme)
        idx = next((i for i, f in enumerate(files) if f.resolve() == resolved), 0)
        state[wall_theme] = idx

    if wall_theme == active_theme:
        state.pop("active_path", None)
    else:
        state["active_path"] = resolved.relative_to(WALL_ROOT).as_posix()

    apply_wallpaper(resolved, dry_run=dry_run, sync_configs=not dry_run)
    if not dry_run:
        save_json(WALL_STATE, state)
    return resolved


def run_gallery(dry_run: bool = False) -> None:
    """Open GTK3 thumbnail gallery, falling back to Wofi thumbnail mode."""
    theme, _, _, _, active_wall = get_selection()
    gallery_script = ROOT / "scripts" / "wallpaper-gallery.py"

    if gallery_script.exists():
        res = subprocess.run(
            ["python3", str(gallery_script), "--theme", theme, "--active", str(active_wall)],
            capture_output=True, text=True
        )
        if res.returncode == 0:
            picked = res.stdout.strip()
            if picked:
                apply_chosen_path(Path(picked), dry_run=dry_run)
            return
        if res.returncode == 1:
            return  # Cancelled cleanly: do not touch state or wallpaper

    # Wofi thumbnail fallback
    if not shutil.which("wofi"):
        raise RuntimeError("Neither GTK3 (python3-gi) nor wofi is available.")

    _, files = get_wallpapers(theme)
    entries = []
    name_map: dict[str, Path] = {}
    for f in files:
        thumb = ensure_thumbnail(f)
        safe_label = f.name.replace("\t", " ").replace("\n", " ")
        name_map[safe_label] = f
        entries.append(f"img:{thumb}\ttext:{safe_label}")

    res = subprocess.run(
        [
            "wofi", "--dmenu", "--allow-images",
            "--prompt", f"Wallpaper [{theme}]",
            "--insensitive", "--cache-file", "/dev/null",
            "--width", "640", "--height", "480",
        ],
        input="\n".join(entries), capture_output=True, text=True, timeout=120
    )
    selected_line = res.stdout.strip()
    if res.returncode != 0 or not selected_line:
        return  # Cancelled cleanly

    chosen_name = selected_line.split("text:", 1)[-1].strip()
    match = name_map.get(chosen_name)
    if match is None:
        raise RuntimeError(f"Wallpaper not found: {chosen_name}")
    apply_chosen_path(match, dry_run=dry_run)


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
        apply_chosen_path(Path(args.target), dry_run=args.dry_run)
        return

    theme, files, state, index, active_file = get_selection()

    if args.action == "list":
        for i, path in enumerate(files):
            marker = "  <==" if path.resolve() == active_file.resolve() else ""
            print(f"{i + 1:02d}. {path.name}{marker}")
        return

    if args.action == "status":
        print(f"Theme     : {theme}")
        print(f"Wallpaper : {active_file.name}")
        if active_file.parent.name != theme:
            print(f"Collection: {active_file.parent.name} (cross-theme selection)")
        else:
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

    state_changed = args.action in {"next", "prev", "random", "set"}
    if state_changed:
        state[theme] = index
        state.pop("active_path", None)
        selected = files[index]
    else:
        selected = active_file

    print(f"Selected: {selected.name}")

    if args.action in {"apply", "next", "prev", "random", "set"}:
        apply_wallpaper(selected, dry_run=args.dry_run, sync_configs=not args.dry_run)
        if state_changed and not args.dry_run:
            save_json(WALL_STATE, state)


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, ValueError, KeyError, json.JSONDecodeError) as exc:
        print(f"Error: {exc}", file=sys.stderr)
        sys.exit(1)
