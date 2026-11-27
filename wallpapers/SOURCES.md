# Wallpaper Collection Provenance & HyDE Verification

This file documents the verified origin of the wallpapers currently stored in `wallpapers/` compared against the upstream [HyDE-Project/hyde-themes](https://github.com/HyDE-Project/hyde-themes) repository.

> **Important:** The 25 images currently in `wallpapers/` are **not** the official `HyDE-Project/hyde-themes` wallpaper pack. They are preserved from your existing setup and consist of images from `Agundur-KDE/Wallpapers` plus third-party/local images.

---

## Current `wallpapers/` Inventory

### `wallpapers/hyde/` (7 files)
- **From `Agundur-KDE/Wallpapers`:** `floating-islands.png`, `honeycomb-nebula.png`, `south-pole.png`
- **Other / third-party:** `anime-girl-eyes-5120x2880-48954.png`, `lofi-girl-sad-mood-3840x2160-15317.jpg`, `lofi-girl-working-5120x2880-14820.jpg`, `model (2).png`

### `wallpapers/cyberpunk/` (6 files)
- **From `Agundur-KDE/Wallpapers`:** `cyborg-tiger.png`, `lava-tux.png`, `neon-rain.png`
- **Other / third-party:** `alone-silhouette-cityscape-hong-kong-city-pink-sky-4329x2886-3145.jpg`, `anime-girl-night-5120x2880-25111.jpg`, `castorice-butterfly-5120x2880-25920.jpg`

### `wallpapers/minimal/` (5 files)
- **From `Agundur-KDE/Wallpapers`:** `bonsai.png`, `sunset-dreamer.png`, `wayfarer.png`
- **Other / third-party:** `full-moon-night-sky-stars-moon-light-tree-man-surreal-3840x2095-5764.jpg`, `hatsune-miku-5644x2880-22725.jpg`

### `wallpapers/tokyo-night/` (7 files)
- **From `Agundur-KDE/Wallpapers`:** `anime-tux.png`, `giordano-bruno.png`, `penguin-path.png`
- **Other / third-party:** `2026134.jpg`, `241278.jpg`, `akaza-intense-demon-5120x2880-26029.jpg`, `lofi-boy-listening-3840x2160-15200.jpg`

---

## Official `HyDE-Project/hyde-themes` Reference

Verified against the upstream branches of `https://github.com/HyDE-Project/hyde-themes`:

| `jrice` Theme | Closest Official HyDE Branch | Verified Upstream Wallpapers |
|---|---|---|
| `hyde` | `Catppuccin-Mocha` | `1 rain_world.png`, `2 rain_world.png`, `3 rain_world.png`, `aesthetic_deer.png`, `apex_octane.jpg`, `black_hole_by_kurzgesagt.png`, `boat_abondoned.jpg`, `cat_leaves.png`, `escape_velocity.jpg`, `evening_sky.png`, `firewatch.jpg`, `forest_dark_winter.jpg`, `hanged_man_tree.jpg`, `rebellious_tower.png`, `switch_swirl.jpg` |
| `cyberpunk` | `Edge-Runner` | `cyberpunk_dave.png`, `david.jpg`, `lucy_1.jpg`, `lucy_2.png`, `lucy_rebecca.jpg` |
| `minimal` | `Graphite-Mono` | `chainsawman_sketch.png`, `gojo.png`, `japan_lake.jpg`, `limbo.jpg`, `min_mountain.jpg`, `mountain_snow.jpg`, `nier_2b.jpg`, `nier_mech.jpg`, `rocket.jpg`, `spring_bloom.jpg`, `wall_paint.jpg` |
| `tokyo-night` | `Tokyo-Night` | `cat_lofi_cafe.jpg`, `edger_lucy_neon.jpg`, `gas_station.gif`, `lowpoly_street.png`, `street.gif`, `tokyo_pink.png` |

To download the official `HyDE-Project/hyde-themes` wallpapers into `~/jrice/wallpapers-hyde-official/` without disturbing your existing collection, run:

```bash
bash ~/jrice/scripts/fetch-hyde-wallpapers.sh
```
