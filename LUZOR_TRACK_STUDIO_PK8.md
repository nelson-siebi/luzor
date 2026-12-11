# LUZOR — Real-World Track Studio & Pilote `PK8 — Douala`

> **Objectif :** Concevoir un module réutilisable de création de circuits urbains photoréalistes basés sur de vrais quartiers (routes principales + rues secondaires + entreprises/repères réels + intro ville vivante & police + 3 modes de caméra avec pilote/mains dans le cockpit), validé sur notre 1er circuit pilote : **PK8 (Douala III)**.

---

## 1. Données Réelles du 1er Circuit Pilote : `PK8 — Douala`

- **Localisation exacte :** PK8 / Kondi / Songbikako, Douala III (`4.0470° N, 9.7578° E`), connecté aux axes **Ndokoti**, **Cité des Palmiers**, **Logbaba** et **Zone Industrielle de Bassa**.
- **Structure du réseau (`data/tracks/pk8_douala/`) :**
  - `track_manifest.json` : métadonnées du circuit, coordonnées GPS de référence, longueur, profil météo/heure (`DOUALA_DAY`, `GOLDEN_HOUR`, `NIGHT_WET`).
  - `road_network.json` :
    - **Piste principale** (`main_loop`) : axe Carrefour PK8 → bretelle Cité des Palmiers → retour axe Bassa/Logbaba → Carrefour PK8 (échelle 1:1 en mètres).
    - **Routes secondaires & ruelles adjacentes** (`secondary_roads`) : rues transversales visibles à chaque intersection, avec trottoirs 3D, continuité d'asphalte et barrières de course / police qui ferment l'accès pendant l'épreuve.
  - `landmarks_and_businesses.json` : emplacements réels des repères et commerces du quartier :
    - **Carrefour PK8** (carrefour névralgique, marquages au sol, lampadaires, panneaux)
    - **Pharmacies** (*Pharmacie PK8*, *People's Pharmacy PK8*)
    - **Banques & Services financiers** (agences bancaires / transferts d'argent type Ecobank, Express Union)
    - **Stations-service** sur l'axe principal
    - **Commerces de proximité** (quincailleries, supérettes, dépôts, ateliers, marchés de quartier / axe Cité des Palmiers)
    - **Établissements & résidences** (écoles / axe ESG-ISTA, immeubles à balcons + auvents en tôle ondulée)
  - `references/` : dossier destiné aux photos réelles du quartier (façades, enseignes, carrefour, lampadaires, couleurs locales) utilisées pour générer les textures nettes des enseignes et devantures.

---

## 2. Architecture du Module `scripts/track_studio/`

```text
scripts/track_studio/
  lookdev_environment.gd       # (Déjà créé) Calibration PBR, AgX, HDRI, SSAO, SSR, Fog, Tiers Perf
  road_network_builder.gd      # Extrusion piste principale + routes secondaires + trottoirs + décals
  urban_district_builder.gd    # Bâtiments repères + façades modulaires + enseignes réelles + mobilier urbain
  pre_race_director.gd         # Cinématique d'intro : Ville vivante & embouteillage -> Police libère la route -> Départ
  track_camera_rig.gd          # 3 caméras de course (Cockpit + Mains, Normale Proche, Éloignée)
  driver_cockpit_rig.gd        # Intérieur cockpit, volant rotatif, pilote + bras/mains animés selon le braquage
```

---

## 3. Séquence Cinématique Pré-Course (`PreRaceDirector`)

Avant le compte à rebours `3-2-1-GO` (passable à tout moment avec `Espace` / `A`) :

1. **Plan 1 — Balayage du quartier vivant (4 s)** : survol fluide de PK8 (façades, enseignes réelles, lampadaires, **embouteillage réaliste** avec taxis jaunes et véhicules civils sur l'axe du Carrefour PK8).
2. **Plan 2 — Intervention Police & Libération de la piste (3,5 s)** : véhicules de police avec gyrophares actifs qui barrent les rues secondaires pendant que le trafic civil évacue la chaussée principale.
3. **Plan 3 — Travelling Piste & Grille (3 s)** : caméra basse dynamique le long de la route dégagée jusqu'à la grille de départ et au véhicule du joueur, puis transition fluide vers la caméra de course sélectionnée.

---

## 4. Système 3 Caméras de Course + Pilote dans la Voiture

Commutable en temps réel (`C` clavier / `Y` ou `Triangle` manette / bouton HUD) et sauvegardé dans `GameState` :

| Mode | Cadrage | Détails clés |
| :--- | :--- | :--- |
| **1. `COCKPIT` (Dans la voiture)** | Vue conducteur (pare-brise + tableau de bord) | **Pilote 3D visible à l'intérieur** avec ses **deux mains sur le volant** qui tournent en temps réel avec la direction (`steer_input`) + léger balancement en virage/freinage. |
| **2. `CHASE_NORMAL` (Normale Proche)** | Plus proche et plus basse que la caméra actuelle | Sensation de vitesse forte, voiture bien ancrée au sol, FOV dynamique selon la vitesse. |
| **3. `CHASE_FAR` (Éloignée / Large)** | Recul modéré + légère hauteur | Meilleure lecture des intersections, des adversaires et des virages serrés. |

---

## 5. Correctifs Immédiats PBR & Ancrage Voiture (Suite aux captures Look-Dev)

1. **Voiture bien posée sur le sol (« contact weight »)** :
   - Ajouter un **Contact Shadow / AO Decal** sous le châssis (ombre douce dense sous la caisse et les 4 pneus) + ancrage exact des roues sur `y = 0`.
2. **Séparation stricte Carrosserie / Vitres / Phares** :
   - Corriger l'application du shader peinture pour ne **jamais** teinter les surfaces vitrées (`glass`, `window`, `windshield`), phares ou pneus — et appliquer un vrai matériau **verre automobile teinté réfléchissant** (avec transparence légère permettant d'apercevoir le pilote à l'intérieur !).

---

## 6. Ordre d'Exécution Proposé

1. **Étape 1 — Correctifs Look-Dev + 3 Caméras + Cockpit/Pilote/Mains** : corriger le contact au sol + vitres dans la scène Look-Dev, puis intégrer le système 3 caméras (`COCKPIT` avec pilote & mains sur le volant, `CHASE_NORMAL` proche, `CHASE_FAR`) dans le jeu.
2. **Étape 2 — Module `RoadNetworkBuilder` & `UrbanDistrictBuilder` + Prototype `PK8 — Douala`** : générer la piste principale + rues secondaires + carrefour PK8 + entreprises/repères + lampadaires/trottoirs.
3. **Étape 3 — `PreRaceDirector` (Ville vivante, embouteillage & Police qui libère la route)** : brancher la séquence d'intro cinématique avant le départ de course.
4. **Étape 4 — Enrichissement par vraies photos / assets HD (HeyFiles 3D)** : remplacer les véhicules/bâtiments génériques par des modèles multi-matériaux optimisés et des enseignes tirées des vraies photos de PK8.
