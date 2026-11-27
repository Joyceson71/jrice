#!/usr/bin/env python3
"""
J-RICE Theme Manager — non-destructive, atomic configuration generator.

Generates ONLY theme variable files and color fragments:
  - generated/theme-vars.css
  - generated/theme.css
  - generated/qt-colors.conf
  - hypr/lua/theme.lua
  - kitty/theme.conf
  - hypr/hyprpaper.conf
  - hypr/hyprlock.conf

Component stylesheets (waybar/style.css, wofi/style.css, swaync/style.css)
are NEVER overwritten.

When run inside Hyprland, reloads each daemon synchronously and reports real
[OK] / [WARN] / [FAIL] / [SKIP] status per component, exiting 1 on failure.
"""

import argparse
import json
import os
import shutil
import stat
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(os.environ.get("JRICE_ROOT") or Path(__file__).resolve().parent.parent)
THEMES_FILE = ROOT / "themes" / "catalog.json"
PALETTES_FILE = ROOT / "palettes" / "catalog.json"
STATE_FILE = ROOT / "state" / "theme.json"
WALL_STATE_FILE = ROOT / "state" / "wallpaper.json"
GENERATED_DIR = ROOT / "generated"
EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}


def read_json(path: Path) -> dict:
    with path.open(encoding="utf-8") as f:
        return json.load(f)


def atomic_write_text(path: Path, content: str) -> None:
    """Write file via same-directory temp file + os.replace to avoid partial writes."""
    path.parent.mkdir(parents=True, exist_ok=True)
    text = content.rstrip() + "\n"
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


def atomic_write_many(outputs: dict[Path, str]) -> None:
    """Stage all outputs first, then replace them with best-effort rollback."""
    staged: dict[Path, str] = {}
    backups: dict[Path, str | None] = {}
    committed: list[Path] = []
    try:
        for path, content in outputs.items():
            path.parent.mkdir(parents=True, exist_ok=True)
            fd, staged_name = tempfile.mkstemp(prefix=f".{path.name}.", dir=str(path.parent))
            staged[path] = staged_name
            with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as stream:
                stream.write(content.rstrip() + "\n")
            if path.is_dir() and not path.is_symlink():
                raise IsADirectoryError(f"Generated output path is a directory: {path}")
            if path.exists() and not path.is_symlink():
                os.chmod(staged_name, stat.S_IMODE(path.stat().st_mode))
            else:
                os.chmod(staged_name, 0o644)
            if path.exists() or path.is_symlink():
                fd, backup_name = tempfile.mkstemp(prefix=f".{path.name}.backup.", dir=str(path.parent))
                os.close(fd)
                os.unlink(backup_name)
                backups[path] = backup_name
            else:
                backups[path] = None

        for path, staged_name in staged.items():
            backup_name = backups[path]
            if backup_name is not None:
                os.replace(path, backup_name)
            committed.append(path)
            os.replace(staged_name, path)
    except Exception:
        for path in reversed(committed):
            backup_name = backups.get(path)
            try:
                path.unlink(missing_ok=True)
                if backup_name is None:
                    continue
                else:
                    os.replace(backup_name, path)
                    backups[path] = None
            except OSError:
                pass
        raise
    finally:
        for name in (*staged.values(), *(p for p in backups.values() if p)):
            try:
                os.unlink(name)
            except OSError:
                pass


def hex_to_rgb_tuple(hex_color: str) -> tuple[int, int, int]:
    h = hex_color.lstrip("#")
    if len(h) != 6:
        raise ValueError(f"Expected 6-digit hex color, got {hex_color!r}")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def load_settings():
    themes = read_json(THEMES_FILE)
    palettes = read_json(PALETTES_FILE)

    if STATE_FILE.exists():
        state = read_json(STATE_FILE)
    else:
        state = {"theme": "hyde", "accent": "purple"}

    if state.get("theme") not in themes:
        raise ValueError(f"Unknown theme: {state.get('theme')!r}")
    if state.get("accent") not in palettes:
        raise ValueError(f"Unknown accent: {state.get('accent')!r}")

    return themes, palettes, state


