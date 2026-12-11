# Design System — LUZOR (Racing Cinematic Official Standard)

> **Single source of truth** shared by the Godot 4.6.1 game client (`scripts/ui/luzor_theme.gd`) and the Official Web Portal (`web/styles.css`).

## Official Palette Tokens
- **Night (`--bg` / `COL_NIGHT`)**: `#080A0E` — Deep studio/tarmac ground
- **Graphite (`--surface` / `COL_GRAPHITE`)**: `#141820` — Smoked carbon surfaces & cards (`#1C222D` raised)
- **Electric (`--electric` / `COL_ACCENT`)**: `#22E64A` (ink `#06130A`) — Reserved strictly for primary CTAs, active/gamepad-focus states, and performance telemetry. Never used as decorative neon clutter.
- **Silver (`--text` / `COL_TEXT`)**: `#F2F5F8` — Primary headings, values, and crisp legibility
- **Steel (`--text-muted` / `COL_MUTED`)**: `#8D99AE` — Secondary labels and `1px` technical borders (`rgba(141, 153, 174, 0.22)`)

## Typography
- **Display**: `Barlow Condensed` (400, 700, self-hosted WOFF2)
- **Body / UI**: `Manrope` (variable 400–700, self-hosted WOFF2)
- **Telemetry / Lap Times**: `JetBrains Mono` (`tabular-nums`)

## Screen Craft Benchmarks
- **Garage** (*Forza Horizon 5*): Full-frame vehicle in realistic architectural studio, minimal peripheral UI, free 360° camera.
- **Circuits** (*Gran Turismo 7*): Full-screen panoramic venue view + clean bottom bar with white vector track layout and length.
- **Career** (*Forza Horizon Festival*): Visual event tiles anchored by real captures; rewards revealed cleanly on focus.
- **Results** (*Le Mans Ultimate*): Bold typographic podium (`1ST / 2ND / 3RD`) with tabular lap splits over live 3D cars.

## Media Provenance
All raster media in `web/assets/media/*.webp` are converted directly from real LUZOR Godot 4.6.1 captures (`cwebp -q 84 -resize 1280 0`).
