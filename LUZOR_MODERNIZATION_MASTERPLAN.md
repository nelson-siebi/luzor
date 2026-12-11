# LUZOR — Modernization Masterplan (Référence Permanente)

> **Statut** : Phase 0 (Audit technique approfondi) terminée — Document de référence permanent du dépôt.
> **Direction officielle** : **Racing Cinematic** · **Périmètre** : Jeu Godot (PC / Web / Android) + Site Web (`luzor.izyboost.site`) · **Workflow IA** : Hybride (Antigravity + MCP Godot + CLI) · **Objectif graphique** : Très réaliste & optimisé (adaptatif matériel, sans sacrifier les PC modestes comme Intel HD 620).

---

## 1. Résultats de la Phase 0 — Audit Technique Réel

### 1.1 Moteur, MCP Godot & Environnement
- **Version Godot vérifiée (MCP `get_godot_version`)** : `4.6.1.stable.official.14d19694e` (NE PAS migrer précipitamment vers 4.7).
- **Structure projet (MCP `get_project_info`)** : `3` scènes principales (`scenes/menu.tscn`, `scenes/main.tscn`, `node_3d.tscn`), `22` scripts GDScript, `181` assets.
- **Capacités réelles du MCP `godot`** :
  - Disponibles : `launch_editor`, `run_project`, `get_debug_output`, `stop_project`, `get_godot_version`, `list_projects`, `get_project_info`, `create_scene`, `add_node`, `load_sprite`, `export_mesh_library`, `save_scene`, `get_uid`, `update_project_uids`.
  - Non fournies nativement par le MCP : capture d'écran automatisée et simulation d'entrées manette → compensées par notre **pipeline CLI Godot** (`--capture-menu`, `tests/test_ui_layout.gd`, `tests/compile_shaders.gd`, `check_3d_scene.gd`).
- **Compétences Antigravity installées** :
  - `impeccable` (Web / Design System).
  - `.agents/skills/godot-ui-control`, `godot-3d-essentials`, `godot-shaders`, `godot-multiplayer`.
  - **Écart constaté** : ces 4 skills documentent Godot **4.7** (ex. `AreaLight3D`, `DrawableTexture2D`) alors que LUZOR tourne sur **4.6.1** ; de plus `game-ui-ux` (référencé par `godot-ui-control`) est absent. **Action Phase 1** : créer une couche de règles permanentes LUZOR (Godot 4.6.1 strict + `game-ui-ux` Racing Cinematic).

### 1.2 Dette Technique & Taille Réelle des Scripts
| Script | Lignes | Constat | Décision |
|---|---:|---|---|
| `scripts/ui/main_menu.gd` | **4 220** | Monolithe critique : 9 écrans + showroom 3D + caméra + transitions + remapping + LAN + Online + Auth | **À découper progressivement (Phase 2)** |
| `scripts/main.gd` | 1 654 | Course + spawn + HUD + audio + résultats | **À conserver & modulariser l'écran Résultats** |
| `scripts/track_builder.gd` | 1 368 | Génération procédurale 3 circuits (`Douala`, `Tokyo`, `Savane`) | **À enrichir (Phase 4 — kits urbains & LOD)** |
| `scripts/car_controller.gd` | 1 240 | Physique arcade, pouvoirs, clavier/manette/tactile | **À conserver (ne pas casser le gameplay)** |
| `scripts/hud.gd` | 1 122 | HUD course + résultats | **À refondre visuellement (Phase 3)** |
| `scripts/net/network_manager.gd` | 762 | ENet LAN + WebSocket Online | **À conserver & fiabiliser** |
| `scripts/core/game_state.gd` | 647 | Profil, sauvegardes, bindings, qualité graphique | **À conserver** |
| `scripts/car_mesh_factory.gd` | 484 | Instanciation voitures + shaders carrosserie | **À étendre pour multi-modèles GLB (Phase 4)** |
| Autoloads modulaires récents | 36–234 | `content_manager.gd`, `adaptive_quality_manager.gd`, `api_client.gd`, `auth_manager.gd` | **À conserver (architecture propre)** |

### 1.3 Inventaire Réel des Ressources 3D (`assets/car/`)
- **8 véhicules** dans `scripts/data/car_database.gd`, mais seulement **2 modèles GLB utilisés** :
  - `assets/car/sport_car.glb` (`11,23 Mo`) — partagé par 6 voitures.
  - `assets/car/armored_vehicle.glb` (`7,57 Mo`) — partagé par 2 voitures.
  - `assets/car/gt_supercar_proto.glb` (`1,60 Mo`) — présent localement (non intégré, ignoré dans `.gitignore`).
