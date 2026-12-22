# Island Crossing : suivi du projet

Document central du projet. Il est mis à jour à chaque version. Le dossier d'analyse complet (moteur, architecture, planning, coûts) est tenu à part, dans Claude.

Version : 0.1 (prototype, phase 2), 22 décembre 2026.

## Avancement

| Phase | État |
|---|---|
| 1. Conception | Terminée |
| 2. Premier prototype | Jouable, à essayer sur de vrais téléphones |
| 3. Construction | À faire |
| 4. Vie et activités | À faire |
| 5. Progression | À faire |
| 6. Multijoueur | À faire |
| 7. Finalisation | À faire |

## Fonctionnalités terminées

Chaque ligne est jouée par le parcours automatique (`tests/parcours.gd`), avec de vrais événements tactiles, ou vérifiée par `tests/unites.gd`.

**Personnage**
- Création : 10 peaux, 8 formes d'yeux, 10 couleurs d'yeux, sourcils, bouches, joues, 10 coiffures, 12 couleurs de cheveux, prénom.
- 29 vêtements et accessoires, plusieurs couleurs chacun ; 6 tenues enregistrables ; tirage au hasard.
- Marche, course, saut, assise, six gestes, expressions du visage, clignement des yeux.

**Commandes**
- Joystick flottant, toucher pour se déplacer ou agir, les deux à la fois ; mode gaucher.
- Caméra : tourner, incliner, zoomer en pinçant ; vitesse et inversion réglables.
- Bouton d'action qui change selon ce qui est proche ; bouton retour d'Android.

**Île**
- Relief, plage, rivière, bassin, cascade, falaise, pont, ponton, belvédère, camp.
- Vue toujours dégagée : la maison et les arbres s'effacent quand ils cachent le personnage.
- 74 arbres de quatre espèces, 132 fleurs à cueillir, buissons, rochers.
- Cycle de 24 heures (temps du jeu ou heure réelle), soleil, lune, étoiles, nuages, lampadaires.
- Pétales, papillons, lucioles, mouettes, fumée, éclaboussures.

**Ramassage**
- Fleurs, coquillages, étoiles de mer, bois, cailloux, champignons, pommes et noix de coco en secouant les arbres.
- Sac de 24 cases ; l'île se regarnit chaque jour.

**Habitant**
- Aubin : 7 tranches horaires, déplacements autonomes, sommeil, flûte, regard, réactions aux gestes.
- 30 conversations selon l'heure, la tenue, le sac, l'amitié ; amitié sur 100 points ; un cadeau compté par jour.
- Quête en cinq étapes, « La Pierre d'aube », avec récompense.

