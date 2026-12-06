# MASTER PROJECT BRIEF --- Jeu de course Godot & plateforme multi-plateforme

**Document de référence pour Antigravity IDE**\
**Statut :** vision et décisions de conception validées à ce stade\
**Instruction principale :** auditer le projet existant avant toute
modification. Ne pas repartir de zéro.

------------------------------------------------------------------------

## 0. Mission de l'agent

Tu interviens sur un jeu de course Godot déjà développé. Le projet
possède déjà des fonctionnalités, une version PC et un export Web en
cours de test. Le build Web pesait initialement environ 300 Mo et a été
réduit à environ 146 Mo, mais cette taille reste trop élevée pour une
partie du public utilisant des connexions mobiles limitées.

Ton rôle est de faire évoluer l'existant vers une plateforme de jeu
professionnelle, réaliste, modulaire, performante et extensible, sans
détruire les systèmes qui fonctionnent.

**Ne prétends jamais qu'une fonctionnalité est terminée sans l'avoir
réellement implémentée et testée.**\
Ne remplace pas arbitrairement des technologies, scènes, scripts ou
ressources. Toute migration doit être progressive, documentée et
réversible.

## 1. Vision générale

Construire un écosystème comprenant :

-   Jeu Godot sur PC.
-   Jeu Godot sur Android.
-   Version Web accessible depuis le navigateur.
-   Site web immersif, léger et professionnel.
-   Comptes unifiés et progression synchronisée.
-   Garage, voitures et circuits extensibles.
-   Mode solo, IA, LAN, en ligne, salons et compétitions.
-   Amis, présence, chat et fonctionnalités sociales progressives.
-   Boutique et système de contenus payants, selon les règles
    applicables.
-   Panneau d'administration permettant de publier des voitures,
    circuits, événements et mises à jour.
-   Pipeline de création de circuits réalistes, y compris des
    environnements inspirés de villes camerounaises.
-   Pipeline automatisé d'importation de véhicules depuis des sources
    Telegram autorisées.
-   Distribution de contenus et mises à jour optimisée, avec
    téléchargement limité aux fichiers nécessaires.

L'ambition est une expérience très soignée et réaliste. Le réalisme doit
venir de la qualité de la géométrie, des matériaux, de la lumière, de la
caméra, de la physique, du son, des détails locaux et de la cohérence
artistique --- pas uniquement de textures 4K ou d'effets coûteux.

## 2. Principes non négociables

1.  **Audit avant modification.** Examiner le dépôt, les scènes,
    scripts, ressources, exports, API et fonctionnalités existantes.
2.  **Préserver l'existant.** Réutiliser et améliorer les systèmes déjà
    présents. Éviter les réécritures complètes sans justification
    mesurée.
3.  **Priorité au démarrage rapide.** Le joueur doit arriver rapidement
    au menu. Ne pas charger le circuit, toutes les voitures, toutes les
    textures et tous les systèmes en ligne au démarrage.
4.  **Modularité réelle.** Séparer les systèmes et définir des
    interfaces stables.
5.  **Optimisation mesurée.** Établir des benchmarks avant/après. Ne pas
    optimiser au hasard.
6.  **Connexion faible prise en compte.** Téléchargements reprenables,
    fichiers vérifiés, tailles affichées, cache local, mises à jour
    différentielles lorsque possible.
7.  **PC, Web et Android traités séparément.** Partager les systèmes
    communs, mais utiliser des profils de qualité et des adaptateurs
    spécifiques par plateforme.
8.  **Manette dès le démarrage.** Tous les menus essentiels doivent être
    utilisables à la manette, au clavier et à la souris.
9.  **Sécurité serveur.** Le client ne décide jamais seul des achats,
    inventaires, résultats compétitifs ou récompenses.
10. **Direction artistique humaine et cohérente.** Éviter les interfaces
    génériques, les compositions artificielles, les animations
    excessives et les assets manifestement incohérents.
11. **Aucun contenu protégé sans autorisation.** Vérifier les licences
    des modèles, textures, photos, sons, marques, cartes et données.