def resolve_active_wallpaper(theme_key: str, wall_state_override: dict | None = None) -> Path:
    """
    Resolve active wallpaper path from state/wallpaper.json + theme directory.
    Honors cross-theme 'active_path' override when present and valid.
    """
    if wall_state_override is not None:
        wall_state = wall_state_override
    else:
        wall_state = {}
        if WALL_STATE_FILE.exists():
            try:
                wall_state = read_json(WALL_STATE_FILE)
            except Exception:
                wall_state = {}

    active_override = wall_state.get("active_path")
    if isinstance(active_override, str) and active_override:
        wall_root = (ROOT / "wallpapers").resolve()
        candidate = (wall_root / active_override).resolve()
        try:
            candidate.relative_to(wall_root)
            if candidate.is_file() and candidate.suffix.lower() in EXTENSIONS:
                return candidate
        except ValueError:
            pass

    wallpaper_dir = ROOT / "wallpapers" / theme_key
    if not wallpaper_dir.is_dir():
        raise ValueError(f"Wallpaper directory not found: {wallpaper_dir}")

    papers = sorted(
        p for p in wallpaper_dir.iterdir()
        if p.is_file() and p.suffix.lower() in EXTENSIONS
    )
    if not papers:
        raise ValueError(f"No wallpapers found in {wallpaper_dir}")

    val = wall_state.get(theme_key, 0)
    if isinstance(val, str):
        wall_root = wallpaper_dir.resolve()
        candidate = (wallpaper_dir / val).resolve()
        try:
            candidate.relative_to(wall_root)
            if candidate.is_file() and candidate.suffix.lower() in EXTENSIONS:
                return candidate
        except ValueError:
            pass
        val = 0

    try:
        idx = int(val)
    except (TypeError, ValueError):
        idx = 0
    idx = max(0, min(idx, len(papers) - 1))
    return papers[idx]


def build_wallpaper_outputs(
    active_wall: Path,
    theme: dict,
    accent: dict,
    path_prefix: str | None = None,
) -> dict[Path, str]:
    """Build hypr/hyprpaper.conf and hypr/hyprlock.conf contents in memory."""
    bg = theme["background"]
    surface = theme["surface"]
    fg = theme["foreground"]
    muted = theme["muted"]
    primary = accent["primary"]
    secondary = accent["secondary"]
    rounding = int(theme["rounding"])

    wall_str = (
        f"{path_prefix.rstrip('/')}/{active_wall.relative_to(ROOT).as_posix()}"
        if path_prefix
        else active_wall.as_posix()
    )

    hyprpaper = f"""\
# J-RICE hyprpaper config — AUTO-GENERATED by theme.py
# Theme: {theme['name']}
ipc = true
splash = false

wallpaper {{
    monitor =
    path = {wall_str}
    fit_mode = cover
}}
"""

    sr, sg, sb = hex_to_rgb_tuple(surface)
    br, bgg, bb = hex_to_rgb_tuple(bg)
    fr, fg_c, fb = hex_to_rgb_tuple(fg)
    mr, mg, mb = hex_to_rgb_tuple(muted)
    pr, pg, pb = hex_to_rgb_tuple(primary)
    secr, secg, secb = hex_to_rgb_tuple(secondary)

    hyprlock = f"""\
# J-RICE hyprlock config — AUTO-GENERATED by theme.py
# Theme  : {theme['name']}
# Accent : {accent['name']}

$font = JetBrainsMono Nerd Font

general {{
    disable_loading_bar = false
    hide_cursor         = true
    grace               = 0
    no_fade_in          = false
}}

background {{
    monitor           =
    path              = {wall_str}
    color             = rgba({br}, {bgg}, {bb}, 1.0)
    blur_passes       = 3
    blur_size         = 6
    brightness        = 0.72
    contrast          = 0.90
    vibrancy          = 0.16
    vibrancy_darkness = 0.0
}}

input-field {{
    monitor           =
    size              = 300, 52
    outline_thickness = 2
    dots_size         = 0.25
    dots_spacing      = 0.30
    dots_center       = true
    dots_rounding     = -1
    outer_color       = rgba({pr}, {pg}, {pb}, 1.0)
    inner_color       = rgba({sr}, {sg}, {sb}, 0.88)
    font_color        = rgba({fr}, {fg_c}, {fb}, 1.0)
    font_family       = $font
    fade_on_empty     = false
    placeholder_text  = <i>Enter password...</i>
    hide_input        = false
    rounding          = {rounding}
    check_color       = rgba({secr}, {secg}, {secb}, 1.0)
    fail_color        = rgba(243, 139, 168, 1.0)
    fail_text         = <i>$FAIL ($ATTEMPTS)</i>
    capslock_color    = rgba(224, 175, 104, 1.0)
    position          = 0, -110
    halign            = center
    valign            = center
}}

label {{
    monitor     =
    text        = $TIME
    color       = rgba({fr}, {fg_c}, {fb}, 0.95)
    font_size   = 72
    font_family = $font Bold
    position    = 0, 170
    halign      = center
    valign      = center
}}

label {{
    monitor     =
    text        = cmd[update:60000] date +"%A, %d %B %Y"
    color       = rgba({mr}, {mg}, {mb}, 0.95)
    font_size   = 18
    font_family = $font
    position    = 0, 95
    halign      = center
    valign      = center
}}

label {{
    monitor     =
    text        = Locked ($USER)
    color       = rgba({pr}, {pg}, {pb}, 0.90)
    font_size   = 14
    font_family = $font
    position    = 0, -180
    halign      = center
    valign      = center
}}
"""

    return {
        ROOT / "hypr" / "hyprpaper.conf": hyprpaper,
        ROOT / "hypr" / "hyprlock.conf": hyprlock,
    }


