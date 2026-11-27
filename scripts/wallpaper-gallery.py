#!/usr/bin/env python3
"""
J-RICE Graphical Wallpaper Gallery (GTK3 + GdkPixbuf).

Displays cached 16:9 image thumbnails in a responsive grid styled with the active
J-RICE theme, with search filtering, theme tabs, keyboard navigation, and active badge.

Exit codes:
  0 -> prints selected wallpaper absolute path on stdout
  1 -> user cancelled / closed window (no changes made)
  2 -> GTK3 / PyGObject unavailable (wallpaper.py falls back to Wofi thumbnails)
"""

import argparse
import hashlib
import json
import os
import sys
import tempfile
from pathlib import Path

try:
    import gi
    gi.require_version("Gtk", "3.0")
    gi.require_version("Gdk", "3.0")
    gi.require_version("GdkPixbuf", "2.0")
    from gi.repository import Gdk, GdkPixbuf, GLib, Gtk
except Exception as exc:
    print(f"GTK3 unavailable: {exc}", file=sys.stderr)
    sys.exit(2)

ROOT = Path(os.environ.get("JRICE_ROOT") or Path(__file__).resolve().parent.parent)
THEMES_FILE = ROOT / "themes" / "catalog.json"
PALETTES_FILE = ROOT / "palettes" / "catalog.json"
THEME_STATE_FILE = ROOT / "state" / "theme.json"
THUMB_CACHE = Path(os.environ.get("XDG_CACHE_HOME") or (Path.home() / ".cache")) / "jrice" / "thumbs"
EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}
THUMB_W, THUMB_H = 260, 146


def load_json(path: Path, default):
    if path.exists():
        try:
            return json.loads(path.read_text(encoding="utf-8"))
        except Exception:
            pass
    return default


def get_thumb_path(img_path: Path) -> Path:
    THUMB_CACHE.mkdir(parents=True, exist_ok=True)
    st = img_path.stat()
    key = f"{img_path.as_posix()}|{st.st_mtime_ns}|{st.st_size}|{THUMB_W}x{THUMB_H}"
    digest = hashlib.sha1(key.encode("utf-8")).hexdigest()[:16]
    return THUMB_CACHE / f"{digest}.jpg"


def ensure_thumbnail(img_path: Path) -> Path:
    thumb = get_thumb_path(img_path)
    if thumb.exists():
        return thumb
    try:
        pixbuf = GdkPixbuf.Pixbuf.new_from_file_at_scale(
            str(img_path), THUMB_W, THUMB_H, False
        )
        fd, tmp_name = tempfile.mkstemp(prefix=".thumb-", suffix=".jpg", dir=str(THUMB_CACHE))
        os.close(fd)
        try:
            pixbuf.savev(tmp_name, "jpeg", ["quality"], ["88"])
            os.replace(tmp_name, thumb)
            return thumb
        except Exception:
            try:
                os.unlink(tmp_name)
            except OSError:
                pass
    except Exception:
        pass
    return img_path


