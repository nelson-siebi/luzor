# Design System — LUZOR Web Portal

## Palette & Tokens (`web/styles.css`)
- **Ground (`--bg`)**: `#07090e` (Deep Night Tarmac)
- **Surface (`--surface`)**: `#0e131d` / **Raised (`--surface-raised`)**: `#141b29`
- **Text (`--text`)**: `#eef2f8` / **Muted (`--text-muted`)**: `#98a4b8`
- **Primary Action (`--cyan`)**: `#00d4ff` with ink `#03151d`
- **Secondary Action (`--amber`)**: `#ffb703` with ink `#181002`
- **Structural Borders (`--border`)**: `rgba(235, 242, 255, 0.11)` / **Active (`--border-strong`)**: `rgba(0, 212, 255, 0.45)`

## Typography
- **Display**: `Barlow Condensed` (400, 700, self-hosted WOFF2 in `web/assets/fonts/`)
- **Body / UI**: `Manrope` (variable 400–700, self-hosted WOFF2)
- **Telemetry / Numeric**: `JetBrains Mono` (`tabular-nums`)

## Media Provenance
All raster media in `web/assets/media/*.webp` are converted directly from real LUZOR Godot 4.6.1 captures (`cwebp -q 82 -resize 1280 0`).
