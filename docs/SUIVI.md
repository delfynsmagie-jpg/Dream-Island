# Island Crossing : suivi du projet

Document central du projet. Il est mis à jour à chaque version. Le dossier d'analyse complet (moteur, architecture, planning, coûts) est tenu à part, dans Claude. Le plan détaillé des phases est dans `docs/PLAN.md`.

Version : 0.4 (phase 4, vie et activités), 22 décembre 2026.

## Avancement

| Phase | État |
|---|---|
| 1. Conception | Terminée |
| 2. Premier prototype | Terminée (0.1) |
| 3. Construction | Terminée (0.3) |
| 4. Vie et activités | Terminée (0.4) |
| 5. Progression | En cours |
| 6. Multijoueur | À faire |
| 7. Finalisation | À faire |

Aucune version n'a encore été essayée sur un vrai téléphone. Les essais se font sur ordinateur et sur un Android 14 virtuel.

## Fonctionnalités terminées

Chaque ligne est jouée par le parcours automatique (`tests/parcours.gd`), avec de vrais événements tactiles, ou vérifiée par `tests/unites.gd`.

**Personnage**
- Création : 10 peaux, 8 formes d'yeux, 10 couleurs d'yeux, sourcils, bouches, joues, 10 coiffures, 12 couleurs de cheveux, prénom.
- 29 vêtements et accessoires, plusieurs couleurs chacun ; 6 tenues enregistrables ; tirage au hasard.
- Marche, course, saut, assise, six gestes, expressions du visage, clignement des yeux.

**Commandes**
- Joystick flottant, toucher pour se déplacer ou agir, les deux à la fois ; mode gaucher.
- Caméra : tourner, incliner, zoomer en pinçant ; vitesse et inversion réglables.
- Bouton d'action qui change selon ce qui est proche, actions secondaires au-dessus ; bouton retour d'Android.

**Île**
- Relief, plage, rivière, bassin, cascade, falaise, pont, ponton, belvédère, camp.
- Cycle de 24 heures (temps du jeu ou heure réelle), quatre saisons de sept jours, sept temps (soleil, nuages, pluie, orage, brouillard, vent, neige) avec leurs sons.
- Vue toujours dégagée : la maison et les arbres s'effacent quand ils cachent le personnage.

**Construction (phase 3)**
- Mode construction : catalogue, aperçu vert ou rouge avec la raison du refus, rotation, couleurs, déplacer, ranger, annuler 20 fois.
- 14 bâtiments coiffés d'un chapeau, chemins peints en cinq styles, relief (lever, creuser, aplanir), ponts, arbres et rochers déplaçables.
- Maison qui s'agrandit : 7 pièces, papiers peints, sols, meubles libres. Meubles en 9 styles.
- Établi, cuisine, recettes, matériaux, outils, réserve.

**Habitants (phase 4)**
- Dix habitants, dix espèces, dix caractères. Chacun arrive au bon niveau, plante sa tente, demande un lieu, puis tient ce lieu aux heures affichées.
- Vie autonome : journée découpée, déplacements, repas, sommeil, activités selon le temps, bavardages entre eux, réactions aux gestes du joueur.
- Dialogues propres à chacun, selon l'heure, la saison, le temps, l'amitié et les anniversaires. Une activité s'affiche en bulle au-dessus de la tête.
- 20 histoires à suivre et des services du jour, sans date limite.

**Activités (phase 4)**
- Potager : bêcher, semer, arroser, récolter ; 8 cultures selon les saisons ; fleurs qui se croisent la nuit. Rien ne meurt.
- Pêche : mer, rivière, lac ; ombres, touche, combat ; mode simplifié pour qui le souhaite.
- Insectes au filet, fouilles à la pelle (étoiles dans la terre), minerais à la pioche.
- Courrier : boîte aux lettres, cadeaux joints, réponse par phrases choisies.

**Autour du jeu**
- Sauvegarde automatique contrôlée, avec copie de secours. Les parties des versions 0.1 et 0.3 sont reprises.
- Carte de l'île avec les habitants, sac et réserve, pancartes à écrire (filtre de mots), longue-vue.
- Réglages : 4 niveaux graphiques, ombres, effets, 30 ou 60 images par seconde, son en 4 volumes, commandes, taille du texte, mouvements réduits, activités simplifiées.
- Écrans vérifiés de la tablette (4:3) au téléphone très allongé (21:9), encoche comprise.

## Pas encore fait

- Boutiques, musée, collections, fêtes, objectifs, îles secondaires (phase 5, en cours).
- Multijoueur, comptes (phase 6). iPhone, autres langues (après la phase 7).

## Essais

