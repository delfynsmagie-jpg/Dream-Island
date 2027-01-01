# Plan des phases 3 à 7

Commande du 22/12/2026 : « Fais-moi toutes les autres phases, corrige tous les bugs, fais les choses bien. »

Règles tenues à chaque étape : code testé (unités, parcours, Android virtuel), images regardées, `docs/SUIVI.md` à jour, une APK jouable par phase. Rien n'est annoncé sans avoir été essayé. Aucune fonction existante n'est retirée.

## 1. Vocabulaire du jeu

| Mot | Sens |
|---|---|
| songes | nom interne des piécettes, la monnaie du jeu. On vend à `valeur`, on achète à 4 × `valeur` (arrondi) |
| éclats | expérience de l'île. Niveau n atteint à `40m + 16m(m-1) + m(m-1)(2m-1)/12` éclats, avec m = n-1 (1 614 au niveau 10, 7 286 au 20, 18 429 au 30). Pas de niveau maximum ; tout est débloqué au niveau 30 (`Jeu.LEVEL_ALL`), et les niveaux suivants donnent des titres, des piécettes et des trophées |
| réserve | objets à poser et matériaux rangés à la maison, sans limite. Le sac reste limité (24 cases, puis 32 et 40) |
| carnet | menu qui regroupe carte, missions, collections, recettes, profil, calendrier, amis, photo, réglages |
| bâtiment | toujours coiffé d'un chapeau : on reconnaît chaque lieu à son chapeau |

Temps réel (depuis la 0.17) : l'heure, la date et la saison sont celles du téléphone (hiver de décembre à février, puis trois mois chacune). Météo tirée de la graine de l'île et du jour, par tranches de deux heures. Les deux premières heures d'une île, il fait toujours beau. L'île se renouvelle toutes les trente minutes (un « tour »).

Pas de pression : rien ne meurt, aucun outil ne casse, l'amitié ne baisse pas, aucun objectif n'est obligatoire, rien ne se perd quand on ne joue pas.

## 2. Habitants et bâtiments

Chaque habitant porte un morceau de ciel et tient un lieu. Sa maison est à l'étage de son bâtiment.

| Id | Nom | Espèce | Personnalité | Ciel | Lieu et chapeau | Niveau |
|---|---|---|---|---|---|---|
| aubin | Aubin | renard | rêveur | aube | mairie, haut-de-forme | 1 (mairie : 8) |
| grisou | Grisou | chat | farceur | orage d'été | boutique, béret | 2 |
| brume | Brume | lapine | timide | nuage du matin | jardinerie, chapeau de paille | 4 |
| neree | Nérée | loutre | joyeuse | nuit de mer | port, casquette de marin | 4 |
| kaki | Kaki | panda roux | aventurière | crépuscule | atelier, chapka | 5 |
| quasar | Quasar | hérisson | curieux | Voie lactée | musée, chapeau d'explorateur | 3 |
| honore | Honoré | ours | gourmand | plein soleil | café-restaurant, toque | 6 |
| boreal | Boréal | pingouin | élégant | aurore boréale | couture, capeline | 3 |
| clapotine | Clapotine | grenouille | artiste | arc-en-ciel | salle des fêtes, chapeau pointu | 9 |
| samare | Samare | écureuil | sportive | soir d'automne | centre de loisirs, casquette à hélice | 10 |

Sans tenancier : bibliothèque (mortier, niveau 12), gare des nuages (casquette de chef de gare, niveau 13), jardin public (kiosque, niveau 15).

Les villageois s'ajoutent aux commerçants : dix possibles, cinq au plus, un visiteur chaque mercredi et chaque samedi (`scripts/systemes/residents.gd`, `data/villageois.json`). Ventôse, la tortue pressée, tient le magasin de véhicules (niveau 2).

Arrivée : au niveau voulu, le visiteur plante sa tente près du ponton. On lui parle, il demande un lieu ; on pose son bâtiment (songes + matériaux) ; il emménage le lendemain.

« Île terminée » (`scripts/core/vitrine.gd`, `data/vitrine.json`) : une île où tout est débloqué et posé. Elle sert aux essais automatiques et, depuis la 0.9.1, au créateur du jeu : cinq touchers sur le numéro de version de l'écran titre, puis son code, font apparaître le bouton sur son téléphone. Le dépôt ne contient que l'empreinte du code. La visite n'enregistre rien.

## 3. État de la partie (version 2)

Tout ce qui appartient à l'île est dans `state.world` (visitable par un ami) ; le reste est au joueur.

- `world` : `seed`, `arbres {id:{t,x,z,r,s,j?}}`, `fleurs {id:{t,x,z,c,p?}}`, `buissons`, `rochers`, `poses [{i,x,z,r,v,u}]`, `batiments [{i,x,z,r,u}]`, `chemins` (cases peintes), `relief` (sommets modifiés), `potager`, `maison {niveau,toit,pieces{...}}`, ramassage du jour.
- joueur : `songes`, `eclats`, `bag`, `bag_size`, `reserve`, `recettes`, `outils`, `habitants`, `missions`, `objectifs`, `collection`, `musee`, `courrier`, `succes`, `records`.

