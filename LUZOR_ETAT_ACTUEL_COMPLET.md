# LUZOR — État Actuel Complet du Projet (Brief Technique & Produit pour IA / Équipe)

> **Date de l'audit :** Décembre 2026  
> **Studio :** NELSIUS STUDIO  
> **Moteur :** Godot Engine **4.6.1-stable** (`d3d12` / `forward_plus` sur Windows, `mobile` sur Android, `gl_compatibility` sur WebGL, physique **Jolt Physics**)  
> **Dépôt local :** `E:\nouveau-projet-de-jeu` (GitHub : `https://github.com/nelson-siebi/luzor.git`)  
> **Direction artistique officielle :** **Racing Cinematic** — Palette unique **`Night (#080A0E)` · `Graphite (#141820)` · `Electric (#22E64A)` · `Silver (#F2F5F8)` · `Steel (#8D99AE)`**  
> **Ambition :** Qualité visuelle et sensations **AAA** (inspirées Forza Horizon / Gran Turismo 7 / Blur / Le Mans Ultimate), avec adaptation matérielle intelligente pour rester fluide sur PC modestes (ex. GPU de test actuel : `Intel HD Graphics 620`).

---

## 1. Vue d'Ensemble de l'Architecture

### 1.1 Scènes Godot (`scenes/`)
| Scène | Rôle |
| :--- | :--- |
| `scenes/menu.tscn` | Scène principale (`run/main_scene`). Menu complet + showroom 3D en temps réel (9 espaces de navigation). |
| `scenes/main.tscn` | Scène de course complète (Solo, Carrière, Contre-la-Montre, Écran Scindé 2–4J, LAN, Online) + HUD + Physique + IA + Pouvoirs + Intro cinématique. |
| `scenes/lookdev_pbr_calibration.tscn` | Scène autonome de calibration PBR / Éclairage / Route HD / Caméras / Sphères Macbeth (Chrome, Gris 18 %, Noir brillant, Peinture). |

### 1.2 Autoloads globaux (`project.godot`)
1. `GameState` (`scripts/core/game_state.gd`, 562 lignes) : progression joueur, crédits, XP, voitures débloquées/équipées, circuit/heure/mode sélectionné, préférences caméra (`camera_mode`), qualité graphique (`AUTO / LOW / MEDIUM / HIGH / ULTRA`), remapping clavier & manette, sauvegarde locale `user://`.
2. `NetworkManager` (`scripts/net/network_manager.gd`, 682 lignes) : multijoueur **LAN** (UDP discovery + ENet `0.0.0.0` + déblocage pare-feu Windows 1-clic) et **Online** (WebSocket via le serveur relais VPS).
3. `ContentManager` (`scripts/core/content_manager.gd`, 191 lignes) : mesure réseau et gestion des packs HD (Web/Android).
4. `AdaptiveQualityManager` (`scripts/core/adaptive_quality_manager.gd`, 47 lignes) : applique les paliers graphiques selon le matériel.
5. `ApiClient` (`scripts/net/api_client.gd`, 32 lignes) : client HTTP vers l'API backend `https://luzor.izyboost.site/api/*`.
6. `AuthManager` (`scripts/net/auth_manager.gd`, 76 lignes) : connexion / inscription / synchronisation du profil cloud joueur.

