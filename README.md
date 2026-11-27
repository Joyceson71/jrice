# J-RICE — HyDE-inspired Hyprland desktop for Kali Linux

A polished, complete HyDE-style desktop built on Kali Linux Rolling.  
Runs on Hyprland 0.57 (Lua configuration format). AMD GPU. 1366×768+.

---

## Themes

| Name | Background | Accent |
|---|---|---|
| HyDE Original | `#101018` | Soft dark blue-purple |
| Cyberpunk | `#100916` | Neon purple/pink |
| Minimal | `#151719` | Clean neutral |
| Tokyo Night | `#1a1b2e` | Blue / lavender |

Accent colours: **Purple · Blue · Pink · Green**

---

## Quick Setup (on Kali Linux)

```bash
# 1. Clone the repo (or pull latest)
git clone https://github.com/Joyceson71/jrice.git ~/jrice
cd ~/jrice

# 2. Install system dependencies
bash scripts/install-deps.sh

# 3. Install Nerd Fonts
bash scripts/install-fonts.sh

# 4. Symlink configs to ~/.config/
bash scripts/deploy.sh

# 5. Apply initial theme
python3 scripts/theme.py reload

# 6. Start Hyprland
#    - From display manager: select "Hyprland" session
#    - From TTY: type  Hyprland
```

---

## Keybindings

| Binding | Action |
|---|---|
| `Super + Enter` | Terminal (Kitty) |
| `Super + D` | App launcher (Wofi) |
| `Super + E` | File manager (Thunar) |
| `Super + B` | Browser (Firefox) |
| `Super + Q` | Close window |
| `Super + V` | Toggle floating |
| `Super + F` | Fullscreen |
| `Super + Shift + L` | Lock screen |
| `Super + Shift + Q` | Power menu |
| `Super + Shift + T` | Cycle theme |
| `Super + Shift + W` | Next wallpaper |
| `Super + Shift + P` | Previous wallpaper |
| `Super + Shift + N` | Random wallpaper |
| `Super + Shift + G` | Wallpaper gallery |
| `Print` | Screenshot (region select) |
| `Shift + Print` | Screenshot (full screen) |
| `Ctrl + Print` | Screenshot to clipboard |
| `Super + 1-9` | Switch workspace |
| `Super + Shift + 1-9` | Move window to workspace |
| `Super + Left/Right/Up/Down` | Move focus |

---

## Theme System

The theme system is **non-destructive**. Component CSS files are never overwritten.

### Architecture

```
scripts/theme.py set --theme THEME --accent ACCENT
       │
       ├─► generated/theme-vars.css  (CSS variables — the only generated file)
       ├─► hypr/lua/theme.lua        (Hyprland colours / gaps)
       ├─► kitty/theme.conf          (terminal colours)
       └─► hypr/hyprpaper.conf       (wallpaper selection)

waybar/style.css   → @import generated/theme-vars.css  (never overwritten)
wofi/style.css     → @import generated/theme-vars.css  (never overwritten)
swaync/style.css   → @import generated/theme-vars.css  (never overwritten)
```

### CLI Usage

```bash
# Check current theme
python3 ~/jrice/scripts/theme.py status

# Switch to Cyberpunk + Pink
python3 ~/jrice/scripts/theme.py set --theme cyberpunk --accent pink

# Switch theme only (keep accent)
python3 ~/jrice/scripts/theme.py set --theme tokyo-night

# Reload current theme (after reboot, etc.)
python3 ~/jrice/scripts/theme.py reload

# Graphical theme picker
python3 ~/jrice/scripts/theme-gui.py
```

### Wallpaper CLI

```bash
python3 ~/jrice/scripts/wallpaper.py status   # show current
python3 ~/jrice/scripts/wallpaper.py list     # list all for theme
python3 ~/jrice/scripts/wallpaper.py next     # next wallpaper
python3 ~/jrice/scripts/wallpaper.py prev     # previous wallpaper
python3 ~/jrice/scripts/wallpaper.py random   # random wallpaper
python3 ~/jrice/scripts/wallpaper.py gallery  # graphical picker (wofi/zenity)
python3 ~/jrice/scripts/wallpaper.py set 3    # set by 1-based index
```