12. **Pas de promesse irréaliste.** Documenter ce qui est possible, ce
    qui nécessite une validation humaine et ce qui reste expérimental.

## 3. Première tâche : audit technique de l'existant

Avant de coder, produire un rapport contenant :

-   Version de Godot et configuration du projet.
-   Structure des dossiers.
-   Scènes principales et parcours de démarrage.
-   Systèmes déjà implémentés : voitures, circuits, menus, IA,
    multijoueur, sauvegarde, comptes, etc.
-   Technologies et API actuellement utilisées.
-   État des builds PC, Web et Android.
-   Taille de chaque fichier de l'export Web : `.wasm`, `.pck`, `.js`,
    `.html` et autres.
-   Poids réel transféré depuis le serveur, avec et sans compression.
-   Ressources les plus lourdes dans le projet.
-   Dépendances et risques.
-   Fonctionnalités qui doivent être conservées.
-   Propositions d'amélioration classées par impact, coût et risque.

Ne pas commencer une refonte majeure avant validation de ce rapport.

## 4. Architecture cible

Architecture conceptuelle :

-   **Godot Client** : rendu, commandes, conduite, interface, chargement
    des contenus.
-   **API backend** : comptes, profils, inventaire, progression,
    catalogue, compétitions, administration.
-   **Services temps réel** : présence, salons, matchmaking, chat, état
    de course.
-   **Serveur de course** : validation de course et
    simulation/coordination selon le modèle retenu.
-   **Content service** : manifestes, versions, packs, vérification,
    distribution.
-   **Site web** : découverte, compte, actualités, catalogue, lancement
    du jeu et espace joueur.
-   **Administration** : gestion de contenus, événements, joueurs,
    versions, transactions et notifications.
-   **Stockage/CDN** : ressources statiques, vidéos, images, packs et
    mises à jour.

Chaque composant doit avoir une responsabilité claire. Le site ne doit
pas être requis pour lancer le client PC. Le client ne doit pas être
requis pour administrer les contenus.

## 5. Backend : Python et Rust

Le backend actuel est en Python. **Conserver Python par défaut** pour
les fonctions de gestion :

-   API et authentification.
-   Profils et progression.
-   Catalogue et inventaire.
-   Administration.
-   Compétitions et classements.
-   Notifications et e-mails.
-   Tâches asynchrones.

Rust est une option à évaluer pour les composants réellement intensifs :

-   simulation ou coordination de courses à fréquence élevée ;
-   traitement réseau très concurrent ;
-   calculs identifiés comme goulots d'étranglement ;
-   services nécessitant une empreinte mémoire et une latence
    prévisibles.

Ne pas réécrire le backend en Rust par principe. Mesurer d'abord CPU,
RAM, latence, débit et nombre de joueurs. Si nécessaire, isoler un
composant Rust derrière une interface réseau claire, tout en conservant
Python pour le reste.

## 6. VPS et limites de ressources

VPS actuel : **2 cœurs CPU, 4 Go RAM**, partagé avec plusieurs projets
existants.

Contraintes :

-   Ne pas monopoliser le serveur.
-   Ne pas lancer un nombre illimité de serveurs de course.
-   Limiter CPU et RAM par service.
-   Utiliser des sessions de course à la demande, avec capacité
    maximale.
-   Surveiller RAM, CPU, swap, latence, crashs et saturation disque.
-   Garder une marge de sécurité pour les autres projets.
-   La swap peut aider lors d'une pression mémoire ponctuelle, mais ne
    doit pas être considérée comme de la RAM réelle. Une utilisation
    fréquente de swap est un signal de saturation.
-   Ne pas héberger des tâches de traitement 3D lourdes sur le VPS de
    production.

Établir un benchmark de charge avant de décider combien de joueurs et de
salons peuvent être hébergés simultanément.

## 7. Optimisation du démarrage et de l'export Web

Objectif prioritaire : **réduire le téléchargement initial et afficher
rapidement le menu**.

À examiner :