| Essai | Ce qui est vérifié | Dernier résultat |
|---|---|---|
| Règles du jeu (`tests/unites.gd`) | Contenu, sauvegarde, dialogues, missions, potager, pêche, saisons, accès à chaque objet | 8 066 vérifications, 0 échec |
| Partie complète (`tests/parcours.gd`) | Toutes les étapes jouées avec de vrais événements tactiles, 119 photos | 93 étapes, 0 échec |
| Partie courte sur Android 14 virtuel (`tests/emulateur.sh`) | De la création à la reprise de la partie, activités comprises | Branche `ci-results` |
| L'APK à installer, sur Android 14 virtuel | Lancement, toucher, passage par l'accueil, retour dans le jeu | Branche `ci-results` |

Une image vide, une erreur graphique ou une erreur de script fait échouer l'essai.

## Bugs

| Problème | État |
|---|---|
| Le port ne pouvait pas être posé : la règle refusait la mer elle-même (présent dans la 0.3) | Corrigé dans la 0.4 |
| Les styles de meubles ne s'ouvraient pas au niveau prévu (présent dans la 0.3) | Corrigé dans la 0.4 |
| Commerçant invisible ou hors d'atteinte dans son magasin | Corrigé dans la 0.4 |
| Ligne lâchée pendant la pêche : l'action ne se terminait jamais | Corrigé dans la 0.4 |
| Boîte aux lettres impossible à ouvrir si un habitant passait à côté | Corrigé dans la 0.4 |
| Aubin pouvait apparaître dans un objet posé par le joueur | Corrigé dans la 0.4 |
| Icône absente par temps de brouillard | Corrigé dans la 0.4 |
| Écran vide sur l'Android virtuel, alors que le jeu répondait | Corrigé. Le moteur graphique « swiftshader » de l'émulateur refuse les programmes de Godot ; l'essai utilise `-gpu host` (Mesa) |
| Fermeture si Android recrée l'application pendant son chargement | Connu, lié au moteur : il suffit de la rouvrir |

## Limites connues

- Pas encore essayé sur un vrai téléphone : la fluidité, la chauffe et l'autonomie restent à mesurer.
- Les reflets de la mer sont simulés par la couleur du ciel, à tous les niveaux graphiques.
- Le premier lancement est plus long que les suivants : le téléphone prépare les graphismes une fois pour toutes.
- Village complet (14 bâtiments, 113 objets) : 277 000 triangles et 264 appels de dessin au plus, qualité économique.

## Décisions techniques

| Décision | Raison |
|---|---|
| Godot 4.7.2, rendu Compatibility (OpenGL ES 3) | Le plus large choix de téléphones, fabrication sans licence |
| Déplacements sans moteur physique (`scripts/world/walk_map.gd`) | Même résultat sur le téléphone et sur un futur serveur |
| Contenu en JSON (`data/`) | Ajouter un objet, une tenue ou un habitant sans toucher au code |
| Un module par sujet (`scripts/systemes`) | Pêche, potager ou missions se modifient sans risque pour le reste |
| Météo, stocks et trouvailles tirés d'une graine et du jour | Même résultat sur deux téléphones, et la sauvegarde reste petite |
| Tout ce qui appartient à l'île est dans `state.world` | C'est ce bloc, et lui seul, qu'un ami visitera |
| Modèles, textures et sons fabriqués par programme (`tools/art`) | Originalité garantie, tout peut être refait ou ajusté |
| Trois versions des végétaux : proche, lointaine, ombre | Deux fois moins de triangles pour la même image |
| Identifiant d'application neutre (`com.delfynsmagie.ile.prototype`) | Le nom du jeu peut changer sans perdre les parties ni casser les mises à jour |
| Nom du jeu écrit une seule fois (`project.godot`) | Le logo, l'écran titre et l'APK le reprennent |
| Clé de signature de test publique | Les mises à jour s'installent par-dessus. La version de magasin aura une clé secrète |
| Mise en téléchargement (Releases) lancée à la main | Décision réservée au propriétaire du dépôt |

## Où se trouve quoi

- `scripts/main.gd` : enchaînement du jeu (titre, création, jeu, dialogues, maison, sauvegarde).
- `scripts/core` : partie, horloge, saisons, dialogues, réglages, son.
- `scripts/systemes` : construction, météo, habitants, potager, pêche, insectes, fouilles, missions, courrier.
- `scripts/world` : île, bâtiments, objets posés, ramassage, déplacements, lumière, effets, pièces.
- `scripts/characters` : joueur, habitants, visages, animations.
- `scripts/ui` : écrans.
- `data` : contenu ; `tools/contenu` fabrique les textes, `tools/art` les modèles et les sons.

## Prochaines étapes

1. Phase 5 : boutiques, musée, collections, fêtes, objectifs facultatifs, îles secondaires, île vitrine.
2. Phase 6 : visites entre amis en Wi-Fi local, puis serveur en ligne.
3. Phase 7 : finitions, optimisation, sécurité, fiche de magasin.
4. Par le propriétaire : essai sur un vrai téléphone, compte Google Play, choix définitif du nom.