- **Problème visuel & performance** :
  - Réutilisation de 2 châssis pour 8 voitures → manque d'identité distincte dans le garage.
  - Shader `car_paint_aaa.gdshader` a corrigé les taches noires de `sport_car.glb`, mais les modèles nécessitent un audit complet géométrie/roues/intérieurs/LOD en Phase 4.
  - `assets/environment/props/jacaranda_tree/` (`198,66 Mo`) et `island_tree_01/` (`57,90 Mo`) sont trop lourds pour le temps réel (déjà retirés de la Savane et du Web).

### 1.4 Site Web & Backend en Production (`https://luzor.izyboost.site/`)
- **Backend Python** (`server/api_server.py`, `server/luzor_relay.py`, `server/nelsiupay_escrow.py`) : léger (`~18 Mo RAM`, pure stdlib + SQLite WAL), tests automatisés verts (`ALL API & ESCROW TESTS PASSED`), en ligne sur le VPS (`57.129.200.81`).
- **Site Web** (`web/index.html`, `styles.css`, `app.js`, `admin.html`) : base HTML/CSS/JS rapide et légère à **conserver**, mais sa palette actuelle (`#00d4ff` cyan + `#ffb703` ambre) diverge de la nouvelle identité officielle unifiée et sa mise en scène doit passer au niveau **Racing Cinematic** (Phase 5).

---

## 2. Synthèse : Conserver / Corriger / Reconstruire

- **À CONSERVER** :
  - Cœur gameplay (`car_controller.gd`, `ai_car.gd`, `powerup_pickup.gd`, `game_state.gd`).
  - Autoloads modulaires (`content_manager.gd`, `adaptive_quality_manager.gd`, `api_client.gd`, `auth_manager.gd`, `network_manager.gd`).
  - Stack Web légère (`HTML/CSS/JS` natif + WebP) et Backend Python pure-stdlib sur VPS.