-   Compression HTTP Brotli ou gzip pour les types de fichiers
    compatibles.
-   Poids séparé du moteur WebAssembly et des ressources PCK.
-   Taille réelle téléchargée depuis le navigateur.
-   Ressources importées inutilement dans le build.
-   Textures trop grandes, audio non optimisé, doublons et assets
    inutilisés.
-   Démarrage sans chargement des circuits et véhicules non nécessaires.
-   Écran de chargement léger et progression honnête.
-   Chargement différé du garage 3D, des aperçus et du circuit.
-   Vidéo du site compressée et chargée seulement lorsqu'elle est utile.
-   Pas de jeu 3D complet en arrière-plan sur toutes les pages du site.

Ne pas fixer une taille finale arbitraire sans mesurer. Viser une démo
Web initiale sensiblement plus légère, puis définir des budgets de poids
par catégorie.

## 8. Gestion des ressources et packs de contenu

Concevoir un Content Manager basé sur des manifestes versionnés.

Chaque pack doit préciser au minimum :

-   identifiant unique ;
-   version ;
-   plateforme(s) compatible(s) ;
-   taille ;
-   URL ou emplacement ;
-   hash d'intégrité ;
-   dépendances ;
-   version minimale du jeu ;
-   statut de publication.

Fonctions souhaitées :

-   téléchargement uniquement des packs requis ;
-   reprise après interruption ;
-   vérification de l'intégrité ;
-   cache local ;
-   contrôle de l'espace disque ;
-   affichage de la taille avant téléchargement ;
-   suppression contrôlée des packs inutilisés ;
-   mise à jour différentielle lorsque cela est fiable ;
-   compatibilité et migration de versions ;
-   validation/signature des manifestes officiels.

**Web, PC et Android doivent avoir des adaptateurs de téléchargement
distincts si leurs contraintes l'exigent.** Ne pas supposer qu'une
méthode PCK fonctionne identiquement sur toutes les plateformes : créer
des prototypes et les tester.

## 9. Catalogue et pipeline de véhicules

Les voitures sont des contenus pilotés par des données, pas des
modifications dispersées dans le code.

Créer un catalogue de véhicules avec :

-   ID stable et unique ;
-   nom et catégorie ;
-   version de contenu ;
-   pack d'assets ;
-   profil physique ;
-   performances ;
-   plateformes ;
-   disponibilité ;
-   prix éventuel ;
-   métadonnées et droits d'utilisation.

### Import Telegram

Créer un workflow d'importation depuis le canal ou les fichiers Telegram
auxquels l'utilisateur a le droit d'accéder :

1.  Récupération via bot/API ou méthode autorisée.
2.  Téléchargement dans un espace temporaire isolé.
3.  Vérification taille, type, archive et fichiers.
4.  Extraction sécurisée.
5.  Détection du format.
6.  Conversion vers un format accepté par le pipeline.
7.  Analyse des textures, matériaux et sons.
8.  Génération/optimisation des LOD lorsque possible.
9.  Préparation des collisions et points d'attache.
10. Association à un profil de conduite.
11. Prévisualisation dans le garage.
12. Test de conduite.
13. Rapport automatique.
14. Publication par l'administrateur.

Ne jamais exécuter automatiquement des scripts inconnus provenant d'une
archive. Ne jamais considérer qu'un modèle 3D contient nécessairement
des paramètres physiques fiables. Les réglages doivent être testés.

## 10. Pipeline de circuits et création de villes réalistes

Construire progressivement un outil Road & World Builder.

### Routes paramétriques

Les points de contrôle doivent permettre de définir :

-   position 3D ;
-   largeur ;
-   voies ;
-   pente ;
-   dévers ;
-   courbure ;
-   bordures ;
-   surface ;
-   profil de route ;
-   transitions.

Utiliser des splines avec contrôles de continuité, de courbure et de
géométrie. Éviter les virages anguleux ou les transitions abruptes non
intentionnelles.

### Éléments de circuit

Prévoir des modules réutilisables :