### 1.3 Inventaire des scripts principaux (par taille)
| Fichier | Lignes | Rôle & État |
| :--- | ---: | :--- |
| `scripts/ui/main_menu.gd` | 3 407 | **Encore trop monolithique** (construit les 9 pages du menu). Début de modularisation entamé (`ui/core/`, `ui/components/`, `ui/showroom/`). |
| `scripts/main.gd` | 1 512 | Orchestrateur de course : spawn joueurs/IA/remotes, environnement, pouvoirs, split-screen, compte à rebours, intro, résultats, captures CLI. |
| `scripts/track_builder.gd` | 1 252 | Générateur procédural des 3 anciens circuits (`HARBOR`, `NEON_CITY`, `SAVANNA`) + délégation vers le nouveau Track Studio pour `REAL_WORLD_STUDIO`. |
| `scripts/car_controller.gd` | 1 150 | Physique sports-arcade du joueur, drift, nitro, dégâts, 5 pouvoirs type Blur, 3 caméras (`COCKPIT`, `CHASE_NORMAL`, `CHASE_FAR`), animation pilote/mains, son moteur/pneus/vent, clavier + manette. |
| `scripts/hud.gd` | 999 | HUD en course : Position, bouton `CAM [C]`, Rétroviseur central (`SubViewport`), Minimap dynamique, Compteur vitesse/rapport/RPM/Nitro, 3 slots pouvoirs, Stickers rapides, Pause, Résultats style LMU. |
| `scripts/car_mesh_factory.gd` | 456 | Assemblage visuel des véhicules : chargement GLB, shader peinture métallisée clearcoat, verre transparent réfléchissant, ombre de contact au sol, pivots de roues, feux stop/flares, bouclier Fresnel, cônes Nitro, fumée/étincelles, `DriverCockpitRig`. |
| `scripts/track_studio/pre_race_director.gd` | 416 | Cinématique d'avant-course « Ville Vivante » (embouteillage taxis/voitures → Police gyrophares libère la piste → travelling grille). **Maillages trafic/police encore cubiques (`BoxMesh`).** |
| `scripts/track_studio/road_network_builder.gd` | 381 | Extrusion route photoréaliste multi-couches + bordures/trottoirs 3D + 8 rues secondaires connectées + barrières Police + lampadaires. |
| `scripts/track_studio/urban_district_builder.gd` | 355 | Bâtiments & repères réels à partir de `track_manifest.json` (Stations-service, Pharmacies, Banques, Commerces à auvents tôle 2K, Entrepôts). **Maillages encore géométriques/procéduraux (`BoxMesh`).** |
| `scripts/powerup_pickup.gd` | 340 | 5 pouvoirs ramassables sur la piste : `NITRO`, `SHIELD`, `SHOCKWAVE`, `LIGHTNING` (ciblage avant/arrière), `MINE`. |
| `scripts/ai_car.gd` | 300 | Pilotes IA suivant `Curve3D` avec dépassement, caoutchouc/difficulté et utilisation de pouvoirs. |
| `scripts/track_studio/driver_cockpit_rig.gd` | 268 | Pilote 3D (casque, buste, bras, mains gantées) + volant sport 3 branches + LEDs RPM animés en temps réel selon le braquage (`steer_filtered`). |
| `scripts/track_studio/lookdev_environment.gd` | 165 | Calibrateur PBR réutilisable (`DOUALA_DAY`, `GOLDEN_HOUR`, `NIGHT_WET`) : AgX, HDRI 2K, ombres 4 cascades, SSAO, SSR, Fog perspective aérienne. |

### 1.4 Infrastructure Serveur & Web (VPS OVH `57.129.200.81`)
- **Portail Web :** `https://luzor.izyboost.site/` (HTML/CSS/JS natifs alignés sur la palette officielle, WebP, fonts auto-hébergées, `/admin.html`).
- **Build WebGL :** `https://luzor.izyboost.site/play/` (loader cinématique `luzor_shell.html`, `gzip_static`).
- **API Backend :** `https://luzor.izyboost.site/api/*` (`server/api_server.py` + `server/nelsiupay_escrow.py`, service systemd `luzor-api.service` sur `127.0.0.1:8766`).
- **Relais Multijoueur Online :** `https://luzor.izyboost.site/ws` & `/health` (`luzor-relay.service`, WebSocket).
- **Plateforme 3D partenaire du créateur :** **HeyFiles 3D** (`https://3dmodel.yellowbooster.site/api/assets`) — **2 340 assets** dont **327 voitures 3D** (`201 ready`), **673 packs textures PBR** et **1 160 assets architecture/décors** (API JSON publique fonctionnelle, archives ZIP `.fbx`/`.obj`/`.max` haute définition nécessitant une passe de conversion/décimation `.glb` pour Godot).

---

## 2. Tous les Écrans, Options & Flux Jusqu'au Lancement d'une Course

### 2.1 Menu Principal (`scenes/menu.tscn` — `main_menu.gd`)
Le showroom 3D reste actif en arrière-plan sur tous les écrans (caméra orbitale contrôlée par `scripts/ui/showroom/camera_controller.gd` et `showroom_controller.gd`). Barre supérieure fixe permettant de naviguer entre **9 espaces** (clavier, souris et manette gérés via `focus_manager.gd`) :

1. **Intro / Écran d'accueil (`HOME`)**
   - Scène 3D live de la voiture équipée.
   - Accès rapide : **Lancer une course**, **Carrière**, **Garage**, **Circuits**, **Multijoueur (LAN / Online)**.
