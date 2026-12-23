# Island Crossing : suivi du projet

Document central du projet. Il est mis à jour à chaque version. Le dossier d'analyse complet (moteur, architecture, planning, coûts) est tenu à part, dans Claude. Le plan détaillé des phases est dans `docs/PLAN.md`.

Version : 0.5 (phase 5, progression, villageois et véhicules), 23 décembre 2026.

## Avancement

| Phase | État |
|---|---|
| 1. Conception | Terminée |
| 2. Premier prototype | Terminée (0.1) |
| 3. Construction | Terminée (0.3) |
| 4. Vie et activités | Terminée (0.4) |
| 5. Progression | Terminée (0.5) |
| 6. Multijoueur local | En cours |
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
- Île de 147 m sur 83 m, moitié plus grande que dans la 0.4 (8 340 m² de terre contre 5 500) : deux plaines à l'est et à l'ouest pour les magasins et les maisons. Les parties commencées avant reçoivent les nouvelles plaines sans rien perdre.
- Relief, plages, rivière qui coule de marche en marche, cascade, bassin, falaises, mare, pont, ponton, belvédère, camp.
- Cycle de 24 heures (temps du jeu ou heure réelle), quatre saisons de sept jours, sept temps (soleil, nuages, pluie, orage, brouillard, vent, neige) avec leurs sons.
- Vue toujours dégagée : la maison et les arbres s'effacent quand ils cachent le personnage.

**Construction (phase 3)**
- Mode construction : catalogue, aperçu vert ou rouge avec la raison du refus, rotation, couleurs, déplacer, ranger, annuler 20 fois.
- « Modeler l'île » : falaises à deux étages, rivières, cascades et mares, rampes, sols et chemins en cinq styles, collines, ponts, potager. Tout s'ouvre dès le début, sans gros niveau à atteindre.
- 24 bâtiments coiffés d'un chapeau : la maison du joueur, 13 lieux publics, le magasin de véhicules et 9 maisons de villageois.
- Maison qui s'agrandit : 7 pièces, papiers peints, sols, meubles libres. Meubles en 9 styles.
- Établi, cuisine, recettes, matériaux, outils, réserve.

**Habitants (phase 4)**
- Dix habitants, dix espèces, dix caractères. Chacun arrive au bon niveau, plante sa tente, demande un lieu, puis tient ce lieu aux heures affichées.
- Vie autonome : journée découpée, déplacements, repas, sommeil, activités selon le temps, bavardages entre eux, réactions aux gestes du joueur.
- Dialogues propres à chacun, selon l'heure, la saison, le temps, l'amitié et les anniversaires. Une activité s'affiche en bulle au-dessus de la tête.
- 20 histoires à suivre et des services du jour, sans date limite.

**Villageois (phase 5)**
- Dix villageois possibles, cinq places. Chaque semaine un visiteur plante sa tente pour deux jours : on lui parle, on lui rend un service, puis on décide s'il reste. S'il reste, on choisit où poser sa maison ; il emménage le lendemain.
- Un villageois peut repartir si le joueur le lui demande ; un autre pourra venir à sa place. Chacun a ses heures, ses habitudes, ses paroles et ses histoires.

**Véhicules (phase 5)**
- Un magasin de véhicules tenu par Ventôse : skateboard, rollers, trottinette, vélo, six couleurs chacun. Ils vont plus vite que la course, s'arrêtent en roue libre et sonnent. On descend tout seul pour cueillir, construire ou entrer.

**Progression (phase 5)**
- Éclats et 30 niveaux, 50 succès, petites idées du jour et de la semaine toujours facultatives, profil avec titres et badges, guide des premiers pas.
- Boutique, maison de couture (59 vêtements et accessoires, achat et revente), jardinerie, café, atelier, magasin de véhicules : stock qui change chaque jour, prix fixes et affichés.
- Musée à visiter : 31 poissons, 24 insectes, 12 fossiles. Neuf trophées (bronze, argent, or) et un grand trophée à poser chez soi.
- 218 recettes, dont 30 secrètes de raretés différentes, trouvées dans les livres, les bouteilles, les fouilles ou chez les habitants.
- Sept fêtes dans l'année, course, chasse au trésor, jeux du centre de loisirs, bibliothèque, mairie.
- Îles rêvées par le port, île vitrine depuis l'écran titre pour tout voir sans toucher à sa partie.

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