**Maison**
- Intérieur meublé : lit (dormir jusqu'au matin, au soir ou à midi), dressing, tabourets.

**Autour du jeu**
- Sauvegarde automatique contrôlée, avec copie de secours.
- Carte de l'île, sac, lettre, pancarte, longue-vue.
- Écrans vérifiés de la tablette (4:3) au téléphone très allongé (21:9), encoche comprise.
- Réglages : 4 niveaux graphiques, ombres, effets, 30 ou 60 images par seconde, son en 4 volumes, commandes, taille du texte, mouvements réduits.
- Baisse automatique de la qualité si le téléphone ne suit pas.
- 4 musiques et 51 sons originaux.

## Pas encore fait

- Placement de meubles et de bâtiments, artisanat (phase 3).
- Jardin, pêche, insectes, météo, autres habitants (phase 4).
- Niveaux, monnaie utilisable, musée, boutique (phase 5). La « valeur en songes » des objets est déjà affichée, mais rien ne s'achète.
- Multijoueur, comptes (phase 6). iPhone, autres langues (phase 7).

## Essais

| Essai | Ce qui est vérifié | Où |
|---|---|---|
| Règles du jeu | Contenu, sauvegarde, dialogues, quête, accès à chaque objet, vue dégagée | `tests/unites.gd` |
| Partie complète | 44 étapes jouées avec de vrais événements tactiles, photos à l'appui | `tests/parcours.gd` |
| Partie courte sur Android 14 virtuel | 28 étapes, de la création à la reprise de la partie | `tests/emulateur.sh` |
| L'APK à installer, sur Android 14 virtuel | Lancement, toucher, passage par l'accueil, retour dans le jeu | `tests/emulateur.sh` |

Une image vide, une erreur graphique ou une erreur de script fait échouer l'essai. Résultats, captures et APK de la dernière version : branche `ci-results`.

## Bugs

| Problème | État |
|---|---|
| Écran vide sur l'Android virtuel, alors que le jeu répondait | Corrigé le 22/12/2026. Le moteur graphique « swiftshader » de l'émulateur refuse les programmes de Godot ; l'essai utilise maintenant `-gpu host` (Mesa), conforme à la norme OpenGL ES |
| Caméra à l'intérieur du toit quand on passe derrière la maison | Corrigé le 22/12/2026 |
| On traversait Aubin | Corrigé le 22/12/2026 |
| Personnage coupé dans l'écran de création sur tablette | Corrigé le 22/12/2026 |
| Fermeture si Android recrée l'application pendant son chargement | Connu, lié au moteur : il suffit de la rouvrir |

## Limites connues

- Pas encore essayé sur un vrai téléphone : la fluidité, la chauffe et l'autonomie restent à mesurer.
- Les reflets de la mer sont simulés par la couleur du ciel, à tous les niveaux graphiques.
- Le premier lancement est plus long que les suivants : le téléphone prépare les graphismes une fois pour toutes.

## Décisions techniques

| Décision | Raison |
|---|---|
| Godot 4.7.2, rendu Compatibility (OpenGL ES 3) | Le plus large choix de téléphones, fabrication sans licence |
| Déplacements sans moteur physique (`scripts/world/walk_map.gd`) | Même résultat sur le téléphone et sur un futur serveur |
| Contenu en JSON (`data/`) | Ajouter un objet, une tenue ou un habitant sans toucher au code |
| Objets du jour tirés d'une graine (`Jeu.state.world.seed`) | La sauvegarde ne note que ce qui a été pris |
| Modèles, textures et sons fabriqués par programme (`tools/art`) | Originalité garantie, tout peut être refait ou ajusté |
| Trois versions des végétaux : proche, lointaine, ombre | Deux fois moins de triangles pour la même image. Les deux dernières ne percent jamais les feuilles, ce qui soulage le processeur graphique |
| Identifiant d'application neutre (`com.delfynsmagie.ile.prototype`) | Le nom du jeu peut changer sans perdre les parties ni casser les mises à jour |
| Nom du jeu écrit une seule fois (`project.godot`) | Le logo, l'écran titre et l'APK le reprennent |
| Clé de signature de test publique | Les mises à jour du prototype s'installent par-dessus. La version de magasin aura une clé secrète |
| Mise en téléchargement (Releases) lancée à la main | Décision réservée au propriétaire du dépôt |

## Où se trouve quoi

- `scripts/main.gd` : enchaînement du jeu (titre, création, jeu, dialogues, maison, sauvegarde).
- `scripts/core` : partie, horloge, dialogues, réglages, son.
- `scripts/world` : île, lieux, ramassage, déplacements, lumière, effets, intérieur.
- `scripts/characters` : joueur, habitant, visages, animations.
- `scripts/ui` : écrans.
- `data/dialogues.json`, `data/habitants.json`, `data/objets.json`, `data/wardrobe.json`, `data/ile.json` : contenu.

## Prochaines étapes

1. Essai sur un vrai téléphone, puis réglage de la fluidité et des commandes selon le retour.
2. Phase 3 : mode construction (catalogue, aperçu vert ou rouge, rotation, annulation), meubles, établi.