2. **Carrière (`CAREER`)** — alimenté par `scripts/data/career_database.gd`
   - Liste d'épreuves progressives avec objectifs (classement, drift, touches pouvoirs), récompenses en crédits/XP et déblocage de voitures.
   - Clic sur une épreuve → configure `GameState.game_mode = "CAREER"`, circuit, difficulté, tours → lance `scenes/main.tscn`.
3. **Circuits (`CIRCUITS`)** — présentation panoramique inspirée Gran Turismo 7
   - Affiche les **4 circuits** avec tracé vectoriel blanc (`track_outline_view.gd`), région, difficulté, choix de l'heure (**Jour / Coucher de soleil / Nuit**), et lancement direct.
4. **Garage (`GARAGE`)** — alimenté par `scripts/data/car_database.gd`
   - Affiche les **8 véhicules** en 3D avec rotation libre, statistiques (Vitesse, Accélération, Maniabilité, Armure), achat avec crédits, équipement et personnalisation de la couleur de carrosserie.
5. **Configuration Course Rapide / Écran Scindé (`RACE_SETUP`)**
   - Choix du mode : **Course Rapide (`QUICK_RACE`)**, **Contre-la-Montre (`TIME_TRIAL` avec fantôme)**, **Écran Scindé local (`SPLIT_SCREEN`, 2 à 4 joueurs)**.
   - Options : Circuit, Heure du jour, Nombre de tours, Nombre d'IA, Difficulté IA, Pouvoirs activés/désactivés.
   - Bouton **DÉMARRER LA COURSE** → charge `scenes/main.tscn`.
6. **Multijoueur LAN (`LAN`)**
   - **Créer un salon LAN** (host ENet sur `0.0.0.0` + broadcast UDP de découverte automatique).
   - **Rejoindre un salon détecté** (liste auto-détectée + timeout 7,5 s + IP manuelle).
   - Bouton 1-clic **`DÉBLOQUER LAN (1 CLIC)`** qui ouvre le pare-feu Windows pour `LUZOR.exe` (contourne le blocage UDP/ENet sur Windows).
   - Prévisualisation 3D du salon → lancement synchronisé de `scenes/main.tscn`.
7. **Multijoueur En Ligne (`ONLINE`)**
   - Connexion au relais WebSocket `https://luzor.izyboost.site/ws`.
   - Création / liste de salles publiques ou privées, sélection véhicule/circuit, prêt/démarrage synchronisé.
8. **Profil (`PROFILE`)**
   - Identité du pilote, statistiques (courses, victoires, crédits, XP), **Connexion / Inscription Cloud & Synchronisation** avec l'API `luzor.izyboost.site/api/*`.
9. **Paramètres (`SETTINGS`)**
   - **Graphismes** : Qualité (`AUTO`, `LOW`, `MEDIUM`, `HIGH`, `ULTRA`), Plein écran, Effets de vitesse.
   - **Audio** : Volume Musique, Volume SFX.
   - **Conduite & Contrôles** : Aide à la direction, Sensibilité, **Remapping Clavier & Manette** avec testeur d'entrées en direct.

### 2.2 Déroulement d'une Course (`scenes/main.tscn`)
1. **Initialisation** : lecture `GameState` (ou arguments CLI `--track`, `--time`, `--mode`, `--players`, `--capture-shot`, `--capture-aerial`, `--capture-intro`), construction du circuit (`TrackBuilder`), environnement (`LookdevEnvironment` pour `REAL_WORLD_STUDIO`), spawn du/des joueur(s), des IA et des joueurs distants.
2. **Séquence d'intro pré-course** :
   - Sur les circuits classiques : court travelling caméra (1,15 s) vers la voiture.
   - Sur `PK8 — Douala` (`REAL_WORLD_STUDIO`) : **`PreRaceDirector`** lance la cinématique letterbox en 3 plans (~8,4 s, passable avec `Espace`/`A`) : balayage du quartier avec embouteillage → arrivée Police gyrophares & évacuation du trafic → travelling piste dégagée jusqu'à la grille.
3. **Compte à rebours & Course (`3 - 2 - 1 - GO !`)** :
   - **3 modes de caméra commutables en direct** (`C` clavier / `Y` ou `L3` manette / bouton HUD `CAM: [C]`) :
     - `INTÉRIEUR` (Cockpit : pare-brise + volant sport + **mains gantées du pilote qui tournent avec la direction** + LEDs RPM).
     - `NORMALE` (Poursuite proche `3,85 m`, basse et nerveuse, défaut).
     - `ÉLOIGNÉE` (Poursuite large `5,95 m`).
   - **Gameplay** : conduite sports-arcade, drift + fumée pneus, nitro, dégâts/fumée moteur, 5 pouvoirs type Blur (tir avant/arrière, bouclier, mine, onde de choc, éclair guidé), rétroviseur central temps réel, minimap, stickers rapides (`T`).
