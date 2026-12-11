---
name: luzor-racing-ux
description: >
  LUZOR permanent Racing Cinematic UI/UX & Godot 4.6.1 engineering standard (fills the game-ui-ux
  gap referenced by godot-ui-control and aligns all Godot skills strictly to Godot 4.6.1-stable).
  Use on EVERY LUZOR game UI, 3D showroom, HUD, or web portal task.
---

# LUZOR — Racing Cinematic UX & Godot 4.6.1 Standard

## 1. Strict Engine Alignment (Godot 4.6.1-stable)
The project runs **Godot `4.6.1.stable.official.14d19694e`** (Forward+ D3D12 on Windows, Mobile on Android, GL Compatibility on Web).
- **NEVER use Godot 4.7-only APIs** mentioned in generic community skills (`AreaLight3D`, `DrawableTexture2D`, `texture_blit` shaders, or 4.7-only Inspector properties).
- **Display stretch baseline** (`project.godot`): `1280x720`, `stretch/mode="canvas_items"`, `stretch/aspect="expand"`.
- **Never migrate Godot versions** without explicit user approval.

## 2. Official Visual Identity — Racing Cinematic
One unified palette across Godot (`scripts/ui/luzor_theme.gd`), Web (`web/styles.css`), and Admin (`web/admin.html`):
- **Night (`#080A0E`)** — Deep studio/tarmac ground.
- **Graphite (`#141820`)** — Smoked carbon surfaces & cards (`alpha 0.65–0.84`).
- **Electric (`#22E64A`)** — LUZOR Electric Green reserved **strictly** for primary actions, active/focus states, and performance metrics. No decorative neon clutter.
- **Silver (`#F2F5F8`)** — Primary typography & tabular telemetry figures.
- **Steel (`#8D99AE`)** — Secondary labels & crisp `1px` technical borders.

## 3. Screen-by-Screen UX Rules (Anti-"Web App" Discipline)
1. **Live 3D Always On**: Never bury the 3D vehicle or circuit behind an opaque black panel. Keep the showroom/camera alive with diegetic multi-angle transitions and subtle handheld sway.
2. **One Focus Per Screen**: Avoid dashboard overload. Reveal secondary details (rewards, specs, prices) progressively on selection/focus.
3. **Reference Benchmarks**:
   - **Garage (*Forza Horizon 5*)**: Bright/architectural studio reflections, car full-frame center, minimal peripheral UI, 360° camera.
   - **Circuits (*Gran Turismo 7*)**: Full-bleed panoramic venue backdrop + clean bottom bar with white vector track outline & length.
   - **Career (*Forza Festival*)**: Illustrated event cards with real race captures and clear chapter progression.
   - **Results (*Le Mans Ultimate*)**: Bold typographic podium (`1ST / 2ND / 3RD`) with tabular lap splits over live cars.
4. **Gamepad-First Zero Soft-Lock**: Every visible screen MUST hold an active `gui_get_focus_owner()`, respond to `B / Esc` consistently, and auto-recover focus on D-Pad/Arrow input.

## 4. Mandatory 6-Step Hybrid Workflow
1. **Comprendre** — Read target scripts/scenes & `LUZOR_MODERNIZATION_MASTERPLAN.md`.
2. **Analyser** — Identify dependencies, signal contracts, and visual/perf risks.
3. **Planifier** — Name exact files to modify/create and verification checks.
4. **Développer** — Implement modularly (never bloat `main_menu.gd` further; extract into `scripts/ui/core/`, `components/`, `pages/`, `showroom/`).
5. **Tester** — Run `tests/test_ui_layout.gd`, `tests/compile_shaders.gd`, and multi-resolution visual captures (`tests/capture_ui_matrix.ps1`), then inspect PNGs directly.
6. **Présenter** — Report exact changes, verified test outputs, and remaining risks.
