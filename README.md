# World of Living Lands

Un jeu mobile de vie sur une île, doux et vivant. *Quand un rêve est assez doux, il se met à flotter et devient une île.*

Jouable sur Android : une île en 3D à aménager et à modeler (falaises, rivières, cascades), un personnage à ton image, une maison-bonnet qui grandit, quatre saisons, dix commerçants qui portent chacun un morceau de ciel, cinq villageois à choisir parmi les visiteurs de la semaine, un compagnon à adopter, une petite ferme, un carnet à dessin dont les motifs se portent et se posent, une grotte à explorer, un potager, la pêche, les papillons, les fouilles, un musée et ses trophées, des magasins, des fêtes, des îles rêvées, quatre façons de rouler, la grande ville de Belle-Étoile où l'on va en paquebot (boutiques, grande roue, 22 citadins, une fête chaque soir), et la même île à cinq en multijoueur local.

## Jouer

1. Ouvre `island-crossing.apk` sur ton téléphone Android et autorise l'installation.
2. Au premier lancement, touche « Nouvelle partie ».

L'APK sort de l'onglet **Actions** (processus « APK Android »). Le propriétaire du dépôt choisit si elle paraît aussi dans l'onglet **Releases**, et si les téléphones reçoivent les nouvelles versions tout seuls : [docs/MISES_A_JOUR.md](docs/MISES_A_JOUR.md). Une nouvelle version s'installe par-dessus l'ancienne, sans perdre la partie.

Android 7 ou plus récent. Ni compte, ni publicité, ni achat. La partie reste sur le téléphone.

### À plusieurs

1. Mettez la même version du jeu sur chaque téléphone.
2. L'un touche « Multijoueur », puis « Créer une partie privée ». Un code s'affiche.
3. Les autres touchent « Multijoueur », « Rejoindre une île », et tapent le code. Cinq joueurs au plus, sur le même Wi-Fi ou chacun chez soi par internet.

Tout le monde y fait la même chose qu'en solo. Le créateur peut limiter quelqu'un. Quand il s'en va, la partie continue ; elle ne s'ouvre jamais sans le code.

Dans la grande ville (niveau 15), pas de code : ceux qui prennent le paquebot arrivent au même endroit, chacun avec sa partie, jusqu'à douze.

| Geste | Effet |
|---|---|
| Glisser à gauche | Marcher, puis courir |
| Glisser à droite | Tourner la caméra |
| Pincer, en construction ou en photo | Zoomer |
| Toucher un objet ou un villageois | Y aller et agir |
| Gros bouton rond | Cueillir, ramasser, parler, secouer, s'asseoir, entrer |

Une photo ? Carnet, puis « Photo » : pose, expression, filtre, cadre, et l'album garde tout.

Les réglages permettent de changer la qualité graphique (4 niveaux), les commandes (joystick, toucher, gaucher), le son, la taille du texte et l'horloge (temps du jeu ou heure réelle), de fermer le multijoueur par un code, et de copier sa partie dans un fichier pour changer de téléphone.

## Dossiers

| Dossier | Contenu |
|---|---|
| `scripts/core` | Règles : partie, horloge, dialogues, réglages, son |
| `scripts/systemes` | Construction, météo, habitants, villageois, potager, pêche, insectes, fouilles, missions, courrier, commerce, musée, fêtes, voyages, véhicules |
| `scripts/net` | Multijoueur local : liaison, recherche des îles proches, protocole, différences, échanges |
| `scripts/world` | Île, bâtiments, pièces, objets posés, déplacements, ramassage, lumière, effets |
| `scripts/characters` | Joueur, habitants, visages, animations |
| `scripts/ui` | Écrans et boutons |
| `data` | Contenu modifiable sans toucher au code : objets, tenues, habitants, dialogues, véhicules, île |
| `assets`, `shaders` | Modèles, textures, sons, rendu |
| `tools/art` | Programmes Python qui fabriquent les modèles, les textures, les icônes et la musique |
| `tools/contenu` | Programmes Python qui rangent les textes et les listes dans `data` |
| `tools/dev` | Outils de vérification et de mesure ; `compte.tscn` donne les chiffres du contenu |
| `tests` | Tests automatiques et parcours de jeu complet |
| `docs/SUIVI.md` | Fonctionnalités, tests, bugs connus, décisions, prochaines étapes |
| `docs/NOUVEAUTES.md`, `docs/MISES_A_JOUR.md` | Ce qui change à chaque version, et comment la recevoir |
| `docs/PUBLICATION.md`, `docs/CONFIDENTIALITE.md`, `docs/boutique` | Tout pour publier sur Google Play : étapes, textes, images, vie privée |

## Travailler sur le projet

Le projet s'ouvre avec [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) (version standard, aucun module à ajouter).

```bash
godot --headless --import                                   # première ouverture
godot                                                       # lancer le jeu
godot --headless res://tests/unites.tscn                    # tests unitaires
godot res://tests/parcours.tscn -- dossier=/tmp/captures    # parcours joué automatiquement, avec captures
```

Chaque envoi sur la branche `main` lance les tests, fabrique l'APK et l'essaie sur un Android virtuel (`.github/workflows/apk.yml`). Les captures, la fiche de l'APK et l'APK elle-même sont rangées dans la branche `ci-results`.

Pour refabriquer un modèle ou un son : Python 3.11 ou plus, puis `pip install numpy scipy scikit-image pillow cairocffi fast-simplification numba fonttools bpy` et par exemple `python tools/art/nature.py`.

## Originalité et licences

Les personnages, les modèles, les textures, les icônes, les musiques, les sons et les textes sont créés pour ce jeu. Aucun élément ne vient d'un autre jeu.

Polices Fredoka et Nunito : licence SIL OFL (`assets/fonts`). Moteur Godot : licence MIT.

La clé `outils_android/cle_de_test.keystore` est publique et ne sert qu'aux versions d'essai. La version destinée à un magasin a un autre identifiant et sera signée avec la clé secrète du propriétaire, jamais publiée ici.