4. **Arrivée & Écran de Résultats** :
   - Classement stylisé typographique (style Le Mans Ultimate), temps total, récompenses Crédits/XP, évaluation objectifs Carrière / Fantôme Contre-la-Montre, boutons *Rejouer / Garage / Menu*.

---

## 3. Inventaire Exact des Assets & État Honnête du Réalisme

### 3.1 Véhicules (8 dans `car_database.gd`, seulement 2–3 fichiers GLB sur disque)
- **Base de données (8 voitures) :** `Kora Swift`, `Sahel Hatch R`, `Baobab Street`, `Neon Kaze 86`, `Vantor GT-S`, `Kora Thunder V8`, `Baobab Coupé RS`, `Neon Kaze Spectre`.
- **Fichiers 3D réellement présents dans `assets/car/` :**
  - `sport_car.glb` (11,5 Mo) : modèle multi-matériaux détaillé avec vrai habitacle, pare-brise transparent, sièges, essuie-glaces et 4 roues séparées. **C'est le modèle utilisé par la majorité des voitures.**
  - `armored_vehicle.glb` (7,75 Mo) : véhicule blindé lourd utilisé pour les gabarits robustes.
  - `gt_supercar_proto.glb` (1,64 Mo) : **PROBLÈME ACTUEL** — échoue au chargement (`Failed loading resource` dans Godot, probablement import/format GLB incomplet) et retombe en fallback sur `sport_car.glb`.
- **Constat réalisme véhicules :**
  - **Bon :** shader peinture métallisée vernie (`car_paint_aaa.gdshader`), vitres transparentes réfléchissantes, ombre de contact au sol, pilote 3D + mains animées dans l'habitacle.
  - **À améliorer (critique) :** seulement 2 silhouettes réellement distinctes pour 8 voitures ; les véhicules de trafic civil et de police de `PreRaceDirector` sont actuellement des **boîtes géométriques (`BoxMesh`)** très visibles et loin du niveau AAA.

### 3.2 Circuits (4 dans `track_database.gd`)
| ID | Nom | Thème | État réel du réalisme |
| :--- | :--- | :--- | :--- |
| `douala_port` | Port de Douala | `HARBOR` | Procédural ancien (`track_builder.gd`) : conteneurs, grues, immeubles boîtes génériques, route basique. |
| `tokyo_neon` | Tokyo Néon | `NEON_CITY` | Procédural ancien : autoroute néon, arches, immeubles boîtes. |
| `savane_nord` | Savane du Nord | `SAVANNA` | Procédural ancien (arbre 198 Mo supprimé pour corriger le lag), mesas simples. |
| `pk8_douala` | **PK8 — Douala** | `REAL_WORLD_STUDIO` | **Nouveau pipeline calibré** (`data/tracks/pk8_douala/track_manifest.json`) : route 2K multi-couches très nette, 8 rues secondaires connectées, barrières Police, lampadaires, 16 enseignes réelles du quartier. **Limite actuelle : les bâtiments, stations-service et véhicules d'intro restent construits en primitives `BoxMesh` — silhouette trop « carrée » pour un AAA.** |

### 3.3 Shaders, Textures PBR & HDRI
- **Shaders (`assets/shaders/`) :**
  - `road_photoreal_asphalt.gdshader` : **calibré AAA** — asphalte strictement diélectrique (`METALLIC = 0.0`), double sampling macro/micro sans répétition, usure bandes de roulement, poussière de bordure, marquages analytiques anti-aliasés avec micro-usure, flaques physiques (`ROUGHNESS = 0.035`).
  - `car_paint_aaa.gdshader` : peinture métallisée clearcoat + paillettes + Fresnel.
  - `road_wet_asphalt.gdshader` : ancien shader (à terme remplaçable par `road_photoreal_asphalt.gdshader`).