Une partie du prototype est convertie automatiquement (version 1 → 2), sans rien perdre.

## 4. Architecture ajoutée

`Main` garde l'enchaînement (titre, création, jeu, dialogues). Chaque système est un module (`scripts/systemes/module.gd`) : `setup(main)`, `refresh()`, `new_day()`, `tick(delta)`, `act(interaction) -> bool`.

| Dossier | Ajouts |
|---|---|
| `scripts/core` | progres (éclats, niveaux, succès, collections), saison (calendrier, météo), commerce |
| `scripts/world` | poses, chantier, batiments, interieur, relief et chemins, potager, peche, insectes, fouilles, meteo |
| `scripts/characters` | habitants (gestion), activités |
| `scripts/ui` | chantier, établi, boutique, carnet, collections, profil, missions, calendrier, courrier, amis, photo |
| `scripts/net` | liaison entre téléphones, recherche des îles proches, avatars des amis |
| `data` | meubles, batiments, recettes, habitants, villageois, vehicules, dialogues, poissons, insectes, cultures, niveaux, evenements, missions |

## 5. Phases

### Phase 3 — Construction (version 0.3)
- [x] État v2, conversion, monde construit depuis la partie (arbres, fleurs, buissons, rochers retirables)
- [x] Obstacles et chemins recalculés par zone
- [x] Mode construction : caméra, catalogue, aperçu vert ou rouge avec la raison, rotation, couleurs, déplacer, ranger, annuler (20)
- [x] Objets d'extérieur et meubles (9 styles), générateur `tools/art/meubles.py`
- [x] Chemins peints (5 styles), relief (lever, creuser, aplanir), ponts
- [x] Bâtiments à chapeau, générateur `tools/art/batiments.py`
- [x] Maison : pièces à débloquer, papiers peints, sols, meubles libres, extérieur qui grandit
- [x] Établi, recettes, matériaux, réserve

### Phase 4 — Vie et activités (0.4)
- [x] Saisons et météo (rendu, sons, effets sur le monde)
- [x] Neuf habitants, routines, bavardages entre eux, dialogues propres
- [x] Potager, fleurs croisées, arbres fruitiers
- [x] Pêche, insectes, fouilles, rochers
- [x] Missions, lettres, anniversaires

### Phase 5 — Progression, villageois et véhicules (0.5)
- [x] Éclats, niveaux, déblocages, objectifs facultatifs, succès, profil
- [x] Boutiques, stocks du jour, café, couture
- [x] Collections avec fiches, musée visitable
- [x] Calendrier, fêtes, concours, chasse au trésor, course
- [x] Îles secondaires par le port
- [x] Île vitrine

Ajouts demandés le 22 décembre :
- [x] Tout s'ouvre tôt ; un établi attend le joueur dès le premier jour, un guide montre les premiers pas
- [x] Île agrandie, falaises, rivières et cascades refaites, outil « Modeler l'île »
- [x] Un visiteur par semaine, cinq villageois au plus, maisons à poser, services et histoires
- [x] Magasin de véhicules : skateboard, rollers, trottinette, vélo
- [x] Trophées du musée, revente de vêtements

### Phase 6 — Multijoueur local (0.6)
Décision du 22 décembre : « C'est un multijoueur local, c'est pas un multijoueur. » Pas de compte, pas de serveur : les téléphones se parlent directement, en Wi-Fi ou par le partage de connexion de l'un d'eux.
- [x] Bouton « Multijoueur local » dans le menu ; créer une île privée ou la rejoindre avec un code ; 5 joueurs au plus
- [x] Deux sortes d'îles : la sienne, ou une « île commune » gardée à part de sa partie
- [x] Même île pour tous : déplacements, véhicules, gestes, villageois, heure et temps identiques
- [x] Permissions choisies par l'hôte (se promener, ramasser, construire), retrait et blocage d'un joueur
- [x] Phrases toutes faites et texte filtré, cadeaux et échanges confirmés des deux côtés, visites de maisons
- [x] Liste des amis déjà rencontrés
- [x] Jouer ensemble : course à pied, course sur roues, chasse aux étoiles, concours de décoration, avec classement

### Phase 7 — Finitions (0.7)
- [x] Quinze musiques selon le lieu, l'heure, le temps et la saison ; mode photo et album ; retouches graphiques sur toute l'île, de jour, de nuit, sous la pluie et sous la neige
- [x] Abattre un arbre, contrôle parental, copie de la partie, aide et mentions légales
- [x] Optimisation : effacement des arbres d'un bloc, même image sans ombres pour les téléphones modestes, mesures du poids et de la mémoire
- [x] Sécurité : messages du réseau et fichiers de partie contrôlés, code famille gardé en empreinte
- [x] Paquet AAB fabriqué et contrôlé, guide et fiche Google Play, images, confidentialité
- [x] Tests complets sur cinq Android virtuels, documentation