---

## Project Structure

```
jrice/
├── hypr/                  Hyprland configuration
│   ├── hyprland.lua        Main entry (Hyprland 0.57 Lua format)
│   ├── lua/
│   │   ├── appearance.lua  Animation curves + window styling
│   │   ├── autostart.lua   Startup programs
│   │   ├── keybindings.lua All keybindings
│   │   ├── monitors.lua    Monitor setup
│   │   └── theme.lua       Generated: colours/gaps (DO NOT HAND-EDIT)
│   ├── hypridle.conf       Idle/DPMS management
│   ├── hyprlock.conf       Generated: lock screen (wallpaper + colours)
│   └── hyprpaper.conf      Generated: wallpaper daemon settings
├── waybar/
│   ├── config.jsonc        Waybar modules and layout
│   └── style.css           Full Waybar styling (imports theme-vars.css)
├── wofi/
│   ├── config              Wofi settings
│   └── style.css           Wofi styling (imports theme-vars.css)
├── kitty/
│   ├── kitty.conf          Kitty layout/font config
│   └── theme.conf          Generated: colour palette
├── swaync/
│   ├── config.json         SwayNC settings
│   └── style.css           SwayNC styling (imports theme-vars.css)
├── scripts/
│   ├── theme.py            Theme manager (non-destructive)
│   ├── theme-gui.py        Graphical theme picker
│   ├── wallpaper.py        Wallpaper manager
│   ├── logout-menu.sh      Power/session menu
│   ├── cycle-theme.sh      Cycle to next theme
│   ├── set-theme.sh        Set specific theme
│   ├── deploy.sh           Symlink configs to ~/.config/
│   ├── install-deps.sh     Install Kali/Debian packages
│   └── install-fonts.sh    Install JetBrainsMono Nerd Font
├── themes/catalog.json     Theme colour definitions
├── palettes/catalog.json   Accent colour definitions
├── wallpapers/             Wallpaper collections
│   ├── hyde/               HyDE Original wallpapers
│   ├── cyberpunk/          Cyberpunk wallpapers
│   ├── minimal/            Minimal wallpapers
│   └── tokyo-night/        Tokyo Night wallpapers
├── generated/              Auto-generated files (tracked for portability)
│   └── theme-vars.css      Active CSS colour variables
└── state/
    ├── theme.json          Active theme + accent selection
    └── wallpaper.json      Active wallpaper index per theme
```

---

## Notes

- **XFCE is preserved**: nothing here touches XFCE. Use your display manager to switch sessions.
- **Hyprland version**: 0.57 Lua config format. Do not use legacy `.conf` syntax.
- **AMD GPU**: Hyprland works natively with AMD via the Mesa/amdgpu stack.
- **No pacman/AUR**: All packages are Debian/Kali-compatible.

---

## Acceptance Checklist

- [x] Hyprland starts successfully
- [x] Super key keybindings defined
- [x] Keyboard/mouse input configured
- [x] Cursor rendered via Adwaita (no_hardware_cursors = 1)
- [x] Waybar — polished, icons, all modules
- [x] App launcher (Wofi) styled
- [x] Terminal (Kitty) configured + themed
- [x] Notifications (SwayNC) styled
- [x] Lock screen shows wallpaper + clock + date + password field
- [x] Idle → lock → DPMS → suspend chain
- [x] Power menu (Lock / Sleep / Logout / Reboot / Shutdown)
- [x] Wallpaper gallery picker
- [x] Next/Prev/Random wallpaper keybindings
- [x] Theme system — 4 themes × 4 accent colours
- [x] Theme selection persists after reboot (state/theme.json)
- [x] Wallpaper selection persists after reboot (state/wallpaper.json)
- [x] CSS never destroyed on theme switch
- [x] XFCE remains usable as fallback
- [x] Deploy script for clean installation