- **À CORRIGER** :
  - Unifier la palette partout (fin du conflit cyan/ambre vs vert électrique).
  - Aligner les règles de développement sur **Godot 4.6.1** (jamais d'API 4.7 inexistante).
  - Compléter le pipeline de captures multi-résolutions pour valider le design visuellement, pas seulement le bounding-box.
- **À RECONSTRUIRE PROGRESSIVEMENT** :
  - Découpage de `scripts/ui/main_menu.gd` (4 220 lignes → architecture modulaire `core/`, `components/`, `pages/`, `showroom/`, `themes/`).
  - Refonte des écrans clés selon nos 4 références AAA (`Forza Horizon 5` Garage lumineux/architectural, `Gran Turismo 7` Circuits panoramiques avec tracé vectoriel en bas, `Forza Horizon` Carrière événementielle visuelle, `Le Mans Ultimate` Podium/Résultats cinématiques).

---

## 3. Direction Artistique Officielle — Racing Cinematic

**Une seule identité officielle pour Godot, le Site Web, l'Admin et les visuels :**

| Rôle | Nom | Hex | Usage strict |
|---|---|---|---|
| Fond principal | **Night** | `#080A0E` | Arrière-plans sombres profonds, vignette cinématique |
| Surfaces / cartes | **Graphite** | `#141820` | Panneaux semi-transparents (`alpha 0.65–0.82`), barres, modales |
| Accent principal | **Electric** | `#22E64A` | **Réservé** aux CTA majeurs, états actifs/focus manette et indicateurs de performance (aucun néon décoratif gratuit) |
| Texte principal | **Silver** | `#F2F5F8` | Titres, valeurs chiffrées, contrastes forts (`≥ 7:1`) |
| Bordures / secondaire | **Steel** | `#8D99AE` | Labels secondaires, filets techniques `1px` (`rgba(141,153,174,0.22)`) |

### Standards UI/UX inspirés des 4 références AAA
1. **Garage immersif (style Forza Horizon 5)** : véhicule plein cadre dans un vrai hangar/showroom architectural lumineux (verrières/lumières réalistes, reflets propres), UI minimale en périphérie (crédits/nom en haut, légende touches en bas gauche), caméra libre 360°.
2. **Circuits visuels (style Gran Turismo 7)** : vue panoramique grand angle du circuit en fond plein écran + bandeau bas sobre avec le **tracé vectoriel blanc du circuit**, sa longueur et ses variantes.
3. **Carrière immersive (style Forza Festival)** : tuiles événementielles illustrées par de vraies captures de courses/voitures, hiérarchie par chapitre, récompenses révélées au focus.
4. **Résultats élégants (style Le Mans Ultimate)** : podium typographique fort (`1ST`, `2ND`, `3RD`) avec les voitures 3D / rendus en fond, écarts et meilleur tour alignés en police tabulaire.

---

## 4. Architecture Cible de l'Interface Godot (Phase 2)

Découpage progressif et réversible de `scripts/ui/main_menu.gd` (sans casser `scenes/menu.tscn` ni les signaux existants) :

```text
scripts/ui/
├── core/
│   ├── ui_manager.gd          # Orchestrateur racine & cycle de vie pages
│   ├── navigation_manager.gd  # Pile de navigation & retour B/Échap garanti
│   ├── transition_manager.gd  # Transitions fluides (fade, slide, stagger)
│   └── focus_manager.gd       # Focus manette/clavier garanti (zéro blocage)
├── components/
│   ├── cinematic_button.gd    # Bouton Racing Cinematic (skew, scale, sfx)
│   ├── vehicle_card.gd        # Carte véhicule garage / lobby
│   ├── event_card.gd          # Carte épreuve carrière
│   └── settings_control.gd    # Ligne paramètre / remapping réutilisable
├── pages/
│   ├── home/  career/  garage/  circuits/  race_setup/
│   ├── lan/   online/  profile/ settings/
├── showroom/
│   ├── showroom_controller.gd # Environnement studio/hangar 3D
│   ├── camera_controller.gd   # Angles multi-pages + handheld sway + orbite libre
│   └── vehicle_presenter.gd   # Plateau tournant + swap véhicule + peinture
└── themes/
    └── luzor_theme.gd         # Tokens Night/Graphite/Electric/Silver/Steel
```

---

## 5. Standard Permanent de Développement (6 Piliers) & Workflow Hybride

1. **01 — Design Intelligence** : hiérarchie stricte (1 focus par écran), palette officielle unique, zéro surcharge façon tableau de bord web.
2. **02 — Godot 4.6.1 Interface Engineering** : `canvas_items` + `expand` (`1280x720`), `Control` + `Container`, focus manette garanti, aucune API Godot 4.7 non disponible en 4.6.1.
3. **03 — Realistic 3D Engineering** : réalisme par géométrie, matériaux PBR cohérents, éclairage studio/naturel, LOD et profils matériels (`LOW` / `MEDIUM` / `HIGH` / `AUTO`) validés sur Intel HD 620, WebGL et Android.
4. **04 — Web Experience Engineering** : HTML/CSS/JS natif, images WebP réelles, chargement différé, cohérence stricte `Night/Graphite/Electric/Silver/Steel`, responsive mobile complet.
5. **05 — Quality Assurance** : tests automatisés (`test_ui_layout.gd`, `compile_shaders.gd`, `check_3d_scene.gd`, `server/test_api.py`) + **captures visuelles multi-résolutions** (`1280x720`, `1920x1080`, mobile web `390x844`) inspectées avant chaque validation.
6. **06 — AI Development Workflow** : cycle obligatoire **Comprendre → Analyser → Planifier → Développer → Tester → Présenter**.
   - Autonomie : corrections locales, tests, tâches simples réversibles.
   - Validation utilisateur obligatoire : refontes majeures d'architecture, suppressions de données, migrations moteur ou changements VPS sensibles.

---

## 6. Feuille de Route en 7 Phases (Ordre Strict)

| Phase | Objectif | Livrables & Critères de Validation |
|---|---|---|
| **Phase 0** *(Faite)* | Audit technique approfondi | Inventaire réel MCP/scripts/3D + création de `LUZOR_MODERNIZATION_MASTERPLAN.md` |
| **Phase 1** *(Prochaine)* | Standard LUZOR & alignement skills | Mise à jour `PRODUCT.md`, `DESIGN.md`, `luzor_theme.gd` sur la palette officielle `Night/Graphite/Electric/Silver/Steel` + règle permanente Godot 4.6.1 & skill `game-ui-ux` local |
| **Phase 2** | Architecture UI Godot modulaire | Extraction progressive de `showroom/`, `core/` (`focus_manager`, `navigation_manager`, `transition_manager`) et `components/` hors de `main_menu.gd` sans régression |
| **Phase 3** | Refonte cinématique des écrans du jeu | Accueil, Garage (style FH5), Circuits panoramiques + tracé vectoriel (style GT7), Carrière visuelle (style FH), Paramètres/Manette, HUD & Résultats (style LMU) + captures multi-résolutions |
| **Phase 4** | Réalisme 3D & optimisation | Audit & enrichissement des modèles 3D véhicules (diversité des 8 voitures, roues, shaders, LOD), environnement showroom réaliste, circuits Douala/Savane/Tokyo optimisés 60 FPS |
| **Phase 5** | Refonte du site web (`luzor.izyboost.site`) | Alignement palette `Night/Graphite/Electric/Silver/Steel`, hero cinématique, garage visuel, circuits immersifs, classement & navigation mobile complète |
| **Phase 6** | Validation globale PC / Web / Android | Tests complets manette/clavier/tactile, LAN/Online, benchmarks FPS & poids Web, déploiement propre VPS + GitHub |