- Multijoueur local : île privée jusqu'à 5 joueurs, en Wi-Fi ou partage de connexion (phase 6, en cours).
- Mode photo et liste d'amis du carnet (phases 6 et 7). iPhone, autres langues, jeu en ligne à distance (après la phase 7).

## Essais

| Essai | Ce qui est vérifié | Dernier résultat |
|---|---|---|
| Règles du jeu (`tests/unites.gd`) | Contenu, sauvegarde, dialogues, missions, villageois, commerce, musée, véhicules, terrain, potager, pêche, saisons, accès à chaque objet | Plus de 44 000 vérifications, 0 échec |
| Partie complète (`tests/parcours.gd`) | 53 étapes jouées avec de vrais événements tactiles, en quatre groupes, photos regardées une à une | 0 échec après corrections |
| Partie courte sur Android 14 virtuel (`tests/emulateur.sh`) | De la création à la reprise de la partie, activités comprises | Branche `ci-results` |
| L'APK à installer, sur Android 14 virtuel | Lancement, toucher, passage par l'accueil, retour dans le jeu | Branche `ci-results` |

Une image vide, une erreur graphique ou une erreur de script fait échouer l'essai.

## Bugs

| Problème | État |
|---|---|
| Aucun établi n'attendait le joueur : impossible de fabriquer le moindre outil sans atteindre un niveau élevé (présent dans la 0.4) | Corrigé dans la 0.5, y compris dans les parties déjà commencées |
| Cascade plate et eau sans courant, falaises étirées, bords visibles entre l'eau et la terre | Refait dans la 0.5 |
| Toutes les cartes de bâtiments et de ponts montraient une étoile à la place du lieu (présent dans la 0.4) | Corrigé dans la 0.5 |
| Bâtiments et meubles refusés loin du centre de l'île | Corrigé dans la 0.5 |
| La place proposée d'emblée pour un bâtiment pouvait être refusée d'un quart de mètre | Corrigé dans la 0.5 |
| Certains jours, trop peu de pierres ou de branches pour fabriquer un premier outil | Corrigé dans la 0.5 : chaque jour en donne assez |
| Peau visible à travers les vêtements, cheveux à travers les chapeaux | Corrigé dans la 0.5 |
| Une tente pouvait se poser sur des coquillages, alors impossibles à ramasser | Corrigé dans la 0.5 |
| « Pêcher » restait proposé dans une pièce quand on y entrait depuis le bord de l'eau | Corrigé dans la 0.5 |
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
- Île vitrine (20 bâtiments, 16 habitants dehors) : 278 000 triangles et 353 appels de dessin au plus, qualité économique.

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
- `scripts/systemes` : construction, météo, habitants, villageois (`residents.gd`), potager, pêche, insectes, fouilles, missions, courrier, commerce, musée, fêtes, voyages, véhicules, progrès, guide.
- `scripts/world` : île, bâtiments, objets posés, ramassage, déplacements, lumière, effets, pièces.
- `scripts/characters` : joueur, habitants, visages, animations.
- `scripts/ui` : écrans.
- `data` : contenu ; `tools/contenu` fabrique les textes, `tools/art` les modèles et les sons.

## Prochaines étapes

1. Phase 6 : « Multijoueur local », île privée jusqu'à 5 joueurs, sans compte ni serveur.
2. Phase 7 : finitions, mode photo, optimisation, sécurité, fiche de magasin.
3. Par le propriétaire : essai sur un vrai téléphone, compte Google Play, choix définitif du nom.