def generate_wallpaper_configs(
    active_wall: Path,
    theme: dict,
    accent: dict,
    path_prefix: str | None = None,
) -> None:
    """Validate and atomically write hyprpaper.conf and hyprlock.conf."""
    outputs = build_wallpaper_outputs(active_wall, theme, accent, path_prefix=path_prefix)
    atomic_write_many(outputs)


def build_all_outputs(
    themes: dict,
    palettes: dict,
    state: dict,
    path_prefix: str | None = None,
    wall_state_override: dict | None = None,
) -> tuple[Path, dict[Path, str]]:
    """Validate all inputs and build all generated files in memory before writing."""
    theme = themes[state["theme"]]
    accent = palettes[state["accent"]]

    bg = theme["background"]
    surface = theme["surface"]
    fg = theme["foreground"]
    muted = theme["muted"]
    primary = accent["primary"]
    secondary = accent["secondary"]

    # Validate hex colors upfront before writing anything
    for c in (bg, surface, fg, muted, primary, secondary):
        hex_to_rgb_tuple(c)

    rounding = int(theme["rounding"])
    gaps_in = int(theme["gaps_in"])
    gaps_out = int(theme["gaps_out"])
    blur = str(bool(theme["blur"])).lower()

    css_vars = f"""\
/* J-RICE theme variables — AUTO-GENERATED, do not hand-edit.
   Component stylesheets import this file; layout CSS is never overwritten.
   Theme  : {theme['name']}
   Accent : {accent['name']}
*/
@define-color background    {bg};
@define-color surface       {surface};
@define-color foreground    {fg};
@define-color muted         {muted};
@define-color accent        {primary};
@define-color accent_alt    {secondary};
@define-color accent_dim    alpha({primary}, 0.25);
@define-color surface_dim   alpha({surface}, 0.85);
@define-color surface_hover alpha({surface}, 0.95);
"""

    lua = f"""\
-- J-RICE Hyprland theme module — AUTO-GENERATED by theme.py
-- Theme  : {theme['name']}
-- Accent : {accent['name']}

hl.config({{
    general = {{
        gaps_in = {gaps_in},
        gaps_out = {gaps_out},
        border_size = 2,
        resize_on_border = true,
        layout = "dwindle",
        col = {{
            active_border = {{
                colors = {{
                    "rgba({primary[1:]}ff)",
                    "rgba({secondary[1:]}ff)",
                }},
                angle = 45,
            }},
            inactive_border = "rgba({muted[1:]}55)",
        }},
    }},
    decoration = {{
        rounding = {rounding},
        active_opacity = 1.0,
        inactive_opacity = 0.94,
        blur = {{
            enabled = {blur},
            size = 6,
            passes = 2,
        }},
        shadow = {{
            enabled = true,
            range = 8,
            render_power = 3,
            color = "rgba(00000066)",
        }},
    }},
    animations = {{
        enabled = true,
    }},
}})
"""

    kitty = f"""\
# J-RICE kitty colours — AUTO-GENERATED by theme.py
# Theme  : {theme['name']}
# Accent : {accent['name']}

foreground              {fg}
background              {bg}
selection_foreground    {bg}
selection_background    {primary}
cursor                  {primary}
cursor_text_color       {bg}
url_color               {primary}

active_border_color     {primary}
inactive_border_color   {muted}
bell_border_color       {secondary}

active_tab_foreground   {fg}
active_tab_background   {surface}
inactive_tab_foreground {muted}
inactive_tab_background {bg}
tab_bar_background      {bg}

color0  {bg}
color1  #f7768e
color2  #9ece6a
color3  #e0af68
color4  {primary}
color5  #bb9af7
color6  #7dcfff
color7  {fg}

color8  {muted}
color9  #ff7a93
color10 #b9f27c
color11 #ff9e64
color12 {secondary}
color13 #c0caf5
color14 #a9e1f7
color15 #ffffff
"""

    qt_colors = f"""\
[ColorScheme]
active_colors=#ff{fg[1:]}, #ff{surface[1:]}, #ff{surface[1:]}, #ff{surface[1:]}, #ff{bg[1:]}, #ff{muted[1:]}, #ff{fg[1:]}, #ff{fg[1:]}, #ff{fg[1:]}, #ff{bg[1:]}, #ff{bg[1:]}, #ff{bg[1:]}, #ff{primary[1:]}, #ff{bg[1:]}, #ff{primary[1:]}, #ff{secondary[1:]}, #ff{surface[1:]}, #ff{bg[1:]}, #ff{surface[1:]}, #ff{fg[1:]}, #80{muted[1:]}
disabled_colors=#ff{muted[1:]}, #ff{surface[1:]}, #ff{surface[1:]}, #ff{surface[1:]}, #ff{bg[1:]}, #ff{muted[1:]}, #ff{muted[1:]}, #ff{muted[1:]}, #ff{muted[1:]}, #ff{bg[1:]}, #ff{bg[1:]}, #ff{bg[1:]}, #ff{surface[1:]}, #ff{muted[1:]}, #ff{primary[1:]}, #ff{secondary[1:]}, #ff{surface[1:]}, #ff{bg[1:]}, #ff{surface[1:]}, #ff{muted[1:]}, #80{muted[1:]}
inactive_colors=#ff{fg[1:]}, #ff{surface[1:]}, #ff{surface[1:]}, #ff{surface[1:]}, #ff{bg[1:]}, #ff{muted[1:]}, #ff{fg[1:]}, #ff{fg[1:]}, #ff{fg[1:]}, #ff{bg[1:]}, #ff{bg[1:]}, #ff{bg[1:]}, #ff{surface[1:]}, #ff{fg[1:]}, #ff{primary[1:]}, #ff{secondary[1:]}, #ff{surface[1:]}, #ff{bg[1:]}, #ff{surface[1:]}, #ff{fg[1:]}, #80{muted[1:]}
"""

    active_wall = resolve_active_wallpaper(state["theme"], wall_state_override=wall_state_override)
    outputs = {
        GENERATED_DIR / "theme-vars.css": css_vars,
        GENERATED_DIR / "theme.css": css_vars,
        GENERATED_DIR / "qt-colors.conf": qt_colors,
        ROOT / "hypr" / "lua" / "theme.lua": lua,
        ROOT / "kitty" / "theme.conf": kitty,
    }
    outputs.update(build_wallpaper_outputs(active_wall, theme, accent, path_prefix=path_prefix))
    return active_wall, outputs


