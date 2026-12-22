# Plan des phases 3 à 7

Commande du 22/12/2026 : « Fais-moi toutes les autres phases, corrige tous les bugs, fais les choses bien. »

Règles tenues à chaque étape : code testé (unités, parcours, Android virtuel), images regardées, `docs/SUIVI.md` à jour, une APK jouable par phase. Rien n'est annoncé sans avoir été essayé. Aucune fonction existante n'est retirée.

## 1. Vocabulaire du jeu

| Mot | Sens |
|---|---|
| songes | monnaie. On vend à `valeur`, on achète à 4 × `valeur` (arrondi) |
| éclats | expérience de l'île. Niveau n atteint à `30 × (n-1)^1,6` éclats, niveaux 1 à 30 |
| réserve | objets à poser et matériaux rangés à la maison, sans limite. Le sac reste limité (24 cases, puis 32 et 40) |
| carnet | menu qui regroupe carte, missions, collections, recettes, profil, calendrier, amis, photo, réglages |
| bâtiment | toujours coiffé d'un chapeau : on reconnaît chaque lieu à son chapeau |

Saisons : 7 jours de jeu chacune, printemps d'abord (28 jours par an). Avec l'heure réelle, c'est la vraie saison. Météo tirée de la graine de l'île et du jour, par tranche (matin, après-midi, soir). Jours 1 et 2 toujours beaux.

Pas de pression : rien ne meurt, aucun outil ne casse, l'amitié ne baisse pas, aucun objectif n'est obligatoire, rien ne se perd quand on ne joue pas.

## 2. Habitants et bâtiments

Chaque habitant porte un morceau de ciel et tient un lieu. Sa maison est à l'étage de son bâtiment.

| Id | Nom | Espèce | Personnalité | Ciel | Lieu et chapeau | Niveau |
|---|---|---|---|---|---|---|
| aubin | Aubin | renard | rêveur | aube | mairie, haut-de-forme | 1 (mairie : 14) |
| grisou | Grisou | chat | farceur | orage d'été | boutique, béret | 3 |
| brume | Brume | lapine | timide | nuage du matin | jardinerie, chapeau de paille | 4 |
| neree | Nérée | loutre | joyeuse | nuit de mer | port, casquette de marin | 5 |
| kaki | Kaki | panda roux | aventurière | crépuscule | atelier, chapka | 7 |
| quasar | Quasar | hérisson | curieux | Voie lactée | musée, chapeau d'explorateur | 8 |
| honore | Honoré | ours | gourmand | plein soleil | café-restaurant, toque | 10 |
| boreal | Boréal | pingouin | élégant | aurore boréale | couture, capeline | 12 |
| clapotine | Clapotine | grenouille | artiste | arc-en-ciel | salle des fêtes, chapeau pointu | 16 |
| samare | Samare | écureuil | sportive | soir d'automne | centre de loisirs, casquette à hélice | 18 |

Sans tenancier : bibliothèque (mortier, niveau 20), gare des nuages (casquette de chef de gare, niveau 22), jardin public (kiosque, niveau 24).

Arrivée : au niveau voulu, le visiteur plante sa tente près du ponton. On lui parle, il demande un lieu ; on pose son bâtiment (songes + matériaux) ; il emménage le lendemain.

« Île vitrine » : bouton sur l'écran titre, partie à part où tout est débloqué et posé, pour tout essayer (joueur testeur, tests automatiques). Elle n'écrase jamais la partie normale.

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
| `scripts/net` | protocole, client, hôte Wi-Fi, avatars distants |
| `serveur/` | serveur en ligne (Cloudflare Workers + Durable Objects) et ses tests |
| `data` | meubles, batiments, recettes, habitants, dialogues, poissons, insectes, cultures, niveaux, evenements, missions |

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
- [ ] Saisons et météo (rendu, sons, effets sur le monde)
- [ ] Neuf habitants, routines, bavardages entre eux, dialogues propres
- [ ] Potager, fleurs croisées, arbres fruitiers
- [ ] Pêche, insectes, fouilles, rochers
- [ ] Missions, lettres, anniversaires

### Phase 5 — Progression (0.5)
- [ ] Éclats, niveaux, déblocages, objectifs facultatifs, succès, profil
- [ ] Boutiques, stocks du jour, café, couture
- [ ] Collections avec fiches, musée visitable
- [ ] Calendrier, fêtes, concours, chasse au trésor, course
- [ ] Îles secondaires par le port
- [ ] Île vitrine

### Phase 6 — Multijoueur (0.6)
- [ ] Protocole commun ; visites en Wi-Fi local, sans compte ni serveur
- [ ] Serveur en ligne : comptes anonymes, code ami, sauvegarde, visites, lettres, échanges en quatre étapes
- [ ] Permissions, phrases toutes faites, filtre, blocage, signalement, contrôle parental
- [ ] Mise en ligne en un clic par le propriétaire du dépôt (compte Cloudflare à lui)

### Phase 7 — Finitions (0.7)
- [ ] Musiques et sons des nouveaux lieux, photo, retouches graphiques
- [ ] Optimisation (lots, distances), mesures
- [ ] Sécurité, clé de magasin, bundle AAB, fiche Google Play, confidentialité
- [ ] Tests complets, documentation

Hors de portée d'ici, à faire par le propriétaire : compte Google Play et publication, compte Cloudflare, compte Apple et Mac, vrais essais sur téléphone, relecture juridique.