-   routes urbaines et rurales ;
-   intersections ;
-   tunnels ;
-   ponts ;
-   routes côtières ;
-   falaises ;
-   zones portuaires ;
-   routes interrompues et sauts ;
-   zones de réception ;
-   barrières et garde-corps ;
-   mer, eau et terrain ;
-   bâtiments, commerces, panneaux et mobilier urbain.

Les éléments de gameplay (saut, chute, checkpoint, pénalité,
réapparition) doivent être configurables et testés.

### Réalisme géographique

Pour des lieux inspirés du Cameroun, notamment Douala, Akwa, Ndokoti,
zones portuaires ou côtières :

-   utiliser des références photographiques et cartographiques
    autorisées ;
-   respecter licences et attribution des données ;
-   reproduire la topographie et la structure des routes avec soin ;
-   créer des kits d'architecture et de signalisation cohérents ;
-   utiliser des enseignes fictives ou autorisées ;
-   ne pas publier de données personnelles ni de plaques réelles
    identifiantes.

Le réalisme vient aussi de la largeur des rues, des intersections, des
pentes, des façades, de la végétation, de la lumière, des sons et de
l'organisation urbaine.

## 11. Realism Budget Pipeline

Mettre en place une stratégie de qualité basée sur la distance et la
visibilité :

-   **Proche du joueur** : voiture, route, objets proches avec qualité
    maximale raisonnable.
-   **Zone intermédiaire** : modèles et textures optimisés.
-   **Zone éloignée** : LOD/HLOD, silhouettes et objets regroupés.

Techniques à évaluer :

-   LOD et HLOD ;
-   atlas de textures ;
-   baking des éclairages statiques ;
-   occlusion culling ;
-   instancing ;
-   streaming de zones ;
-   profils graphiques ;
-   matériaux optimisés ;
-   effets de caméra mesurés ;
-   audio spatial et mixage cohérent.

Le rendu doit être particulièrement soigné dans la zone visible autour
de la voiture. Ne pas imposer des textures 4K partout. Utiliser des
budgets de polygones, matériaux, textures et effets par plateforme.

Créer des profils : PC, Android bas/moyen/haut de gamme, Web. L'Intel HD
Graphics disponible pour les tests est une contrainte importante :
fournir un profil bas performant sans sacrifier toute l'identité
visuelle.

## 12. Site web

Le site doit être léger, professionnel et immersif, avec une direction
artistique inspirée des studios automobiles et jeux premium, pas d'un
template générique.

Principes :

-   photographie ou capture de gameplay de qualité ;
-   typographie cohérente ;
-   hiérarchie claire ;
-   animations sobres et fluides ;
-   transitions maîtrisées ;
-   boutons réellement fonctionnels ;
-   responsive mobile ;
-   images WebP/AVIF selon compatibilité ;
-   chargement différé ;
-   accessibilité et navigation clavier.

Pages possibles :

-   accueil ;
-   découvrir le jeu ;
-   gameplay ;
-   voitures ;
-   circuits ;
-   actualités ;
-   compétitions ;
-   compte et profil ;
-   téléchargement ;
-   lancement Web.

Le bouton « Jouer » doit détecter ou proposer le bon parcours : lancer
la version Web, ouvrir l'application installée lorsque possible, ou
afficher les options de téléchargement. Ne pas charger le jeu complet
avant une action explicite du visiteur.

## 13. Menu et UX du jeu

Le jeu est déjà avancé : adapter les menus existants, ne pas les
remplacer sans audit.

Parcours cible, simple et compatible manette :

1.  Logo/studio et chargement.
2.  Menu principal : Jouer, Garage, Profil, Paramètres.
3.  Mode : Solo, IA, LAN, En ligne, Compétition.
4.  Circuit ou événement.
5.  Véhicule.
6.  Configuration de course.
7.  Course.

Éviter de montrer toutes les options simultanément. Les options avancées
doivent être dans des sous-menus.

### Contrôle