def generate(
    themes: dict,
    palettes: dict,
    state: dict,
    path_prefix: str | None = None,
    state_to_save: dict | None = None,
    wall_state_to_save: dict | None = None,
) -> Path:
    """Validate everything in memory, then atomically write state + generated files."""
    active_wall, outputs = build_all_outputs(
        themes, palettes, state,
        path_prefix=path_prefix,
        wall_state_override=wall_state_to_save,
    )

    if state_to_save is not None:
        outputs[STATE_FILE] = json.dumps(state_to_save, indent=4)
    if wall_state_to_save is not None:
        outputs[WALL_STATE_FILE] = json.dumps(wall_state_to_save, indent=4)
    atomic_write_many(outputs)

    return active_wall


def _run(cmd: list[str], timeout: float = 5.0) -> subprocess.CompletedProcess:
    return subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)


def _uid_args() -> list[str]:
    return ["-u", str(os.getuid())] if hasattr(os, "getuid") else []


def _proc_running(name: str) -> bool:
    if not shutil.which("pgrep"):
        return False
    res = subprocess.run(["pgrep", *_uid_args(), "-x", name], capture_output=True, text=True)
    return res.returncode == 0


def _restart_detached(name: str, args: list[str], wait_sec: float = 0.6) -> tuple[str, str]:
    """Stop current user's exact process, launch detached, verify alive, clean up temp log."""
    if not shutil.which(name):
        return ("SKIP", f"{name} not installed")

    if _proc_running(name):
        subprocess.run(["pkill", *_uid_args(), "-x", name], capture_output=True)
        for _ in range(15):
            if not _proc_running(name):
                break
            time.sleep(0.1)

    fd, log_path = tempfile.mkstemp(prefix=f"jrice-{name}-", suffix=".log")
    try:
        with os.fdopen(fd, "w+", encoding="utf-8", errors="replace") as log_file:
            proc = subprocess.Popen(
                [name, *args],
                stdout=log_file,
                stderr=subprocess.STDOUT,
                start_new_session=True,
            )
            time.sleep(wait_sec)
            rc = proc.poll()
            if rc is not None:
                log_file.flush()
                log_file.seek(0)
                err_lines = [ln.strip() for ln in log_file.read().splitlines() if ln.strip()]
                tail = " | ".join(err_lines[-3:]) if err_lines else f"exit code {rc}"
                return ("FAIL", f"exited immediately ({tail})")
            return ("OK", f"restarted (pid {proc.pid})")
    except Exception as exc:
        return ("FAIL", str(exc))
    finally:
        try:
            os.unlink(log_path)
        except OSError:
            pass


