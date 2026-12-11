# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Stack

delegated: Static HTML5, modular CSS, and vanilla ES Modules (`web/`) served directly by Nginx on `luzor.izyboost.site` alongside a Python FastAPI/aiohttp backend (`server/`). Chosen for zero build-step overhead, instant First Contentful Paint on limited mobile connections, and zero extra CPU/RAM footprint on the shared 2 vCPU / 4 GB VPS.

## Users

- **Primary players (PC, Web, Android)**: Arcade/combat racing fans (especially in Cameroon & Francophone Africa as well as global browser/PC players) looking for fast, realistic-feeling street & coastal racing with controller support, local split-screen, LAN, and online multiplayer.
- **Competitors & friends**: Players joining public or private-code lobbies, climbing leaderboards, and syncing progress across Web and PC.
- **Studio Admins (Nelsius Studio)**: Administrators managing cars, tracks, content packs, announcements, Neutideus email campaigns, and platform configuration from `/admin`.

## Product Purpose

Transform **LUZOR** (Godot 4.6.1 arcade-combat racing game by **Nelsius Studio**) from a standalone game client into a unified, cross-platform racing ecosystem: an ultra-fast official web showcase & player portal (`luzor.izyboost.site`), unified accounts & progression synced across PC/Web/Android, modular on-demand content packs, online lobbies, and an administration back-office.

## Positioning

Authentic, locally anchored arcade-combat racing (inspired by Douala coastal/harbor, Akwa urban streets, Savanna circuits, and Tokyo night highways) engineered to boot fast even on constrained mobile networks and Intel HD Graphics while scaling up to full desktop realism.

## Operating Context

- **Game Client**: Godot 4.6.1-stable (`scenes/menu.tscn`, `scenes/main.tscn`) exported to Windows (`LUZOR.exe`), WebGL (`build/web/index.html`), and future Android (`.apk/.aab`).
- **Live Server**: Shared OVH VPS (`57.129.200.81`, 2 vCPU, 4 GB RAM) running `luzor-relay.service` behind Nginx (`https://luzor.izyboost.site`).
- **Email Provider**: Neutideus transactional & campaign email service (configured via Admin/environment).
- **Payment Integration (Planned / Compliance-gated)**: NelsiusPay (+237 Mobile Money / Orange Money) for shop & future regulated competitions.

## Capabilities and Constraints

- **Web Showcase & Portal**: Must load fast without embedding a heavy 3D game engine in the background of marketing pages; features smart `"JOUER MAINTENANT"` launch (WebGL fullscreen or PC `LUZOR.exe` download), real gameplay media, vehicle & circuit showcase, live leaderboard, unified login/register/profile/wallet UI, and `/admin` entry.
- **Account Sync**: Registration on Web with email verification code (Neutideus) + password reset; In-Game login on PC/Web/Android synced to the same account, preserving offline playability.
- **Constraint (Inferred from brief)**: Real-money wagering & payouts via NelsiusPay must remain gated behind legal/compliance validation and strict server-side HMAC verification; initial competitions use virtual rewards.
- **Constraint**: Never break existing Godot gameplay (`game_state.gd`, `car_controller.gd`, `network_manager.gd`, `main.gd`); all online platform bridges live in decoupled Autoloads.

## Brand Commitments

- **Name**: LUZOR by NELSIUS STUDIO.
- **Official Direction**: **Racing Cinematic** — realistic, high-contrast automotive craft without gratuitous neon clutter.
- **Official Unified Palette (Godot + Web + Admin)**:
  - **Night (`#080A0E`)**: Deep primary ground & cinematic vignette
  - **Graphite (`#141820`)**: Smoked glass/carbon surfaces and controls
  - **Electric (`#22E64A`)**: LUZOR electric green reserved strictly for primary actions, active/focus states, and performance indicators
  - **Silver (`#F2F5F8`)**: High-contrast headings, telemetry figures, and active labels
  - **Steel (`#8D99AE`)**: Secondary copy and crisp 1px structural borders
- **Visual Authority**: Real in-game 3D renders and captures from LUZOR (`Douala Harbor`, `Savane du Nord`, `Tokyo Néon`, 8-car roster) — never generic AI templates or placeholder stock cars.

## Evidence on Hand

- Real in-game captures in `C:/Users/nelson/.gemini/antigravity/brain/8422504b-059d-4972-a953-1689099201d4/`: `shot_blur_home_modes.png`, `shot_blur_garage.png`, `shot_lan_circuit_preview.png`, `shot_lan_online_vehicles_3d.png`, `shot_start_grid_checkered.png`, `shot_blur_online_v1.png`.
- Existing Godot databases: `scripts/data/car_database.gd` (8 vehicles) and `scripts/data/track_database.gd` (circuits & environments).
- Note: User counts, live leaderboard entries before backend launch, and future shop pricing are illustrative until connected to the live Python API.

## Product Principles

1. **Fast first impression**: Marketing and portal pages must render instantly with compressed WebP assets and deferred loading.
2. **Real game proof**: Every visual on the site reflects actual playable LUZOR cars, circuits, and HUDs.
3. **Cross-platform continuity**: One pilot profile across Web, PC, and Android, with offline fallback.
4. **Server-side authority**: Accounts, leaderboards, packs, and economy rules are validated on the Python backend.
5. **Controller-ready & accessible**: Clean keyboard/mouse accessibility on Web and full gamepad UX inside Godot.