-   Navigation au D-pad et stick.
-   Focus visible.
-   Bouton retour cohérent.
-   Commandes configurables.
-   Support clavier, souris et manette.
-   Indications de boutons adaptées au périphérique.
-   Détection de manette et changement de périphérique.
-   Parcours complet testable sans clavier.

## 14. Comptes, progression et synchronisation

Un compte doit fonctionner sur PC, Web et Android.

Données synchronisables :

-   profil ;
-   inventaire ;
-   voitures possédées ;
-   progression ;
-   statistiques ;
-   amis ;
-   résultats validés ;
-   récompenses.

Prévoir un mode local/offline. Distinguer les données locales non
confirmées des données validées par serveur. Ne pas permettre au client
de modifier librement son inventaire ou ses résultats.

## 15. Progression et niveaux

Séparer :

-   niveau général ;
-   rang compétitif ;
-   statistiques de conduite ;
-   récompenses.

Exemple de rangs à personnaliser : Rookie, Amateur, Street Racer, Pro,
Elite, Champion.

L'expérience peut être gagnée en terminant des courses, en remplissant
des objectifs et en participant aux événements. Les règles doivent être
configurables et validées par le serveur pour les modes compétitifs.

## 16. Multijoueur et social

Développer progressivement :

-   courses en sessions ;
-   salons privés et publics ;
-   matchmaking ;
-   LAN ;
-   présence et amis ;
-   chat texte ;
-   messages/stickers ;
-   spectateur ;
-   chat vocal ultérieur.

Commencer par des sessions de course, pas par un monde ouvert massif.

Le serveur doit valider les résultats, l'inventaire et les récompenses.
Prévoir anti-triche, limites de requêtes, journalisation, gestion des
déconnexions et règles de reprise.

## 17. Compétitions, boutique et paiements

Séparer les modules :

-   boutique de contenus ;
-   événements/compétitions ;
-   portefeuille et transactions éventuels.

L'administration doit pouvoir publier des voitures, circuits,
événements, prix, périodes et règles sans reconstruire le jeu.

Les achats doivent être confirmés côté serveur. Prévoir historique,
gestion des erreurs, remboursements et contrôles de fraude.

Les mises d'argent entre joueurs et retraits monétaires ne doivent pas
être activés sans étude juridique et conformité aux règles locales, aux
exigences d'âge/identité et aux conditions des prestataires de paiement.
Commencer par des compétitions à récompenses virtuelles ou non
monétaires. Ne jamais considérer automatiquement qu'un jeu d'adresse est
exempté de réglementation.

## 18. Administration et publication de contenu

Créer un panneau d'administration modulaire permettant :

-   ajouter/modifier/publier/retirer une voiture ;
-   gérer les circuits et packs ;
-   vérifier les versions et compatibilités ;
-   gérer les événements et compétitions ;
-   gérer les profils et signalements ;
-   consulter achats et transactions ;
-   gérer les annonces et notifications ;
-   publier les manifestes ;
-   consulter statistiques, erreurs et rapports.

La publication doit passer par un workflow : brouillon → validation
automatique → aperçu/test → approbation humaine → publication.

Empêcher les doublons avec des identifiants stables, hashes et
vérification de version. Ne pas créer deux fois un contenu identique par
simple changement de nom.

## 19. Notifications et e-mails

Prévoir :

-   annonces administrateur ;
-   invitations de salon ;
-   début d'événement ;
-   résultats ;
-   récompenses ;
-   confirmation d'achat ;
-   sécurité du compte.

Séparer e-mails transactionnels et promotionnels. Respecter
consentement, désabonnement et règles applicables. Utiliser le
fournisseur déjà disponible si ses limites et sa fiabilité conviennent.

## 20. Google Colab et automatisation

Utiliser Colab comme environnement de traitement ponctuel, jamais comme
serveur permanent du jeu.

Workflows possibles :

-   conversion de textures ;
-   traitement d'assets ;
-   Blender en mode batch si compatible ;
-   génération de LOD/atlas lorsque les outils le permettent ;
-   analyse de taille ;
-   validation de ressources ;
-   rapports ;
-   préparation de packs.