- **HDRI 2K (`assets/hdri/`) :** `douala_harbor_2k.hdr`, `savane_sunset_2k.hdr`, `savanna_sunset_2k.hdr`, `tokyo_night_2k.hdr` *(attention : `tokyo_night_2k.hdr` est une scène claire de cour intérieure, pas un vrai ciel nocturne ; `LookdevEnvironment` utilise donc un `ProceduralSkyMaterial` sombre pour `NIGHT_WET`)*.
- **Textures PBR 2K (`assets/textures/pbr_2k/` & `pbr/`) :** `city_asphalt` (diff/nor/rough 2K), `pit_asphalt` (2K), `corrugated_metal` (2K), `savanna_dirt` (2K), `concrete` (diff/nor/rough), `car_shadow.png`.

---

## 4. Diagnostic Honnête : Ce qui Marche Déjà vs Ce qui Empêche Encore le Niveau AAA

### Ce qui est solide et validé
- **Pipeline PBR / Éclairage (`LookdevEnvironment`)** : AgX, ombres 4 cascades, SSAO, SSR (reflets réels des voitures dans les flaques la nuit), `ReflectionProbe`, perspective aérienne. Validé visuellement en Forward+ D3D12.
- **Shader Route HD & Marquages nets (`road_photoreal_asphalt.gdshader`)** : grain fin, traits blancs/passages piétons nets, trottoirs 3D, rues secondaires connectées.
- **Boucle de jeu complète & fonctionnelle** : 4 circuits, 3 caméras + pilote/mains animées, IA, 5 pouvoirs, Split-Screen, LAN (avec déblocage pare-feu 1-clic), Online WebSocket, Portail Web + API Cloud live sur VPS.

### Les points faibles critiques à corriger en priorité (pour une autre IA / prochaine phase)
1. **Remplacer les primitives « carrées » (`BoxMesh`) par de vrais assets 3D optimisés (Priorité n°1 — Réalisme AAA)** :
   - **Trafic & Police de `PreRaceDirector`** : remplacer les voitures cubiques par de vrais modèles `.glb` low/mid-poly (15k–30k triangles, taxis jaunes, berlines, pick-up/berline Police avec vraie rampe gyrophares) importés et décimés depuis **HeyFiles 3D** (`https://3dmodel.yellowbooster.site/api/assets`).
   - **Bâtiments & Décors de `UrbanDistrictBuilder`** : passer des blocs `BoxMesh` simples à un **kit modulaire `.glb` détaillé** (façades avec vraies moulures, fenêtres 3D, balcons, climatiseurs, auvents détaillés, arbres tropicaux/palmiers optimisés en LOD/MultiMesh, vrais lampadaires, feux tricolores, panneaux routiers camerounais, câbles électriques).
   - **Textures de façades réelles** : exploiter de vraies photos de **PK8 Douala** (`data/tracks/pk8_douala/references/`) pour les enseignes et devantures au lieu de simples `Label3D` sur fond plat.
2. **Diversifier et réparer la flotte des 8 voitures jouables (Priorité n°2)** :
   - Corriger ou remplacer `assets/car/gt_supercar_proto.glb` (erreur de chargement actuelle).
   - Importer/optimiser **6 modèles `.glb` distincts supplémentaires** (depuis HeyFiles 3D ou Blender, ciblés à 40k–75k triangles, matériaux séparés Carrosserie / Verre / Phares / Jantes / Pneus / Intérieur) pour que les 8 voitures du garage soient vraiment uniques.
3. **Intégrer un vrai tracé géographique 1:1 de PK8 (OSM / Relief) (Priorité n°3)** :
   - Aujourd'hui `pk8_douala` utilise une boucle urbaine stylisée ; brancher un importateur OpenStreetMap/GeoJSON propre (`tools/track_studio/`) pour importer les vraies courbes, pentes et carrefours (Carrefour PK8 → Ndokoti / Cité des Palmiers).
4. **Finir le découpage de `scripts/ui/main_menu.gd` (Priorité n°4 — Maintenabilité)** :
   - Extraire progressivement les 9 pages de `main_menu.gd` (3 407 lignes) dans `scripts/ui/pages/` pour faciliter les évolutions UI sans risque de régression.
5. **Optimisation & Publication finale (Priorité n°5)** :
   - Vérifier les budgets mémoire/VRAM sur GPU intégré (`Intel HD 620`), convertir les répétitions de décors (lampadaires, barrières, arbres, fenêtres) en `MultiMeshInstance3D` + LOD.
   - Re-synchroniser le build PC (`build/windows/LUZOR.exe`), le build WebGL (`/play/`) et pousser les commits sur GitHub (`git push origin main`).