### Version 0.10 — Le deuxième port et la grande ville
Demande du 24 décembre : un deuxième port avec un grand bateau, une grande ville avec boutiques, habitants autonomes, activités, fête et rencontres entre joueurs, disponible au niveau 10 ; le premier port réservé aux trois îles à ressources, sa maison collée à l'eau ; pas de niveau maximum, une montée longue et liée aux quêtes. Le 25 décembre : les îles à ressources au niveau 10, la grande ville au niveau 15.
- [x] Grand quai et paquebot à l'ouest de la plage, maison du premier port sur pilotis ; les parties commencées reçoivent les deux ports sans rien perdre (`Village.harbours`)
- [x] Belle-Étoile (`data/iles/ville.json`, dessinée par `tools/art/ville.py`) : 30 bâtiments, rues, place, esplanade, quai, tour, grande roue, scène
- [x] Huit lieux où entrer (`tools/contenu/ville.py`) et leurs articles, dont 18 vêtements et 4 coiffures que l'on ne trouve que là
- [x] 22 citadins (`tools/contenu/ville_gens.py`, `scripts/systemes/citadins.gd`) ; six peuvent venir habiter sur l'île
- [x] Plaisirs (`scripts/systemes/plaisirs.gd`) : fête du soir, grande roue, tour, étoiles d'or, quatre jeux au Palais, petites annonces
- [x] Ville à plusieurs (`scripts/net/assemblee.gd`) : rencontre automatique sur le même Wi-Fi, sans code
- [x] Niveaux sans maximum, quêtes de niveau (`Progres.trials`), chapitre « Belle-Étoile »

### Versions 0.14 à 0.21 — Demandes du 25 au 28 décembre
- [x] 0.14 : décor de Noël, d'Halloween et de Pâques à la vraie date ; partie privée où l'on fait tout à plusieurs et qui reste allumée ; une seule grande ville jusqu'à douze joueurs ; 27 coiffures ; nom des villageois ; seize insectes ; mobilier du village déplaçable ; terrain et cascades refaits ; bugs visuels
- [x] 0.15 : faim et soif ; panneau des événements ; course de rollers et sa boutique ; lumière de minuit, vaisseau et vagues de monstres
- [x] 0.16 : le monde des nuages par la gare (personnages, ressources, boutique, animal caché) et la suite des quêtes jusqu'à la fin du jeu
- [x] 0.17 : tout en temps réel, pêche au bord des quais, plus personne ne tombe du Monde des Nuages
- [x] 0.18 : gare des nuages (hall, portail, quai du ciel, train où l'on monte) ; se voir entre amis au Monde des Nuages et sur les îles à ressources (`scripts/net/rencontre.gd`)
- [x] 0.19 : groupe de musique, petits métiers, objets du Monde des Nuages plus gros
- [x] 0.20 : cache-cache et jeux d'équipe
- [x] 0.21 : petit bateau, pêche au large, cinq îlots

### Versions 0.22 à 0.27 — Demandes du 29 décembre au 1er janvier
- [x] 0.22 : bateau de marchandises, aéroport, îlot aux énigmes, trois géants, Galerie des Merveilles et chaîne de paiement (fermée), trois maisons de défis, langues
- [x] 0.23 : abysses, temple englouti, vêtements homme et femme, invitations
- [x] 0.24 : Circuit Étincelle, monter à deux, garage, visites entre amis, classement mondial
- [x] 0.25 : vingt-six idées choisies par le propriétaire, îles du Volcan et du Grand Froid, île agrandie
- [x] 0.26 : six jeux à plusieurs en ville
- [x] 0.27 : île bien plus grande, quatorze maisons de la grande ville, tout se déplace, caméra immobile, cuisine et skatepark refaits, audit complet (`docs/AUDIT.md`)

### Huit idées de plus
Demande du 25 décembre : faire les huit idées proposées, chacune liée aux quêtes et à l'avancée du jeu. Chaque nouveauté a son chapitre, ses succès, ses quêtes de niveau, et s'ouvre à un niveau où il y avait peu à gagner.
- [x] 0.12 : compagnons (niveau 3) et ferme (poules niveau 6, moutons 8, abeilles 11)
- [x] 0.13 : dessiner ses motifs (niveau 7) et grotte à explorer (niveau 12)
- [x] 0.19 : en ville, groupe de musique (niveau 16) et petits métiers (17)
- [x] 0.20 : en ville, cache-cache et jeux d'équipe (niveau 15)
- [x] 0.21 : son propre bateau, tour de l'île, pêche au large et îlots (niveau 14)

Hors de portée d'ici, à faire par le propriétaire : compte Google Play et publication, compte Apple et Mac, vrais essais sur téléphone, relecture juridique.