Les builds et validations répétables doivent être automatisés par
scripts et CI/CD lorsque possible. Les résultats doivent être stockés
dans un emplacement durable, pas uniquement dans une session Colab
temporaire.

## 21. Ordre de travail prioritaire

### Étape 1 --- Audit

Comprendre le projet, les fonctionnalités existantes, le poids Web et le
serveur actuel.

### Étape 2 --- Optimisation du démarrage

Réduire le temps avant le menu, le téléchargement initial et les
ressources chargées inutilement.

### Étape 3 --- Modularité du contenu

Catalogues de voitures/circuits, manifestes, packs et chargement
différé.

### Étape 4 --- UX et manette

Simplifier le menu existant et assurer une navigation complète au
contrôleur.

### Étape 5 --- Pipeline véhicules

Automatiser l'import Telegram et la validation.

### Étape 6 --- Pipeline circuits

Routes splines, topographie, éléments dynamiques et kits urbains.

### Étape 7 --- Site web

Construire le site immersif et léger, avec compte et lancement du jeu.

### Étape 8 --- Synchronisation

Comptes, inventaire, progression et API.

### Étape 9 --- Multijoueur

Salons, sessions, validation serveur et social.

### Étape 10 --- Administration, compétitions et économie

Publier du contenu, organiser les événements et ajouter les paiements
conformes.

Ne pas avancer automatiquement à l'étape suivante si la précédente n'a
pas été testée.

## 22. Règles de travail pour Antigravity

À chaque tâche :

1.  Lire les fichiers et comprendre le contexte.
2.  Décrire brièvement le plan de modification.
3.  Identifier les fichiers touchés.
4.  Effectuer une modification ciblée.
5.  Lancer les tests et builds pertinents.
6.  Mesurer les résultats.
7.  Documenter les changements et limites.
8.  Signaler les décisions nécessitant l'approbation de l'utilisateur.

Si une dépendance manque, une licence est incertaine, un service payant
est nécessaire ou une modification risque de casser une fonction
existante, arrêter la partie concernée et demander une décision au lieu
d'inventer une solution.

Ne pas installer de nombreux skills ou outils au hasard. Identifier les
besoins précis, vérifier les instructions et installer uniquement ce qui
apporte une capacité utile. Le skill Impeccable est déjà présent et doit
être utilisé pour améliorer la qualité de l'interface, mais la direction
artistique doit rester guidée par des références et une validation
humaine.

## 23. Critères de réussite

Le projet est considéré comme bien avancé lorsque :

-   le menu s'affiche rapidement ;
-   le Web ne télécharge pas inutilement tous les contenus ;
-   les builds PC, Web et Android sont testés séparément ;
-   une voiture peut être ajoutée par le workflow sans modification
    dispersée du code ;
-   un circuit peut être publié avec un processus contrôlé ;
-   les packs sont versionnés, vérifiés et téléchargeables de façon
    fiable ;
-   le VPS conserve une marge de ressources et les autres projets
    restent stables ;
-   le jeu est entièrement navigable à la manette ;
-   les comptes et données critiques sont validés côté serveur ;
-   le site est rapide, visuellement cohérent et fonctionnel ;
-   les performances sont mesurées sur le matériel cible ;
-   les fonctionnalités non terminées sont clairement identifiées.

------------------------------------------------------------------------

## Instruction finale

Commence par **l'audit du projet existant**. Ne crée pas une nouvelle
architecture parallèle sans examiner les scènes, scripts, API,
fonctionnalités et assets déjà présents.

Après l'audit, propose un plan de migration incrémental avec : - ce qui
peut être conservé ; - ce qui doit être refactorisé ; - ce qui doit être
ajouté ; - les risques ; - les tests ; - les gains attendus.

L'objectif est de transformer progressivement le jeu existant en une
plateforme de course réaliste, performante, modulaire, multi-plateforme
et extensible, tout en protégeant les ressources du VPS et en gardant le
téléchargement initial aussi léger que possible.
