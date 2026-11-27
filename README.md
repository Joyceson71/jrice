# J-RICE — HyDE-inspired Hyprland desktop for Kali Linux

A modular HyDE-inspired Hyprland desktop configuration for Kali Linux Rolling (AMD GPU, Hyprland 0.57 Lua config).

---

## Themes & Accents

| Theme | Background | Surface | Accent options |
|---|---|---|---|
| `hyde` (HyDE Original) | `#101018` | `#191925` | `purple`, `blue`, `pink`, `green` |
| `cyberpunk` | `#100916` | `#1d1028` | `purple`, `blue`, `pink`, `green` |
| `minimal` | `#151719` | `#202427` | `purple`, `blue`, `pink`, `green` |
| `tokyo-night` | `#1a1b2e` | `#24253a` | `purple`, `blue`, `pink`, `green` |

---

## Setup on Kali Linux

Run from a TTY or XFCE session (XFCE is preserved intact):

```bash
git clone https://github.com/Joyceson71/jrice.git ~/jrice
cd ~/jrice

# 1. Install Kali/Debian packages (waybar, kitty, wofi, swaync, portals, GTK3/Pillow, wev, etc.)
bash scripts/install-deps.sh

# 2. Install JetBrainsMono Nerd Font
bash scripts/install-fonts.sh

# 3. Symlink configs into ~/.config/ (backs up existing non-symlinks)
bash scripts/deploy.sh

# 4. Start Hyprland from your display manager or TTY
Hyprland
```

---

## Keybindings (`hypr/lua/keybindings.lua`)

| Binding | Action |
|---|---|
| `Super + Enter` | Terminal (`kitty`) |
| `Super + D` | App launcher (`wofi --show drun`) |
| `Super + E` | File manager (`thunar`) |
| `Super + B` | Browser (`firefox-esr`) |
| `Super + Q` | Close active window |
| `Super + V` | Toggle floating |
| `Super + F` | Fullscreen |
| `Super + P` | Pseudotile |
| `Super + S` | Toggle dwindle split |
| `Super + Left/Right/Up/Down` | Move focus |
| `Super + Shift + Left/Right/Up/Down` | Move window |
| `Super + 1-9` / `Super + Shift + 1-9` | Switch / move to workspace |
| `Super + L` | Lock screen (`hyprlock`) |
| `Super + Shift + Q` | Power menu (`logout-menu.sh`) |
| `Super + M` | Exit Hyprland |
| `Super + Shift + R` | Reload Hyprland |
| `Super + N` | Toggle SwayNC notification center |
| `Super + Shift + W` / `P` / `N` | Next / Previous / Random wallpaper |
| `Super + Shift + G` | Thumbnail wallpaper gallery (`wallpaper-gallery.py`) |
| `Super + Shift + T` | Cycle theme |
| `Super + Ctrl + T` | Graphical theme & accent picker (`theme-gui.py`) |
| `Print` / `Shift + Print` / `Ctrl + Print` | Region / Full / Clipboard screenshot |

---

## Architecture

### Non-destructive Theme System (`scripts/theme.py`)
`theme.py` validates inputs upfront, writes atomically via temp-file replace, and never overwrites hand-crafted component CSS:

```text
scripts/theme.py set --theme THEME --accent ACCENT
  ├── generated/theme-vars.css   (@define-color variables, symlinked into ~/.config/{waybar,wofi,swaync}/theme-vars.css)
  ├── generated/qt-colors.conf   (Qt5ct / Qt6ct color palette)
  ├── hypr/lua/theme.lua         (Hyprland gaps, rounding, blur, borders)
  ├── kitty/theme.conf           (16-color terminal palette)
  ├── hypr/hyprpaper.conf        (Hyprpaper 0.8+ wallpaper {} block)
  └── hypr/hyprlock.conf         (Wallpaper backdrop, clock, date, input-field)
```

`scripts/deploy.sh` also creates `~/.config/jrice -> <repo>` and backs up any existing non-symlink files while preserving their directory structure, with automatic `ERR` rollback if deployment fails midway.

When run inside an active Hyprland session (`HYPRLAND_INSTANCE_SIGNATURE` set), `theme.py` reloads each daemon synchronously and reports `[OK]` / `[WARN]` / `[FAIL]` / `[SKIP]` per component (`hyprland`, `waybar`, `swaync`, `hyprpaper`, `kitty`, `gtk/qt`), returning exit code `1` on reload failure.

### Wallpaper Collection & Gallery
- Graphical thumbnail gallery: `python3 ~/jrice/scripts/wallpaper.py gallery` launches `scripts/wallpaper-gallery.py` (GTK3 `Gtk.FlowBox` with cached thumbnails in `~/.cache/jrice/thumbs/`) and falls back to Wofi `--allow-images` (`img:<thumb>\ttext:<name>`) if PyGObject/GTK3 is unavailable.
- Provenance audit: see [wallpapers/SOURCES.md](wallpapers/SOURCES.md). Existing wallpapers (`Agundur-KDE/Wallpapers` + third-party images) are preserved; run `bash scripts/fetch-hyde-wallpapers.sh` if you also want the official `HyDE-Project/hyde-themes` wallpapers downloaded separately.

---

## Verification Status (Requires Live Kali Hyprland Session)

Static configuration, Python syntax, and JSON/CSS generation checks pass offline; **live session tests must be run on the Kali machine inside Hyprland**:

- [ ] `bash scripts/install-deps.sh` & `bash scripts/deploy.sh` verified on Kali Rolling
- [ ] Hyprland 0.57 launches cleanly with AMD GPU and `1366x768` output
- [ ] Super key diagnosed & verified (`bash scripts/diagnose-super.sh` and `wev`)
- [ ] `hyprlock --config ~/.config/hypr/hyprlock.conf` verified against installed Hyprlock version (backdrop, clock, unlock)
- [ ] Waybar spacing/overflow & modules verified visually at `1366x768`
- [ ] D-Bus & XDG portals (`/usr/libexec/xdg-desktop-portal*`, `polkit-gnome`) verified via `${XDG_RUNTIME_DIR:-/tmp}/jrice-session-init.log`
- [ ] Theme & wallpaper live reload (`theme.py set`, `wallpaper.py gallery`) + reboot persistence verified
- [ ] XFCE fallback session verified intact