def apply_gtk_qt_settings() -> tuple[str, str]:
    """Sync the optional Qt palette without changing desktop-wide GTK settings."""
    if not sys.platform.startswith("linux"):
        return ("SKIP", f"GTK/Qt reload skipped on {sys.platform}")

    notes = ["global GTK settings left unchanged"]
    status = "OK"

    qt_src = GENERATED_DIR / "qt-colors.conf"
    cfg_base = Path(os.environ.get("XDG_CONFIG_HOME") or (Path.home() / ".config"))
    if qt_src.exists():
        for qt_dir in (cfg_base / "qt5ct" / "colors", cfg_base / "qt6ct" / "colors"):
            try:
                qt_dir.mkdir(parents=True, exist_ok=True)
                shutil.copy2(qt_src, qt_dir / "jrice.conf")
            except OSError as exc:
                status = "WARN"
                notes.append(f"{qt_dir.parent.name}: {exc}")
        notes.append("qt5ct/qt6ct palette synced")

    return (status, ", ".join(notes))


def reload_daemons(active_wall: Path) -> list[tuple[str, str, str]]:
    """Reload running desktop daemons synchronously and return [(name, status, detail)]."""
    results: list[tuple[str, str, str]] = []
    in_hypr = bool(os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"))

    if not in_hypr:
        results.append((
            "session",
            "SKIP",
            "HYPRLAND_INSTANCE_SIGNATURE not set (not inside active Hyprland session)",
        ))
        results.append(("gtk/qt", *apply_gtk_qt_settings()))
        return results

    if shutil.which("hyprctl"):
        res = _run(["hyprctl", "reload"], timeout=5.0)
        out = (res.stdout + " " + res.stderr).strip()
        if res.returncode != 0 or any(k in out.lower() for k in ("err", "invalid", "fail")):
            results.append(("hyprland", "FAIL", out or f"exit {res.returncode}"))
        else:
            err_check = _run(["hyprctl", "configerrors"], timeout=3.0)
            cfg_errs = err_check.stdout.strip()
            if err_check.returncode == 0 and cfg_errs and "no config errors" not in cfg_errs.lower():
                results.append(("hyprland", "WARN", f"reloaded with configerrors: {cfg_errs}"))
            else:
                results.append(("hyprland", "OK", out or "reloaded"))
    else:
        results.append(("hyprland", "FAIL", "hyprctl not found"))

    results.append(("waybar", *_restart_detached("waybar", [])))

    if shutil.which("swaync-client") and _proc_running("swaync"):
        r1 = _run(["swaync-client", "-R"], timeout=3.0)
        r2 = _run(["swaync-client", "-rs"], timeout=3.0)
        if r1.returncode == 0 and r2.returncode == 0:
            results.append(("swaync", "OK", "reloaded config + CSS via swaync-client"))
        else:
            results.append(("swaync", *_restart_detached("swaync", [])))
    else:
        results.append(("swaync", *_restart_detached("swaync", [])))

    try:
        sys.path.insert(0, str(ROOT / "scripts"))
        import wallpaper as wp  # noqa: E402
        msg = wp.apply_wallpaper(active_wall, dry_run=False, sync_configs=False)
        results.append(("hyprpaper", "OK", msg))
    except Exception as exc:
        results.append(("hyprpaper", "FAIL", str(exc)))

    if _proc_running("kitty"):
        res = _run(["pkill", *_uid_args(), "-SIGUSR1", "-x", "kitty"], timeout=3.0)
        if res.returncode == 0:
            results.append(("kitty", "OK", "sent SIGUSR1 to running kitty instances"))
        else:
            results.append(("kitty", "WARN", res.stderr.strip() or f"pkill exit {res.returncode}"))
    else:
        results.append(("kitty", "SKIP", "no running kitty process"))

    results.append(("gtk/qt", *apply_gtk_qt_settings()))
    return results


def main():
    parser = argparse.ArgumentParser(description="J-RICE theme manager")
    sub = parser.add_subparsers(dest="command", required=True)

    sub.add_parser("status")

    reload_cmd = sub.add_parser("reload")
    reload_cmd.add_argument("--no-reload", action="store_true",
                            help="Generate config files only; do not signal running daemons")
    reload_cmd.add_argument("--path-prefix", default=None,
                            help="Override root path written into generated hyprpaper/hyprlock configs")

    set_cmd = sub.add_parser("set")
    set_cmd.add_argument("--theme", choices=["hyde", "cyberpunk", "minimal", "tokyo-night"])
    set_cmd.add_argument("--accent", choices=["purple", "blue", "pink", "green"])
    set_cmd.add_argument("--no-reload", action="store_true",
                         help="Generate config files only; do not signal running daemons")
    set_cmd.add_argument("--path-prefix", default=None,
                         help="Override root path written into generated hyprpaper/hyprlock configs")

    args = parser.parse_args()
    themes, palettes, state = load_settings()

    if args.command == "status":
        print(f"Theme  : {themes[state['theme']]['name']} ({state['theme']})")
        print(f"Accent : {palettes[state['accent']]['name']} ({state['accent']})")
        return

    state_to_save = None
    wall_state_to_save = None
    if args.command == "set":
        new_state = dict(state)
        theme_changed = bool(args.theme and args.theme != state["theme"])
        if args.theme:
            new_state["theme"] = args.theme
        if args.accent:
            new_state["accent"] = args.accent
        state = new_state
        state_to_save = state

        # Explicit theme switch clears any cross-theme wallpaper override
        if theme_changed and WALL_STATE_FILE.exists():
            try:
                wstate = read_json(WALL_STATE_FILE)
                if "active_path" in wstate:
                    wstate.pop("active_path", None)
                    wall_state_to_save = wstate
            except Exception:
                pass

    active_wall = generate(
        themes,
        palettes,
        state,
        path_prefix=args.path_prefix,
        state_to_save=state_to_save,
        wall_state_to_save=wall_state_to_save,
    )

    print("Generated theme configs:")
    print(f"  Theme     : {themes[state['theme']]['name']}")
    print(f"  Accent    : {palettes[state['accent']]['name']}")
    print(f"  Wallpaper : {active_wall.name}")

    if args.no_reload:
        print("Daemon reload skipped (--no-reload).")
        return

    results = reload_daemons(active_wall)
    print("Daemon reload results:")
    has_failure = False
    for name, status, detail in results:
        print(f"  [{status:4s}] {name:10s} - {detail}")
        if status == "FAIL":
            has_failure = True

    if has_failure:
        sys.exit(1)


if __name__ == "__main__":
    try:
        main()
    except Exception as exc:
        print(f"Error: {exc}", file=sys.stderr)
        sys.exit(1)