class WallpaperGallery(Gtk.Window):
    def __init__(self, initial_theme: str, active_wall: Path | None):
        GLib.set_prgname("jrice-wallpaper-gallery")
        super().__init__(title="J-RICE Wallpaper Gallery")
        self.selected_path: Path | None = None
        self.current_filter_theme = initial_theme
        self.active_wall = active_wall

        themes = load_json(THEMES_FILE, {})
        palettes = load_json(PALETTES_FILE, {})
        state = load_json(THEME_STATE_FILE, {"theme": "hyde", "accent": "purple"})
        t = themes.get(state.get("theme", "hyde"), {
            "background": "#101018", "surface": "#191925",
            "foreground": "#e6e6f0", "muted": "#9292a8",
        })
        p = palettes.get(state.get("accent", "purple"), {"primary": "#bb9af7"})

        self.set_default_size(940, 560)
        self.set_position(Gtk.WindowPosition.CENTER)
        self.set_wmclass("jrice-wallpaper-gallery", "jrice-wallpaper-gallery")
        self.set_role("jrice-wallpaper-gallery")
        self.apply_css(t, p)

        root_box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=10)
        root_box.set_margin_top(12)
        root_box.set_margin_bottom(12)
        root_box.set_margin_start(14)
        root_box.set_margin_end(14)
        self.add(root_box)

        header = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        root_box.pack_start(header, False, False, 0)

        self.theme_combo = Gtk.ComboBoxText()
        ordered_themes = [initial_theme] + [
            k for k in ("hyde", "cyberpunk", "minimal", "tokyo-night") if k != initial_theme
        ] + ["all"]
        for k in ordered_themes:
            label = "All Themes" if k == "all" else themes.get(k, {}).get("name", k)
            self.theme_combo.append(k, label)
        self.theme_combo.set_active_id(initial_theme)
        self.theme_combo.connect("changed", self.on_filter_changed)
        header.pack_start(self.theme_combo, False, False, 0)

        self.search = Gtk.SearchEntry()
        self.search.set_placeholder_text("Search wallpapers...")
        self.search.connect("search-changed", self.on_filter_changed)
        header.pack_start(self.search, True, True, 0)

        cancel_btn = Gtk.Button(label="Cancel")
        cancel_btn.connect("clicked", lambda *_: self.close())
        header.pack_end(cancel_btn, False, False, 0)

        apply_btn = Gtk.Button(label="Apply Selected")
        apply_btn.get_style_context().add_class("suggested-action")
        apply_btn.connect("clicked", self.on_apply_clicked)
        header.pack_end(apply_btn, False, False, 0)

        scroll = Gtk.ScrolledWindow()
        scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        root_box.pack_start(scroll, True, True, 0)

        self.flow = Gtk.FlowBox()
        self.flow.set_valign(Gtk.Align.START)
        self.flow.set_max_children_per_line(4)
        self.flow.set_min_children_per_line(2)
        self.flow.set_selection_mode(Gtk.SelectionMode.SINGLE)
        self.flow.set_column_spacing(12)
        self.flow.set_row_spacing(12)
        self.flow.set_activate_on_single_click(False)
        self.flow.connect("child-activated", self.on_child_activated)
        scroll.add(self.flow)

        self.status_lbl = Gtk.Label(xalign=0)
        self.status_lbl.get_style_context().add_class("dim-label")
        root_box.pack_end(self.status_lbl, False, False, 0)

        self.connect("key-press-event", self.on_key_press)
        self.connect("destroy", Gtk.main_quit)

        self.populate()

    def apply_css(self, theme: dict, palette: dict):
        css = f"""
        window {{
            background-color: {theme['background']};
            color: {theme['foreground']};
            font-family: "JetBrainsMono Nerd Font", "JetBrains Mono", sans-serif;
        }}
        entry, combobox button {{
            background-color: {theme['surface']};
            color: {theme['foreground']};
            border: 1px solid {palette['primary']};
            border-radius: 8px;
            padding: 6px 10px;
        }}
        button.suggested-action {{
            background-color: {palette['primary']};
            color: {theme['background']};
            font-weight: bold;
            border-radius: 8px;
            padding: 6px 14px;
        }}
        flowboxchild {{
            background-color: {theme['surface']};
            border: 2px solid transparent;
            border-radius: 10px;
            padding: 8px;
        }}
        flowboxchild:selected {{
            border-color: {palette['primary']};
            background-color: alpha({palette['primary']}, 0.16);
        }}
        .wall-active {{
            color: {palette['primary']};
            font-weight: bold;
        }}
        .dim-label {{
            color: {theme['muted']};
            font-size: 11px;
        }}
        """.encode("utf-8")
        provider = Gtk.CssProvider()
        provider.load_from_data(css)
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        )

    def collect_images(self) -> list[tuple[str, Path]]:
        selected_theme = self.theme_combo.get_active_id() or self.current_filter_theme
        query = self.search.get_text().strip().lower()
        items: list[tuple[str, Path]] = []
        folders = (
            ["hyde", "cyberpunk", "minimal", "tokyo-night"]
            if selected_theme == "all"
            else [selected_theme]
        )
        for tkey in folders:
            folder = ROOT / "wallpapers" / tkey
            if not folder.is_dir():
                continue
            for p in sorted(folder.iterdir()):
                if p.is_file() and p.suffix.lower() in EXTENSIONS:
                    if query and query not in p.name.lower() and query not in tkey.lower():
                        continue
                    items.append((tkey, p))
        return items

    @staticmethod
    def _same_path(a: Path | None, b: Path | None) -> bool:
        if a is None or b is None:
            return False
        try:
            return a.resolve() == b.resolve()
        except OSError:
            return str(a) == str(b)

    def populate(self):
        for child in self.flow.get_children():
            self.flow.remove(child)

        items = self.collect_images()
        for tkey, path in items:
            thumb_path = ensure_thumbnail(path)
            card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)

            try:
                pb = GdkPixbuf.Pixbuf.new_from_file_at_scale(str(thumb_path), THUMB_W, THUMB_H, False)
                img = Gtk.Image.new_from_pixbuf(pb)
            except Exception:
                img = Gtk.Image.new_from_icon_name("image-x-generic", Gtk.IconSize.DIALOG)
            card.pack_start(img, False, False, 0)

            is_active = self._same_path(path, self.active_wall)
            prefix = "★ " if is_active else ""
            caption = Gtk.Label(label=f"{prefix}{path.name}")
            caption.set_ellipsize(3)
            caption.set_max_width_chars(28)
            if is_active:
                caption.get_style_context().add_class("wall-active")
            card.pack_start(caption, False, False, 0)

            sub = Gtk.Label(label=tkey)
            sub.get_style_context().add_class("dim-label")
            card.pack_start(sub, False, False, 0)

            child = Gtk.FlowBoxChild()
            child.wall_path = path
            child.add(card)
            self.flow.add(child)

        self.flow.show_all()
        self.status_lbl.set_text(
            f"{len(items)} wallpaper(s) — Enter or double-click to apply, Esc to cancel"
        )

        for child in self.flow.get_children():
            if self._same_path(child.wall_path, self.active_wall):
                self.flow.select_child(child)
                break

    def on_filter_changed(self, *_args):
        self.populate()

    def accept_child(self, child):
        if child is not None and hasattr(child, "wall_path"):
            self.selected_path = child.wall_path
            self.close()

    def on_child_activated(self, _flow, child):
        self.accept_child(child)

    def on_apply_clicked(self, _btn):
        selected = self.flow.get_selected_children()
        if selected:
            self.accept_child(selected[0])

    def on_key_press(self, _widget, event):
        if event.keyval == Gdk.KEY_Escape:
            self.selected_path = None
            self.close()
            return True
        if event.keyval in (Gdk.KEY_Return, Gdk.KEY_KP_Enter) and not self.search.has_focus():
            selected = self.flow.get_selected_children()
            if selected:
                self.accept_child(selected[0])
                return True
        return False


def main():
    parser = argparse.ArgumentParser(description="J-RICE graphical wallpaper gallery")
    parser.add_argument("--theme", default=None)
    parser.add_argument("--active", default=None)
    args = parser.parse_args()

    theme = args.theme or load_json(THEME_STATE_FILE, {"theme": "hyde"}).get("theme", "hyde")
    active = Path(args.active) if args.active else None

    win = WallpaperGallery(theme, active)
    win.show_all()
    Gtk.main()

    if win.selected_path is not None:
        print(str(win.selected_path))
        sys.exit(0)
    sys.exit(1)


if __name__ == "__main__":
    main()
