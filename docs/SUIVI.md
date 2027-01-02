# World of Living Lands : suivi du projet

Document central du projet. Il est mis à jour à chaque version. Le dossier d'analyse complet (moteur, architecture, planning, coûts) est tenu à part, dans Claude. Le plan détaillé des phases est dans `docs/PLAN.md`.

Version : 0.27 (tout en une seule grande version : une île bien plus grande, les quatorze maisons de la grande ville, tout se déplace, caméra immobile, cuisine et skatepark refaits, audit complet du jeu). Avant elle, la 0.26 (jeux à plusieurs de la grande ville : 1, 2, 3, soleil, quiz, concours de pêche, parade, labyrinthe du jour et marché des joueurs). Avant elle, la 0.25 (les demandes du 31 décembre : vingt-six idées choisies par le propriétaire, deux îles à donjon, île agrandie, rangement de l'île, aquarium, tout à deux et en direct, quêtes qui guident, histoires entre habitants, joueur automatique ; détail plus bas). Avant elle, la 0.24 (les demandes du 30 décembre au soir : Circuit Étincelle et ses trois courses, monter à deux, garage, rejoindre l'île d'un ami, classement mondial, tenues de légende refaites, lunettes et boucles d'oreilles, homme et femme séparés). Avant elle, la 0.23 (toutes les demandes du 30 décembre : abysses et temple englouti, homme ou femme, caméra des grands bâtiments, parcours dégagés et croix partout, boutiques fermées, Maison des marchands, Île terminée contrôlée à chaque version). Depuis la 0.21 : 0.22 (toutes les demandes du 29 décembre en une seule version : audit, Galerie des Merveilles, marché, aéroport, défis de la ville, îlot aux énigmes, trois qualités, trois langues ; détail plus bas). Depuis la 0.20 : 0.21 (petit bateau, pêche au large, cinq îlots ; logo du propriétaire ; annonces des jeux de la ville). Depuis la 0.20 : récré, cache-cache et jeux d'équipe. Depuis la 0.19 : groupe de musique, petits métiers, objets des nuages plus gros. Depuis la 0.18 : gare des nuages, cœurs de vie plus gros. Depuis la 0.17 : tout en temps réel, bords du Monde des Nuages gardés. Depuis la 0.16 : Monde des Nuages et fin de l'histoire. Depuis la 0.15 : faim et soif, panneau des événements, course de rollers, lumière de minuit, plus de rond transparent. Depuis la 0.14.1 : nouveau nom World of Living Lands, distance de caméra fixe, falaises et rives rabotées. Depuis la 0.14 : (décor de Noël, d'Halloween et de Pâques à la vraie date, partie privée qui reste allumée, terrain refait, 27 coiffures). Depuis la 0.13 : carnet à dessin au niveau 7, Grotte des échos au niveau 12. Depuis la 0.12 : compagnons au niveau 3, ferme aux niveaux 6, 8 et 11. Les îles à ressources restent au niveau 10, la grande ville au niveau 15 ; rencontres par internet depuis la 0.11.

## Avancement

| Phase | État |
|---|---|
| 1. Conception | Terminée |
| 2. Premier prototype | Terminée (0.1) |
| 3. Construction | Terminée (0.3) |
| 4. Vie et activités | Terminée (0.4) |
| 5. Progression | Terminée (0.5) |
| 6. Multijoueur local | Terminée (0.6) |
| 7. Finalisation | Terminée côté jeu (0.7, complétée jusqu'à la 0.16). Restent les essais sur de vrais téléphones et la mise en vente, qui demandent le propriétaire |

Le propriétaire joue sur son téléphone Android (captures des 22, 26 et 28 décembre). Mes propres essais se font sur ordinateur et sur un Android 14 virtuel : la fluidité n'a jamais été mesurée sur un vrai téléphone.

## Fonctionnalités terminées

Chaque ligne est jouée par le parcours automatique (`tests/parcours.gd`), avec de vrais événements tactiles, ou vérifiée par `tests/unites.gd`.

**Personnage**
- Création : 10 peaux, 8 formes d'yeux, 10 couleurs d'yeux, sourcils, bouches, joues, 27 coiffures dessinées mèche par mèche (`tools/art/coiffures.py`), 12 couleurs de cheveux, prénom.
- 29 vêtements et accessoires, plusieurs couleurs chacun ; 6 tenues enregistrables ; tirage au hasard.
- Marche, course, saut, assise, six gestes, expressions du visage, clignement des yeux.

**Lancement**
- Les modèles s'ouvrent sur les autres cœurs, puis l'île se construit par petits morceaux (`scripts/core/souffle.gd`) : l'écran de chargement reste animé. L'île de l'accueil est celle de la partie : « Solo » n'a rien à reconstruire. Mesure : `tests/demarrage.tscn`.

**Commandes**
- Joystick flottant ; toucher un objet ou un villageois agit, toucher le sol ne fait plus marcher (réglage « Commandes » pour qui préfère) ; mode gaucher.
- Caméra : tourner, incliner ; vitesse et inversion réglables. La distance est toujours la même en promenade et dans chaque pièce ; le zoom à deux doigts ne sert qu'en construction et en photo (demande du 28 décembre).
- Bouton d'action qui change selon ce qui est proche, actions secondaires au-dessus ; bouton retour d'Android.

**Île**
- Île de 16 790 m² de terre depuis la 0.27 (une prairie, un lac et un bois derrière la falaise) ; elle en avait 5 500 dans la 0.4, puis 8 340, puis 9 950 depuis la 0.25 (deux plaines de plus au nord) : deux plaines à l'est et à l'ouest pour les magasins et les maisons. Les parties commencées avant reçoivent les nouvelles plaines sans rien perdre.
- Relief, plages, rivière qui coule de marche en marche, cascade, bassin, falaises, mare, pont, ponton, belvédère, camp.
- Tout suit le téléphone (`scripts/core/clock.gd`) : heure, date, saison. Aucun autre temps, aucun réglage. Le jour commence à 5 h ; la date affichée change à minuit. Sept temps (soleil, nuages, pluie, orage, brouillard, vent, neige) avec leurs sons, qui changent au plus toutes les deux heures.
- Le tour : toutes les trente minutes, à l'heure pile et à la demie, l'île se renouvelle (arbres, rochers, buissons, potager, ferme, grotte, nuages, rayons des magasins, services demandés, train). Au retour d'une absence, on rattrape au plus huit tours, sans annonces. Dormir offre un tour tout de suite ; l'heure ne bouge pas.
- Ce qui suit le vrai jour : vitrines, idées du jour et de la semaine, cadeaux (un par personne), fêtes, visiteurs, lumière de minuit, étoiles d'or de la ville.
- Rien ne devient transparent : quand on passe derrière une maison ou un arbre, on est derrière (demande du 28 décembre). La caméra se redresse pour passer au-dessus des toits.

**Construction (phase 3)**
- Mode construction : catalogue, aperçu vert ou rouge avec la raison du refus, rotation, couleurs, déplacer, ranger, annuler 20 fois.
- « Modeler l'île » : falaises à deux étages, rivières, cascades et mares, rampes, sols et chemins en cinq styles, collines, rochers, ponts. Tout s'ouvre dès le début, sans gros niveau à atteindre.
- On déplace ce que l'on a posé soi-même, sa maison, celles des villageois, les ponts et tout le mobilier du village (lampes, bancs, camp d'Aubin, boîte aux lettres). Les boutiques sont fixes (`Chantier.movable`). Rien n'empêche de poser un objet, sauf un autre objet, une porte ou l'eau.
- Rues (`scripts/systemes/voirie.gd`, plan dessiné par `tools/dev/batir_village.gd`) : on va de la place à la porte de chaque bâtiment sans quitter un chemin ou un pont. L'allée d'une maison se trace, suit la maison et s'efface toute seule. Les parties d'avant la 0.9.1 choisissent : ranger le village, ou seulement relier les portes (`Village.ranger`, `Village.relier`).
- 31 bâtiments sur l'île, tous coiffés d'un chapeau : la maison du joueur, 13 lieux publics, le magasin de véhicules, le Grand Port et 15 maisons de villageois.
- Maison qui s'agrandit : 7 pièces, papiers peints, sols, meubles libres. Meubles en 9 styles. 339 objets à poser, dehors, dans les pièces ou au mur.
- Établi, cuisine, recettes, matériaux, outils, réserve. Onglets Jeux, Murs et tapis.

**Habitants (phase 4)**
- Dix habitants, dix espèces, dix caractères. Depuis la 0.8.1, tous les magasins sont bâtis et ouverts dès le premier matin (`scripts/systemes/village.gd`), avec leur nom écrit dessus (`scripts/world/enseigne.gd`), et chacun tient son lieu aux heures affichées.
- Vie autonome : journée découpée, déplacements, repas, sommeil, activités selon le temps, bavardages entre eux, réactions aux gestes du joueur.
- Dialogues propres à chacun, selon l'heure, la saison, le temps, l'amitié et les anniversaires. Une activité s'affiche en bulle au-dessus de la tête.
- 20 histoires à suivre et des services du jour, sans date limite.

**Villageois (phase 5)**
- Dix villageois possibles, cinq places. Chaque mercredi et chaque samedi, un visiteur plante sa tente jusqu'au suivant : on lui parle, on lui rend un service, puis on décide s'il reste. S'il reste, on demande sa maison à la mairie et on choisit l'endroit ; il emménage quand les travaux sont finis.
- Un villageois peut repartir si le joueur le lui demande ; un autre pourra venir à sa place. Chacun a ses heures, ses habitudes, ses paroles et ses histoires.

**Véhicules (phase 5)**
- Un magasin de véhicules tenu par Ventôse : skateboard, rollers, trottinette, vélo, six couleurs chacun. Ils vont plus vite que la course, s'arrêtent en roue libre et sonnent. On descend tout seul pour cueillir, construire ou entrer.

**Quêtes, besoins et travaux (0.8.1)**
- Page Quêtes : à faire maintenant, chapitres, magasins ; rappel à l'écran ; « Voir sur la carte » (`scripts/systemes/quetes.gd`, `guide.gd`).
- Partout où l'on fabrique, construit ou achète : ce que l'on a, ce qu'il manque et où le trouver (`scripts/systemes/besoins.gd`).
- Travaux en temps réel, même jeu fermé, avec compte à rebours au-dessus du chantier ; on peut finir contre des piécettes du jeu, jamais contre de l'argent (`scripts/systemes/ouvrages.gd`).

**La grande ville (0.10)**
- Deux ports : le premier (Nérée, barque) mène aux trois îles à ressources dès le niveau 10, sa maison est sur pilotis contre le ponton ; le Grand Port, à l'ouest de la plage, a un grand quai et un paquebot de 24 m qui va à Belle-Étoile, dès le niveau 15, autant de fois que l'on veut. Qui y est déjà allé garde le passage (`scripts/world/places.gd`, `scripts/systemes/ville.gd`). Les parties commencées avant les reçoivent au premier lancement : ce qui gênait revient dans la réserve, une lettre d'Aubin l'explique (`Village.harbours`).
- Belle-Étoile : 30 bâtiments à chapeau, rues, place, esplanade, quai. Huit lieux où entrer : Aux Mille Tiroirs (meubles), Maison Paillette (18 vêtements que l'on ne trouve que là), Les Mèches Folles (coiffures), La Casserole d'Étoiles, Chez Octave (musique et jouets), La Verrière (fleurs), Le Palais des Jeux, La Maison des Voisins.
- 22 citadins, chacun avec un caractère, des horaires, des goûts et des amis (`scripts/systemes/citadins.gd`) : ils choisissent quoi faire selon l'heure, le temps et leurs envies, font des courses, mangent, se rendent visite, se parlent (40 conversations de la ville). Six d'entre eux peuvent venir habiter sur l'île. Les amis de la ville envoient des lettres.
- Plaisirs (`scripts/systemes/plaisirs.gd`) : fête chaque soir de 20 h à 1 h avec musique, danse et feux d'artifice, grande roue, tour, huit étoiles d'or par jour, quatre petits jeux gratuits au Palais, petites annonces.
- La ville à plusieurs (`scripts/net/assemblee.gd`) : ceux qui prennent le paquebot sur le même Wi-Fi arrivent dans la même ville, sans code. Celui qui est là le premier la fait vivre ; s'il part, un autre prend la suite. Phrases toutes faites seulement, cadeaux et échanges confirmés, « ne plus voir ce joueur », interrupteur dans Famille. En ville, un téléphone n'écoute des autres que ce qui montre les gens (`Partage.TOWN_HEARS`) : ni la partie, ni l'île, ni l'heure ne passent par là. Un habitant ne dit que des phrases du jeu (`Causettes.known`), un échange ne sort rien du sac sans avoir été validé, une rafale de cadeaux est ignorée (essai `intrus` : un jeu trafiqué des deux côtés).

**Compagnons et ferme (0.12)**
- Compagnons (`scripts/systemes/compagnons.gd`, `scripts/characters/compagnon.gd`) : adoptés chez Brume dès le niveau 3, cinq au plus (niveaux 3, 9, 13, 19, 24 ; le premier est offert, les suivants demandent un don de 1 200 à 10 000 piécettes). Nom filtré, 14 pelages, 8 ventres, 10 colliers. Il marche dans nos pas, saute les rivières, s'assoit, s'endort ; câlins, balle, repas et flair (une à trois trouvailles par jour selon l'amitié, qui ne baisse jamais). Les autres vivent au salon et dorment dans leurs paniers.
- Ferme (`scripts/systemes/ferme.gd`, `scripts/characters/bestiole.gd`) : poules (niveau 6), moutons (8), abeilles (11). Bâtiments à poser : petit et grand poulailler, bergerie, ruche et ruche à étages. Une bête nourrie donne chaque jour ou tous les deux jours ; oubliée, elle donne moins, jamais rien de pire. Les fleurs autour d'une ruche font le miel. Une poule qui nous aime couve un œuf. Limites : 12 poules, 6 moutons, 4 essaims par île.
- Modèles (`tools/art/compagnons.py`, `ferme.py`) avec un squelette léger animé par le code (`scripts/characters/bete.gd`), contenu dans `tools/contenu/betes.py`, neuf succès, sept sortes de quêtes de niveau, quatre chapitres.
- À plusieurs : l'allure du compagnon voyage avec celle du joueur (quatre nombres, jamais son nom) ; les bêtes appartiennent à l'île (`Jeu.monde.betes`). L'hôte vérifie chaque changement (`Ferme.fair`) : nourrir et câliner avec le droit de ramasser, récolter et accueillir avec celui de construire. Un bâtiment habité ne se range pas.
- Les surprises promises par la poste aux niveaux 13, 14, 16 à 20 et 22 manquaient : elles arrivent, y compris à ceux qui les attendaient (`Progres._catch_up`).

**Grotte des échos (0.13)**
- Entrée au pied de la falaise du nord (`Village.PLACES.grotte`, `Village.cave` pour les parties déjà commencées), niveau 12. Cinq salles et trois cachettes (`scripts/world/grotte.gd`, `scripts/world/grotte_walk.gd`, `scripts/systemes/cavernes.gd`) : vestibule, galerie des champignons, lac miroir, salle des cristaux, nid. Au-delà du vestibule, il faut la lampe d'explorateur, dont la recette s'apprend au premier essai.
- Énigmes : éboulis et paroi fendue à la pioche, chanson de quatre notes à rejouer sur cinq cloches (puis une nouvelle chaque jour), trois prismes à tourner pour éclairer la porte de lune, raccourci qui ne s'ouvre que de l'intérieur, trois coffres qui rendent les morceaux de la fresque, œuf à réchauffer dont sort un dragonnet, à nommer soi-même.
- Récoltes, à chaque tour : 23 cristaux (deux coups chacun), 27 champilunes, une seule larme de lune. Elles servent à quatre plats et douze objets ; quatre autres objets ne se trouvent que là.
- La roche affichée et la carte des obstacles viennent du même calcul (`tools/art/grotte.py`) : on ne traverse pas ce que l'on voit, et tout ce qui se cueille est à portée (essai `t_grotte`).
- À plusieurs : passages et coffres appartiennent à l'île (`Jeu.monde.grotte`), l'œuf et le plan à chaque joueur. L'hôte vérifie la salle, la distance et le droit de ramasser (`Cavernes.fair`, `Cavernes.beside`).

**Carnet à dessin (0.13)**
- `scripts/core/motifs.gd`, `scripts/ui/toile.gd`, `dessin_panel.gd`, `dessins_panel.gd` : 16 cases sur 16, quinze palettes de quinze couleurs, douze modèles, de 4 à 16 pages selon le niveau. Un dessin tient en 257 lettres, vérifiées une à une à l'arrivée.
- Il se porte (au milieu ou partout), se pose sur un tapis, un tableau, un drapeau ou un chevalet (champ « dessin » de `data/meubles.json`), et se répète sur les murs d'une pièce. De près, les cases se fondent en formes nettes (`shaders/dessin.gdshaderinc`) ; de loin, une image ordinaire, pour ne pas scintiller.
- À plusieurs : visible sur une île, si le réglage Famille « Dessins des amis » le permet. En ville, un dessin ne part pas du téléphone et n'est pas accepté s'il en arrive un.

**Se retrouver par internet (0.11, `scripts/net/relais.gd`, dossier `serveur`)**
- Un petit serveur sans mémoire met jusqu'à douze joueurs dans la même ville et passe leurs messages. Le premier arrivé anime la ville, comme sur un Wi-Fi ; s'il s'en va, un autre prend la suite. Chaque version du jeu a ses villes.
- Le Wi-Fi passe d'abord : la famille avant les inconnus. Sans réponse du serveur, la ville vit sur le Wi-Fi et l'on réessaie de moins en moins souvent.
- Fermé au départ, ouvert par un adulte dans Famille (code famille possible). Un inconnu reçoit un signe calculé, jamais le numéro du téléphone, et seul celui qui anime la ville peut raccrocher avec quelqu'un.
- Cinq états par seconde au plus, un par seconde quand rien ne bouge ; chaque état porte l'heure de son départ (`scripts/net/cadence.gd`) : on voit les autres marcher sans à-coups, même sur un réseau mobile capricieux.
- À chaque fabrication, GitHub essaie le vrai serveur (`serveur/essai/essai.mjs`), puis un Android virtuel et un ordinateur s'y retrouvent dans une ville à part (scène `rencontre` de `tests/duo.gd`). Un serveur fermé ou absent n'empêche pas une nouvelle version : le jeu se passe de lui.

**Progression (phase 5)**
- Niveaux sans maximum : la courbe s'allonge (niveau 10 à 1 614 éclats, 20 à 7 286, 30 à 18 429), tout est débloqué au niveau 30, puis viennent des titres et des trophées (40, 50, 60, 80, 100). Une partie commencée avant garde son niveau et sa progression (`Jeu.lengthen`).
- Trois quêtes de niveau à la fois, de 43 sortes, qui grandissent avec le joueur : chacune vaut 17 % du niveau en cours (`Progres.trials`). Une quête finie laisse sa place à une autre, sans date limite. Missions, succès, idées du jour et fêtes comptent aussi en part du niveau.
- 70 succès, petites idées du jour et de la semaine toujours facultatives, profil avec titres et badges, 22 chapitres de découverte (88 étapes). Une étape qui attend un niveau laisse passer les suivantes et annonce ce niveau (`Guide.CLES`). Une étape du soir laisse passer les autres tant qu'il est trop tôt (`Guide.hours_of`).
- Boutique, maison de couture (127 vêtements et accessoires, achat et revente), jardinerie, café, atelier, magasin de véhicules : vitrine qui change chaque jour, rayons remplis à chaque tour, prix fixes et affichés. La nuit, on sonne et le marchand ouvre (`main._ring`).
- Musée à visiter : 39 poissons, 40 insectes, 12 fossiles. Neuf trophées (bronze, argent, or) et un grand trophée à poser chez soi.
- 368 recettes, dont 30 secrètes de raretés différentes, trouvées dans les livres, les bouteilles, les fouilles ou chez les habitants.
- Sept fêtes dans l'année, course, chasse au trésor, jeux du centre de loisirs, bibliothèque, mairie.
- Îles rêvées par le port. L'île terminée, visible du seul créateur du jeu (code personnel), pour tout voir sans toucher à sa partie.

**Multijoueur local (phase 6)**
- Bouton « Multijoueur local » dans le menu et dans le jeu. Un joueur ouvre son île, les autres la trouvent toute seule et tapent un code à quatre chiffres. Cinq joueurs au plus, hôte compris. Ni compte, ni serveur, ni internet : même Wi-Fi, ou partage de connexion d'un des téléphones.
- Le solo et le multijoueur ont chacun leurs sauvegardes (`partie.json` pour le solo, `partie_commune.json` pour l'aventure à plusieurs, `partie_creatif.json` pour l'île créative, `partie_invite.json` et `partie_invite_creatif.json` pour les affaires de l'invité). Un ami sans partie crée d'abord son personnage.
- L'avancée (niveau, outils, quêtes, succès, rencontres, collections) appartient à l'île (`scripts/net/avancee.gd`) : l'invité la reçoit en arrivant, l'hôte vérifie et retient ce que chacun réussit.
- Île créative (`scripts/systemes/creatif.gd`) : vide au départ, tout débloqué, rien à payer ; les invités peuvent aussi y poser les bâtiments.
- Vie des villageois : envies, amitiés et souvenirs (`scripts/characters/esprit.gd`), conversations (`scripts/systemes/causettes.gd`, textes dans `tools/contenu/causettes.py`), visites, courses, véhicules. Tout se calcule sur le téléphone, sans service extérieur.
- Tout le monde voit la même île : personnages, tenues, gestes, véhicules, habitants, heure, saison, temps, trouvailles, constructions, potager, meubles, fêtes, musée. Une trouvaille n'est ramassée qu'une fois.
- L'hôte choisit ce que chacun peut faire : se promener, ramasser, ou construire avec la réserve de l'île. Il peut raccompagner ou bloquer un joueur. Le choix est retenu pour la fois suivante.
- Phrases toutes faites, messages écrits filtrés (que l'on peut masquer), cadeaux, échanges en deux temps : un objet n'est jamais perdu ni doublé, même si la liaison se coupe.
- Jouer ensemble : course à pied, course sur roues, chasse aux étoiles, concours de décoration avec une malle d'objets prêtés et des notes. Classement à la fin.
- Coupure : le jeu retrouve l'île tout seul pendant vingt secondes, puis ramène l'ami chez lui. Chacun garde son sac, ses piécettes et sa partie.

**Finitions (phase 7)**
- Mode photo : 14 poses et gestes, 10 expressions, 8 filtres, 5 cadres, caméra libre. Album de 80 photos, copie vers le téléphone à l'endroit choisi.
- 15 musiques originales : une par moment du jour, par saison, sous la pluie, dans les magasins, au musée, au café, pendant les fêtes, les courses et sur les îles rêvées. Gramophone et radio pour choisir l'air.
- « Abattre l'arbre » : quand un arbre a donné toutes ses bûches, on peut le faire tomber. Il laisse des bûches, une pousse à replanter et une souche où s'asseoir.
- Réglages, Famille : multijoueur et messages écrits à fermer, avec un code à quatre chiffres.
- Réglages, Partie : copier sa partie dans un fichier et la reprendre, sur le même téléphone ou un autre.
- Réglages, Infos : aide, rapport technique à coller dans un message, vie privée, mentions légales et licences.
- Lumière revue : le sable, la neige et les toits clairs ne virent plus au blanc en plein soleil ; même éclairage avec ou sans ombres ; matins et soirs plus lumineux.
- La caméra passe au-dessus des falaises qui cacheraient le personnage ; un arbre collé à la caméra s'efface d'un bloc. Meubles, tentes et poteaux de pièce laissent voir à travers eux.
- Petit téléphone : le jeu s'allège tout seul, cran par cran (qualité, puis 30 images par seconde régulières, puis ombres simplifiées), sans jamais toucher à ce que le joueur a choisi. Sans ombres portées, chaque chose garde une ombre douce à son pied.
- Hiver : du givre à la place de la mousse sur les falaises, une neige qui garde du relief en plein soleil.
- Paquet AAB pour Google Play, fiche, images et politique de confidentialité prêts (`docs/PUBLICATION.md`).

**Demandes du 23 décembre (0.8)**
- 106 nouveaux objets (`tools/art/nouveautes.py`) : plage, jeux, jardin, rue, salon, cuisine, bain, musique, tapis, murs. Trampoline où l'on rebondit, borne d'arcade et flipper où l'on joue, lits superposés, piscine, bain nordique, tourniquet et bascule où l'on s'assoit, pièces qui tournent (phare, ventilateur, boule à facettes).
- Arbres : on voit tout ce qu'ils portent (fruits, pommes de pin, branches, étoile la nuit) et le bouton « Secouer » l'annonce. Ce qui tombe est exactement ce que l'on voyait, seul ou à plusieurs.
- Trous : terre grattée là où l'on peut creuser, vrai trou dans le sol avec son tas de terre jusqu'au lendemain, que l'on peut reboucher ; ils se voient aussi chez les amis.
- Pièces : la caméra s'approche en entrant et reste près du personnage, dans la maison, les magasins et chez les habitants.
- Mises à jour : l'écran titre annonce une nouvelle version ; mise en ligne automatique si le propriétaire le choisit (`docs/MISES_A_JOUR.md`).

**Activités (phase 4)**
- Potager (`scripts/systemes/potager.gd`, modèles dans `tools/art/jardin.py`) : neuf sortes de parcelles à poser, 21 cultures selon les saisons, arrosage, herbes folles, carnet de suivi, table du jardinier et 16 produits ou plats ; fleurs qui se croisent la nuit. Rien ne meurt.
- Vitrines : tout le catalogue défile, jamais deux jours de suite le même article (`Commerce.deck`).
- Pêche : mer, rivière, lac ; ombres, touche, combat ; mode simplifié pour qui le souhaite.
- Insectes au filet, fouilles à la pelle (étoiles dans la terre), minerais à la pioche.
- Courrier : boîte aux lettres, cadeaux joints, réponse par phrases choisies.

**Demandes du 25 au 28 décembre (0.14)**
- Décor de fête à la vraie date (`scripts/systemes/decorations.gd`) : Noël du 25 au 31 décembre, Halloween du 25 au 31 octobre, Pâques toute la semaine, sur l'île, en ville et dans les parties privées. Il s'ajoute par-dessus et s'en va tout seul : aucun objet du joueur ne bouge.
- Partie privée (`scripts/net/porte.gd`, `salon.gd`, `nuit.gd`, `ordres.gd`) : elle n'appartient à aucun téléphone. On cherche qui l'anime (Wi-Fi, puis internet) ; si personne, on l'anime soi-même avec la copie la plus récente. Quand l'animateur part, un autre prend la suite. Le petit serveur garde la dernière copie, sous un nom calculé à partir du code. L'invité fait tout ce que fait le créateur ; on dort ensemble ; chacun peut partir en ville ou sur une île et revenir.
- Grande ville : une seule ville pour tout le monde, une deuxième au-delà de douze joueurs.
- Terrain refait (`scripts/world/relief.gd`, `terrain.gd`, `eau_douce.gd`) : tracé lissé des falaises, murs d'un seul tenant, rives régulières, cascades qui suivent la pente ; le dessin se calcule sur un autre cœur pendant que l'on modèle. Les falaises faites avant sont redressées une fois, au premier lancement, puis rabotées (`scripts/world/rabot.gd`, 0.14.1) : chaque sol fait au moins un mètre de large.
- Nom d'un villageois quand on s'approche ; seize insectes de plus ; commerçants qui restent dans leur magasin ; pastille rouge devant l'icône ; logo du courrier attaché à la boîte.

**Faim, événements, rollers et lumière de minuit (0.15)**
- Faim et soif (`scripts/core/ventre.gd`, `repas.gd`) : une barre vide fait marcher moins vite, rien d'autre ; on peut les couper dans les réglages.
- Panneau des événements (`affiche.gd`), Piste Étincelle (`rollers.gd`, `scripts/world/piste_etincelle.gd`), lumière de minuit et grande cage (`minuit.gd`, `nuee.gd`).
- Rien ne devient transparent devant le joueur : `CameraRig` connaît le volume des bâtiments (`data/volumes.json`, `tools/art/volumes.py`) et passe au-dessus des toits.

**Monde des Nuages et fin de l'histoire (0.16)**
- Le pays : `tools/art/nuages.py` (plan et sol), `nuages_decor.py`, `scripts/world/ciel_decor.gd` ; la carte : `carte_nuages.py`. L'îlot oublié n'y figure qu'une fois trouvé.
- Règles : `scripts/systemes/nuages.gd`. Ce qui est réussi pour de bon (soleils, offrande) est dans les compteurs de la partie, donc partagé entre amis ; la récolte du jour est à chacun.
- Personnages : `scripts/systemes/celestes.gd`, `data/ciel.json`. Quatre êtres rares, cinq conditions chacun, sans hasard ni achat.
- Boutique : `Commerce.SHOPS.etoffes`, seize vêtements marqués `nuee`. Rien de tout cela n'apparaît dans les autres magasins.
- Chapitres 26 à 32 (`Guide.CHAPITRES`) : cinq là-haut, deux de retour sur l'île. La graine grandit la nuit (`Nuages._grow`).
- Dernière fête : `scripts/systemes/finale.gd`, `scripts/ui/generique.gd`. Les marchands n'y sortent de leur magasin que le temps de cette scène. On peut la passer, et la revoir.
- Nuage à chevaucher : cinquième véhicule, marqué `exclu` ; il survole l'eau (`Player.hovers`).
- Entre amis, on s'y voit depuis la 0.18 (`scripts/net/rencontre.gd`).

**Groupe de musique et petits métiers à Belle-Étoile (0.19)**
- Groupe de musique (`scripts/systemes/groupe.gd`, `concert.gd`, `scripts/characters/musicien.gd`, `scripts/ui/groupe_ui.gd`, `scene_panel.gd`, `concert_panel.gd`), niveau 16 : cinq instruments, trois morceaux écrits pour le jeu (`tools/art/groupe_musique.py`, une piste par instrument), trois difficultés, de zéro à trois étoiles. Les habitants tiennent les instruments libres. Quatre cadeaux selon les étoiles gagnées en tout, un cinquième au bout du chapitre.
- À plusieurs, sans message de plus : trois bits de l'état de chaque joueur disent qui attend, qui est prêt et quel morceau se joue (`Groupe.code`). Chaque téléphone joue sa propre musique ; écart de départ mesuré entre deux copies du jeu : 0,36 s.
- Petits métiers (`scripts/systemes/metiers.gd`), niveau 17 : service (`service.gd`, `scripts/ui/service_ui.gd`), bouquets (`scripts/ui/bouquets_panel.gd`), tournée à vélo (`tournee.gd`). Trois rangs chacun ; le suivant s'ouvre avec deux étoiles. Payés en entier un nombre de fois limité par jour, jamais d'argent réel.
- Monde des Nuages : ce qui se ramasse est agrandi (`Pickups._ground_size`), posé dans un cercle de lumière (`Pickups.ring`) et tourne doucement.

**La récré : cache-cache et jeux d'équipe (0.20)**
- Kiosque (`scripts/systemes/recre.gd`, `scripts/ui/recre_panel.gd`, `attente_recre.gd`), niveau 15 : quatre jeux, trois difficultés, 36 étoiles, quatre cadeaux et un cinquième au bout du chapitre. Payé en entier cinq fois par jour. Seuls des habitants sans magasin y jouent.
- Un socle commun (`scripts/recre/partie_recre.gd`, `copain.gd`) : temps, personnages menés par la partie, affichage. Cache-cache (`cache_cache.gd`) dans le parc, au nord des maisons ; bataille des couleurs (`couleurs.gd`, `shaders/peinture.gdshader`) et fanions (`fanions.gd`) sur la place, autour de la fontaine (`jeu_equipe.gd`).
- À plusieurs : celui qui ouvre la partie la mène (habitants, points, temps) ; celui qui anime la ville passe les messages en les signant du vrai numéro de leur auteur, avec une taille et un débit bornés (`Partage._recess_pass`). Une annonce est remise au propre avant d'être jouée (`Recre.checked`, essai `t_recre`).
- Pendant une partie, seules les actions du jeu répondent (`Interactions.only`), et l'écran ne garde que l'utile (`Hud.set_bare`).
- Équilibre mesuré avec un joueur modèle moyen, quatre parties par difficulté : couleurs et fanions se gagnent presque toujours en facile, une fois sur deux en normal, rarement en difficile. Se cacher, en facile : trois parties tenues jusqu'au bout sur six, les autres perdues entre 18 et 57 s. Le chercheur a été adouci ensuite en normal et en difficile : à remesurer.

**Le petit bateau (0.21)**
- `scripts/systemes/navigation.gd`, `scripts/world/large.gd`, modèles et carte dans `tools/art/mer.py`, contenu dans `data/mer.json`. Niveau 14, chez Nérée : 6 000 piécettes, 40 bûches, 20 fibres, 8 minerais, six couleurs. Il attend au bout du ponton, ou là où on l'a laissé ; Nérée le ramène si l'on s'en éloigne.
- On barre avec le joystick. La mer va jusqu'à 104 m à l'est et à l'ouest, 94 m au nord et au sud ; au-delà, une phrase et l'on glisse le long du bord. Ni naufrage, ni panne. À bord, seules « Débarquer », « Pêcher » et les amis répondent (`Interactions.only`). Une partie enregistrée en mer reprend au ponton.
- Cinq îlots, à l'écart de l'île : palmiers, phare à rallumer avec six verres polis (on monte en haut), Mamie Écaille, épave et son coffre du jour, macareux qui échangent des plumes contre un poisson. Rien d'autre que ces trouvailles ne s'y pose : ni fouille, ni lumière de minuit, ni plongée.
- Huit bouées pour le tour de l'île, chacune une note ; trois bouteilles à chaque demi-heure ; dauphins. Carnet de bord (`scripts/ui/bateau_panel.gd`) et carte de la mer (`CartePanel.show_sea`).
- Pêche au large : huit poissons (`tools/art/faune.py`), debout dans le bateau. Le combat avec les gros poissons a été raccourci pour tous : environ 20 s pour un joueur moyen, au lieu de plus de 90 s parfois.
- Chapitre « Prendre le large », huit succès, quatre sortes de quêtes de niveau, douze objets.
- À plusieurs : le bateau acheté est à toute l'île, chacun a le sien au ponton ; le phare rallumé et les îlots trouvés comptent pour tous (scène `mer` de `tests/duo.gd`).

**Logo (0.21)**
- Image donnée par le propriétaire le 29 décembre, gardée dans `tools/art/source/logo_proprietaire.png`. `tools/art/logo.py` enlève le noir autour, redresse le cadre, efface une tache, puis fabrique tout : icône Android (rond, carré arrondi ou autre forme selon le téléphone, et version d'une seule couleur), iPhone, page web, magasin, accueil, chargement, générique.

**Cahier des charges du 29 décembre, étape 1 : l'audit (0.22)**

- `tests/audit.gd` : `quoi=boutons` touche deux fois chaque bouton de chaque fenêtre (320), `quoi=actions` essaie chaque chose de chaque lieu (407 sur l'île, dans ses pièces et en ville), `quoi=duree` répète voyages, pièces et fenêtres en surveillant la mémoire.
- Trouvé et corrigé : double achat du compagnon (vitre pendant l'ouverture et la fermeture des fenêtres, `Panneau._glaze`, et toucher en écho, `Bouton._echo`) ; objets impossibles à ramasser près d'un panneau (`Interactions.POSES`) ; retour d'Android devant la garde-robe ; animation du train sur un train déjà parti ; habitants d'une ancienne partie ; meubles gardés en mémoire (`Lots._untie`, 424 objets par tour des pièces, puis 6) ; lampe et registre cachés par un autre bouton (`Main._beside`).

**Cabane des visiteurs (0.22)**

- `visiteurs.gd` : la cabane (`bat_cabane.glb`), posée une fois pour toutes au plus près de `PLACE` et gardée dans `Jeu.monde.cabane` ; la barque suit une courbe du large à la plage en 15 secondes, le visiteur assis dedans, puis il marche jusqu'à la cabane. Une petite scène la montre si le joueur a les mains libres.

**Les trois géants (0.22)**

- Modèles : `tools/art/geants.py` (vraie taille, vus de dessus) ; matière `geant.gdshader`, dessinée après la mer. Règles dans `peche.gd` : `giant_now()` (une demi-heure sur sept, jamais plus de quatre en mer sans en voir, d'abord ceux que l'on n'a jamais vus, toujours un sur l'île terminée), trois essais, combat deux fois plus long.

**Galerie des Merveilles et paiements (0.22)** : voir `docs/GALERIE.md`

- Un bâtiment à part, juste après le pont, tenu par Opaline (`merveilles.gd`, `lieu_galerie.gd`, `etalage.gd`, `galerie_panel.gd`). 57 articles en cinq rayons (`data/galerie.json`) : pièces, vêtements, compagnons, meubles, objets spéciaux. Tout se regarde et s'essaie gratuitement ; rien ne rend plus fort.
- Chaque achat est vérifié par le petit serveur auprès de Google (`serveur/src/galerie.js`), qui signe un reçu (RSA-SHA256) ; le jeu n'ouvre un article qu'avec un reçu signé par la clé inscrite dans `data/serveur.json`. Un achat ne se verse qu'une fois, se retrouve sur un autre téléphone, et le prix vient de Google.
- **La caisse est fermée** tant que cette clé est vide : le bouton dit « Bientôt ». Il faut un compte Google Play au nom d'un adulte ; les étapes sont dans `docs/GALERIE.md`.
- Famille (`reglages.gd`) : fermer les achats, code à chaque fois, plafond par mois.

**Vie du village (0.22)** : `scripts/systemes/marchands.gd`

- Mercredi, samedi et dimanche, de 8 h à midi, chaque marchand sort son étal devant sa boutique. À la fermeture il rentre à la Maison des marchands (Pension des Chapeaux avant la 0.23), à pied, et revient ouvrir.
- Or dans les rochers, plus rare ; six outils dorés inusables ; les outils classiques s'usent (`Jeu.DUREE`, `Jeu.wear`), préviennent, puis se refont à l'établi. Une partie ancienne garde ses outils, neufs.
- Musée agrandi : galerie des poissons et serre aux insectes (`salle_musee.gd`), un emplacement par espèce.
- En solo, on reprend dans sa maison (`Main._wake_up`), puis on sort.
- « Modeler l'île » refait (`formes.gd`) : douze formes toutes prêtes, image de ce qui va être fait, annuler.

**Sur l'eau et dans les airs (0.22)**

- Îlot aux Énigmes (`enigmes.gd`, `regate.gd`, `symbole_panel.gd`), niveau 14 : course, question, symbole caché ; coffre chaque semaine.
- Bateau : il reste là où l'on descend, on le siffle ; les poissons restent autour ; on pêche à bord.
- Aéroport (`vol.gd`, `mission_vol.gd`, `lieu_aeroport.gd`), niveau 20, à poser sur l'eau : trois jeux, avion et hélicoptère à acheter, trois personnages.
- Bateau de marchandises (`cargo.gd`), niveau 25, de 8 h à 10 h, à moitié prix. Un plat n'y perd qu'un cinquième : à moitié prix, on s'enrichirait à le revendre.

**Trois maisons de défis à Belle-Étoile (0.22)** : `scripts/defis/`, `scripts/systemes/defis.gd`

- Arène Boum (`boxe.gd`), Manoir des Ombres (`donjon.gd`, `ombres_manoir.gd`), Grand Parcours (`course_mousse.gd`). Seul, avec des habitants, ou avec de vrais joueurs ; au manoir, à deux ou trois, les ombres sont plus coriaces et les gains partagés. Points et boutiques propres à l'arène et au manoir, piécettes au parcours.

**Réglages (0.22)**

- Trois qualités (`settings.gd`, `appareil.gd`) : Économique, Normal, Ultra, conseillées selon le téléphone.
- Heure, temps et saison en direct sur toutes les cartes (`carte.gd`).
- Discord (`communaute.gd`), à partir de 13 ans, avec une question avant d'ouvrir.
- iPhone : le son sort enfin (`outils_web/page.html`), et la mémoire des musiques est bornée à 140 Mo (`outils_web/ranger.py`, essai `tests/web_sons.tscn`). `outils_web/ecoute.mjs` écoute le site à chaque sortie.

**Les abysses et le temple englouti (0.23)** : `scripts/systemes/abysses.gd`, `scripts/world/lieu_abysses.gd`, `scripts/world/lieu_temple.gd`, `scripts/defis/donjon_marin.gd`

- Au large, le bouton de saut met à l'eau (`Navigation.overboard`) : on nage à douze mètres autour du bateau, et l'on remonte à bord. Il faut la combinaison, comme pour les rivières. La partie s'enregistre au ponton, jamais en pleine mer.
- « Plonger » mène au fond : jardin de corail, forêt de varech, plaine des lanternes, temple, trente mètres plus bas. Le relief, les plantes et les trouvailles viennent de `tools/art/abysses.py` et de `data/abysses.json` ; `AbysseWalk` lit ce relief.
- Cinq matières que rien d'autre ne donne (corail lumineux, éponge, grande écaille, cristal marin, encre étoilée), des perles noires, un coffre d'épave rempli chaque nuit. Seize trouvailles et trois perles par demi-heure, les mêmes pour tous sur une même île, chacun la sienne. Six meubles se fabriquent avec.
- L'air : 30 secondes ; casque +30 s (1 200 piécettes), bouteilles +1 min 30 (1 000), +3 min (2 800), +6 min (6 500), chez Boréal dès le niveau du bateau. Ils se mettent tout seuls. Sac ou réglages ouverts, l'air ne bouge pas. Vide, on remonte sans rien perdre. Les bulles des cheminées en redonnent.
- Le temple reprend les règles du manoir (`LieuTemple` hérite de `LieuManoir`, `DonjonMarin` de `Donjon`), avec ses salles, six gardiens (`gardiens_marins.gd`) et le Roi Bernard. On ouvre soi-même le coffre : 5 000 piécettes, sa couronne, des perles, des cristaux et le petit poulpe la première fois ; 700 ou 1 200 ensuite, moins après trois visites dans la journée. Chacun a son temple : on y va seul. À la troisième chute (`DonjonMarin.CHANCES`), le donjon se referme : `Defis._shut_out` ramène devant la grande porte, et un message le dit. Les piécettes ramassées restent, et la visite ne compte pas dans la journée.
- À plusieurs, on se voit nager et plonger, casque et bouteille sur le dos (scène `abysses` de `tests/duo.gd`).
- Guide : chapitre « Trente mètres sous le bateau », cinq succès, une lettre de Boréal.

**Homme ou femme (0.23)** : `tools/contenu/homme_femme.py`, `data/wardrobe.json`

- Choisi au tout début ; une partie ancienne pose la question une seule fois. On change d'avis au dressing quand on veut, et rien de ce que l'on possède ne disparaît.
- Chaque vêtement dit pour qui il est fait (`pour` : `h`, `f`, ou les deux) et a sa coupe pour chaque corps. 39 vêtements d'homme et cinq barbes ajoutés. Le dressing, Boréal, Maison Paillette, les Étoffes du Ciel et la Galerie ne montrent que ce qui va au personnage.

**S'inviter (deuxième petite mise à jour de la 0.23)** : `scripts/net/appels.gd`, `scripts/systemes/defis.gd`, `scripts/ui/attente_recre.gd`

- À l'arène, au manoir et au Grand Parcours, « Jouer à plusieurs » montre les amis connectés et un bouton « Inviter » par nom : ceux de la même ville, et les membres de la partie privée où qu'ils soient (île, nuages, voyage).
- L'ami invité touche « Rejoindre » : il sort de son magasin, ou prend le bateau tout de suite, et s'inscrit en arrivant. « Plus tard » prévient celui qui invite.
- La ligne entre les membres d'une partie privée passe par le même petit serveur, dans une salle à part tirée du code de la partie (`Rencontre.door("appels")`). Rien de nouveau n'est installé sur le serveur. Elle ne s'ouvre que si les rencontres sont permises dans Réglages, Famille.

**Le Circuit Étincelle (0.24)** : `scripts/systemes/rollers.gd`, `grand_prix.gd`, `scripts/world/lieu_circuit.gd`, `circuit_auto.gd`, `circuit_moto.gd`

- L'ancienne Piste Étincelle devient un portail et trois courses : rollers, voitures, motos. Chacune a sa piste, ses deux hôtes (`data/hotes.json`), sa boutique et ses règles (`GrandPrix.REGLES`) ; les points sont communs (`Jeu.state.rollers.pts`).
- Voitures : dérapages tenus, puis relance selon la charge. Motos : bosses, saltos et vrilles. Trois tours, cinq habitants, chacun avec sa force.
- À la centième victoire, l'engin est à nous (`Rollers.win`, `Rollers.CENT`) : on roule avec sur l'île.
- Modèles et tracés : `tools/art/circuits.py`, `bolides.py` ; contenu : `tools/contenu/circuit.py`.

**Monter à deux (0.24)** : `scripts/systemes/equipage.gd`

- Véhicules à deux places : tandem (chez Ventôse, niveau 11), voiture et moto du circuit, bateau, avion, hélicoptère (champ `place2` de `data/vehicules.json`).
- Avec un ami : « Monter avec… » quand il est presque arrêté. Dans la grande ville, on demande d'abord, et l'autre répond sur une carte. Au réseau, l'état dit seulement « passager » et de qui.
- En solo : « Tu viens faire un tour ? » dans la conversation d'un voisin installé, l'amitié monte une fois par jour.

**Ton garage (0.24)** : `scripts/systemes/garage.gd`, bâtiment `remise`

- Niveau 6, plans chez Aubin, 3 000 piécettes et des matériaux ; on le pose et on le déplace. Trois véhicules se voient par la grande porte, tous sont dedans, avec une silhouette pour ceux qui manquent. « Sortir avec » repart en selle.
- Chez un ami, on y voit les siens (section « garage » de l'île, envoyée par l'hôte).

**Rejoindre l'île d'un ami (0.24)** : `scripts/net/visites.gd`, `scripts/ui/carte_demande.gd`

- Chacun a un code d'ami de dix signes. Son téléphone écoute derrière une salle du serveur tirée de ce code ; on y frappe, une carte s'affiche, et rien ne s'ouvre sans « D'accord ».
- Un visiteur se promène, sans rien prendre ni déplacer, sauf droit donné ami par ami. L'île se referme seule après son départ. Retirer, bloquer, changer de code.
- Réglages, Famille : « Visites entre amis » ferme tout.

**Classement mondial (0.24)** : `scripts/systemes/palmares.gd`, `scripts/core/avancement.gd`, `serveur/src/classement.js`

- Points d'aventure : 100 par niveau, et ce que vaut chaque chose faite (`data/avancement.json`, refait par `tools/contenu/avancement.py`). Le téléphone envoie ce qu'il a fait, le serveur compte, borne et limite la vitesse de montée.
- On n'y est que si l'on touche « Participer ». Seuls le nom du personnage, le niveau, le pourcentage et les points se voient. « Ne plus participer » efface la ligne. Un nom signalé par trois joueurs est caché.
- L'Île terminée et l'île créative ne comptent pas.

**Habits (0.24)** : `tools/contenu/bijoux.py`, `homme_femme.py`

- Douze paires de lunettes, dix-huit choses pour les oreilles, dix tenues de course dans les boutiques du circuit, six habits d'homme de plus : chez Boréal, autant de choix pour chacun. La couronne offerte par Aubin a sa version en laurier (`jumelle`, `Jeu.twin`).
- Les trois tenues à 5 € ont deux dessins, donnés ensemble ; parure Comète (lunettes, boucles, coiffure, sac), en fille et en garçon.
- Un homme ne voit que les vêtements d'homme et ceux des deux, une femme les siens (`Jeu.suits`). L'Île terminée montre tout. On change au dressing ou dans Réglages, Partie ; chacun garde sa tenue (`Main.switch_body`).

**La 0.25 (31 décembre)**

*Se repérer*
- `scripts/systemes/guide.gd` : 60 chapitres, 205 étapes, rangés par niveau. `quetes.gd` sait dire où se fait chaque étape et chaque quête de niveau (`PRES`, `OU`), et laquelle se joue là où l'on est (`in_town_one`, `Cimes.quest_here`, `away_goal`).
- `sentier.gd` : « Me guider », des lumières au sol jusqu'à l'endroit, ou `ui/doigt.gd` qui montre le bouton à toucher.
- `telephone.gd`, `nouvelles.gd` : le téléphone (messages, appels, photo, météo, événements, nouveautés, codes). Dix papiers cachés.
- `affiche.gd` : le panneau des événements annonce aussi le Colosse, les deux concours et l'histoire du moment.

*L'île*
- Deux plaines de plus au nord (`tools/dev/terrains.gd`), contrôlées sur 44 anciennes parties.
- Huit ouvrages (`data/domaines.json`, `tools/art/domaines.py`) : `cabane.gd`, `skatepark.gd`, `piscine.gd`, `ballon.gd`, `ecurie.gd`, `restaurant.gd`, `reserve.gd`, et la salle de jeux avec ses bornes (`scripts/bornes`). `mecanismes.gd` : boutons, portes, lampes.
- `rangement.gd` : « Ranger mon île », et retour en arrière. `chantier.gd` : ce qui gêne revient dans la réserve ; une bonne place est toujours proposée.
- `salle_musee.gd`, `shaders/aquarium*.gdshader` : l'aquarium.

*Les îles*
- `cimes.gd`, `ermites.gd`, `defis/donjon_cime.gd`, `defis/betes_cimes.gd` : l'île du Volcan (niveau 16) et l'île du Grand Froid (niveau 19), leur donjon, leur familier et leur habitant à convaincre par trois séries de cinq questions.
- `sous_marin.gd` : la visite des abysses, trois fosses, quinze bêtes.

*Belle-Étoile*
- `defis/foot.gd`, `defis/colosse.gd`, `world/lieu_stade.gd` : le Stade, et le boss du dimanche.

*Compagnons et habitants*
- `atifer.gd` (chapeaux et capes), `champions.gd` (concours), le dragonnet qui grandit (`compagnons.gd`, `characters/monture`).
- `feuilleton.gd`, `data/feuilletons.json` : quatre histoires et six petites brouilles, avec leurs scènes.
- `fards.gd` (peintures de visage), `duos.gd` (gestes à deux), `avent.gd`, trois vraies fêtes de plus.

*À plusieurs*
- `ensemble.gd` : partir en voyage ensemble ; `Jeu.PERSO` dit ce qui reste à chacun (piécettes, sac, habits, compagnons, téléphone, records…). `ronde.gd` et `Clock.live()` : poissons, insectes et animaux au même endroit pour tous. `duel.gd` : tous les petits jeux se jouent à deux.
- `expo.gd`, `serveur/src/expo.js` : le concours de la plus belle île. Une île envoyée ne contient ni dessin, ni panneau, ni intérieur de maison.
- Protocole 17 : une 0.24 et une 0.25 ne jouent pas ensemble.

*Le joueur automatique* : `tests/joueur.gd` joue l'aventure du premier matin à la dernière nuit, en suivant seulement ce que l'écran lui dit. Il lit la quête, touche « Me guider », suit le chemin, fait l'étape, et regarde si elle se coche. Toutes les quatorze étapes, il quitte la partie et revient. Ce qu'il a trouvé et qui est réparé : une cuisine sans fourneaux, « Me guider » absent en ville et sur les deux nouvelles îles, une place refusée d'emblée pour les grands ouvrages, une annonce posée sur le bouton « Me guider », un passage trop étroit autour de la piscine, une icône manquante au concours des compagnons. Ensuite : l'établi rangé tout seul dans la réserve quand on posait la cabane (plus rien ne se fabriquait), deux peintures de visage impossibles à obtenir, la porte de la maison ouverte par un ami pendant un voyage, un bouton « Me guider » qui éteignait un chemin encore absent.

*Contrôle à plusieurs* : `.github/workflows/duos.yml` et `tests/duos.sh` jouent sur GitHub toutes les scènes à deux, trois et six (dix lots, réseau local, petit serveur, rencontres en ville), sans rien publier. Ce contrôle a trouvé que le départ des jeux entre amis (course à pied, roues, étoiles, décoration) n'arrivait plus chez les amis : une course au circuit interceptait le message (`partage.gd`, le champ « c »). Réparé, et rejoué à trois.

*Contrôle sur Android virtuel, ce qui a été réparé* : la boxe se bloquait si la ligne avec la ville tombait en plein combat (`parties.gd`, `seat` : on garde son numéro toute la partie) ; dans la visite en sous-marin, une arche passait devant la caméra (arches agrandies, `LieuFosse.under_arch`) ; un réverbère cachait la fête surprise (`feuilleton.gd`, `_open_view`) ; les grands titres trop longs étaient coupés ; les petits messages passaient sous la grande nouvelle.

**La 0.26 (1er janvier)** : six idées choisies par le propriétaire pour jouer à plusieurs en ville

- Au kiosque (`scripts/systemes/recre.gd`, `scripts/recre/`) : `un_deux_trois.gd`, `grand_quiz.gd` (145 questions dans `data/quiz_ville.json`), `concours_peche.gd`, `parade.gd` (le chemin et le public dans `defile.gd`, les chars dans `char.gd`, l'atelier dans `ui/char_panel.gd`). Jusqu'à douze joueurs, `jeu_chacun.gd` tient le classement. `HEURES` dit quand un jeu compte double ; le samedi de 18 h à 19 h, les habitants défilent, pareil sur tous les téléphones.
- Celui qui a ouvert la partie s'en va : `Parties.relay` donne la main au premier joueur qui reste (la même liste partout), et `lead()` lui fait reprendre ce que seul l'autre savait. Vrai pour les jeux où chacun joue pour soi et pour le labyrinthe ; les jeux d'équipe s'arrêtent, comme avant. Essai à trois : scène `releve`.
- Le labyrinthe du jour : `defis/dedale.gd` tire le plan (la date et la taille suffisent : tous les téléphones ont le même), `defis/labyrinthe.gd` mène la partie, `world/lieu_labyrinthe.gd` plante les haies. Essayé sur 450 tirages : aucune porte ne se contourne, et ce qui l'ouvre est toujours avant elle.
- Le marché des joueurs : `scripts/systemes/marche.gd`, `ui/marche_panel.gd`, `serveur/src/marche.js`. Prix bornés par `serveur/src/denrees.json`, la même table que le jeu. Un envoi porte un jeton, un achat ou une vente voyage dans un colis gardé jusqu'à sa réception : rien ne se perd, rien ne compte deux fois. Chaque partie a sa clé. Sans internet, ou si un parent le refuse, les habitants achètent et vendent.

**La 0.27 (2 janvier)** : tout en une seule grande version, à la demande du propriétaire. L'audit complet, point par point, est dans `docs/AUDIT.md`

*Une île bien plus grande*
- `tools/art/island.py` dessine le terrain sur une grille de 449 points par côté (224 m) au lieu de 321 (160 m). L'ancienne île est au même endroit, au centimètre près : 9 950 m² de terre, puis 16 790. Au nord de la falaise, une prairie, un lac, un bois et des plages ; à l'est et à l'ouest, des côtes plus larges.
- `scripts/core/monde.gd` : `recadrer` renumérote les cases modelées, les chemins et l'eau d'une ancienne partie, `etendre` sème les nouvelles terres, et `Village.follow_coast` fait suivre la côte à un aéroport ou à un quai resté sur l'ancien rivage. Essais sur toutes les anciennes parties (`t_terres_neuves`).
- Une image du sol a un point par point du terrain : chaque île a les siennes (`Terrain._fit`). La ville et les petites îles gardent leur grille de 321 points.

*Tout se déplace, rien ne se pose tout seul*
- `places.gd`, `batiments.gd` (`berth_port`) : les deux ports glissent le long de la côte. Boutiques, mairie, pont, Pierre d'aube, cabane des visiteurs : comme un meuble.
- `menage.gd` : « Tout enlever » demande d'abord, garde la photo de l'île d'avant, et sait tout remettre. Seules les fêtes décorent, et tout repart après elles.
- `core/reparer.gd` : relit chaque partie à l'ouverture et répare ce qu'une ancienne version avait abîmé.

*Modeler l'île*
- `Terrain.sharpen` : un trait qui entaille une falaise d'origine la coupe net à cet endroit, le haut d'un côté, le pied de l'autre. L'eau va jusqu'au bord et tombe d'un seul coup ; aucun pilier ne reste debout entre deux traits. « Comme au début » lui rend sa pente.
- `Chantier._basins` : une cascade tracée par le joueur creuse son petit bassin au pied, sur toute sa largeur, sauf s'il y a quelque chose de posé.
- `Rabot` : après chaque geste, il regarde un pas plus loin que ce qu'il vient de changer, plus de puits ni d'eau en l'air au bord de la zone. Plus de piquet de terre entre deux chutes.
- `Relief.wall` : une paroi de pierre seulement là où la marche est nette. Ailleurs, un versant d'un seul tenant : plus d'éclats de roche séparés par des bandes d'herbe, ni de sable sur une pente raide.
- Essais : `t_falaise_nette`, `t_piquets`, `t_rabot`, et, dans le parcours, `modeler_dessins` (six dessins qu'un joueur ferait) et `modeler_hasard` (des centaines de gestes au hasard).

*Construire sans attendre* : ce qui est posé, planté ou bâti est rangé par carrés de huit mètres, au lieu d'être relu en entier à chaque question
- `Chantier._close_to`, `_corner`, `Terrain._things_near`, `WalkMap._decks` : lâcher une maison sur une autre demandait treize secondes sur l'île terminée, il en faut une demie ; un trait ou une forme, deux à trois fois moins.
- `WalkMap.rebuild_box`, `Terrain.repaint_keys`, `Pickups.follow`, `Voirie._follow` : après un geste, on ne refait que l'endroit touché.
- `WalkMap.build_aside(true)` : quand toute l'île change d'un coup (« Tout enlever », « Remettre comme avant »), la carte des passages se refait sur un autre cœur, et l'ancienne sert en attendant.
- `IslandData.TERRE` : les bornes de la grande île, pour la vue en construction. Un essai (`t_terre`) vérifie qu'elles suivent l'île, un autre (`vue_partout`) y va au doigt.
- Mesures : `modeler_vitesse` et `poids` dans le parcours, `quoi=acoups` dans `tests/audit.gd`. Ils ne font pas partie des essais en ligne : une machine partagée n'a pas toujours la même vitesse.

*Les quatorze maisons de Belle-Étoile* : `scripts/maisons/`, `scripts/systemes/maisons.gd`, `data/maisons.json`
- `jeu_maison.gd` porte ce qui est commun : inviter, compléter avec des habitants, tenir le classement, continuer quand celui qui avait ouvert s'en va, récompenser.
- `core/appart.gd` et `systemes/immeuble.gd` : l'appartement ; `systemes/monument.gd` et `serveur/src/chantier.js` : le grand chantier, le même pour toute la ville.
- `ville_panel.gd`, `ecran_ville.gd` : le grand panneau. `passeport.gd` : les tampons et la clé d'or. Vingt joueurs par ville, quatre places gardées pour les amis.

*Jouer sans être gêné*
- `world/camera_rig.gd`, `world/degage.gd` : la caméra ne tourne que sous le doigt du joueur. Un bâtiment collé à l'objectif, ou un toit qui remplit l'image, s'efface en entier, puis revient. Le Grand Soleil des nuages aussi, sa couronne comprise.
- `service.gd`, `restaurant.gd`, `world/decoupe.gd` : on sert en s'approchant, et l'on cuisine étape par étape. `skatepark.gd` : on y entre en roulant, sans défi.
- `walk_map.gd` : toute plateforme se quitte de tous les côtés. `lave.gd`, `lieu_forge.gd`, `lieu_glacier.gd` : la lave et la glace.

*Contrôle* : voir `docs/AUDIT.md`. Protocole 19 : une 0.26 et une 0.27 ne jouent pas ensemble.

**La nuit du 31 décembre (0.24)** : `scripts/systemes/nouvel_an.gd`, `scripts/ui/compte_rebours.gd`

- À la vraie heure : annonce dès midi, dix secondes comptées, un quart d'heure de feu d'artifice (celui de la mairie), puis une piécette par jour de l'année, une fois par partie, jusqu'au 7 janvier.

**Plus simple (0.23)**

- `Main._knock` : une boutique fermée est fermée, on ne réveille plus son marchand. Depuis la petite mise à jour du 30 décembre au soir, la mairie aussi, de 22 h à 7 h : plus de sonnette. `Missions.opens_at` donne l'heure à la page des quêtes. La Pension des Chapeaux est devenue la Maison des marchands, avec son panneau.
- Aéroport, musée, Galerie, défis, Maison des marchands : la même caméra que dans les maisons, à gauche, en face, à droite (`CameraRig.TURN`, essai `t_camera_salles`).
- Parcours : rien ne reste entre la caméra et le personnage. Une croix rouge, en haut à gauche, arrête chaque jeu après une question.
- Accueil : un seul bouton de réglages.
- **Île terminée** : `Vitrine.everything()` débloque tout. L'essai `t_vitrine_complete` refuse une version où il lui manque un bâtiment, un véhicule, un vêtement, une recette, un compagnon, un objet d'extérieur ou une étape. Pour la compléter : `tools/dev/batir_vitrine.tscn -- suite`, qui pose tout seul ce qui est nouveau.

**Langues (0.22)** : `scripts/core/langue.gd`, `data/langues/`

- Français, anglais, espagnol. Le jeu reste écrit en français partout (données, scripts, sauvegardes, messages entre téléphones) ; chaque phrase est retrouvée au moment de s'afficher. Une partie change de langue sans rien perdre, et deux joueurs de langues différentes jouent ensemble.
- Un jeu déjà installé reste en français. Une première installation prend la langue du téléphone si le jeu la parle.
- Après avoir ajouté ou changé des textes : `python3 tools/langues/extraire.py`, puis `python3 tools/langues/lot.py manque en` et `manque es` disent ce qu'il reste à traduire. L'essai `t_langues` échoue si une langue proposée est incomplète.
- Ajouter une langue : traduire `data/langues/fr.json` dans `data/langues/<code>.json` (même ordre). L'allemand, l'italien et le portugais ont déjà leurs règles d'articles et de pluriels. Une langue apparaît dans les réglages dès que son fichier existe.

**Annonces des jeux (0.21)**

- Enseigne « Cache-cache » sur le kiosque (`enseigne.gd`), repères du kiosque et du chariot du courrier sur la carte de la ville, « Voir sur la carte » depuis une quête.
- Panneau des jeux au bout du quai (`Affiche.EN_VILLE`) : la même fenêtre que sur l'île, avec les jeux de la ville, « Rejoindre » si quelqu'un attend.
- Lettres (`Affiche.LETTRES`, `announce()`) : une par demi-heure au plus, jamais à qui y joue déjà.
- Invitation (`invite_recre.gd`) : une carte de 18 secondes chez tous les vrais joueurs de la ville quand une partie s'ouvre.
- « Quoi de neuf ? » (`neuf_panel.gd`, `data/neuf.json`) : une fois par version, sur l'accueil. À mettre à jour à chaque version.
- Vérifié : petits essais `t_annonces`, parcours `recre` 50/0, à deux `recre` 25/0 et 27/0 (la seconde joueuse entre dans la partie par la carte d'invitation).

**Outils en main (0.21)**
- `scripts/characters/poignet.gd` : l'angle de chaque outil au fil du geste. Avant, la canne pointait derrière la tête et la hache, la pioche, le marteau et le filet ne frappaient pas devant (essai `t_poignet`).

**Autour du jeu**
- Sauvegarde automatique contrôlée, avec copie de secours. Les parties des versions 0.1, 0.3 et 0.6 sont reprises.
- Carte de l'île avec les habitants, sac et réserve, pancartes à écrire (filtre de mots), longue-vue.
- Réglages : 3 qualités (Économique, Normal, Ultra), ombres, effets, 30 ou 60 images par seconde, son en 4 volumes, commandes, taille du texte, mouvements réduits, activités simplifiées.
- Écrans vérifiés de la tablette (4:3) au téléphone très allongé (21:9), encoche comprise.

## Pas encore fait

- Rencontres par internet dans la grande ville : le serveur est installé depuis le 25 décembre sur le compte Cloudflare du propriétaire (`island-crossing-ville`), et son adresse est dans `data/serveur.json`. Vide, la fonction n'apparaît pas. Reste à l'essayer entre deux vrais téléphones.
- Achats : tout est prêt, la caisse s'ouvrira quand le propriétaire aura son compte Google Play (`docs/GALERIE.md`). Aucun vrai paiement n'a encore été essayé.
- IPA : jamais installée sur un vrai iPhone. Le lien web, lui, sert à un ami du propriétaire.
- Autres langues (allemand, italien, portugais) : à la demande.

## Essais

| Essai | Ce qui est vérifié | Dernier résultat |
|---|---|---|
| Règles du jeu (`tests/unites.gd`) | Contenu, sauvegarde, dialogues, missions, villageois, commerce, musée, véhicules, terrain, potager, pêche, saisons, accès à chaque objet | 191 444 vérifications, 0 échec, le 2 janvier (0.27) |
| Partie complète (`tests/parcours.gd`) | 97 étapes jouées avec de vrais événements tactiles, en treize groupes, photos regardées une à une. Le groupe « abysses » : sauter du bateau, plonger, ramasser, respirer les bulles, manquer d'air, s'équiper, le temple et son roi. Le groupe « défis » : la Galerie et un achat d'essai, le parcours, l'arène, le manoir. Le groupe « large » : bateau de marchandises, aéroport, îlot aux énigmes. Le groupe « animaux » : adopter, câliner, jouer, nourrir, flairer, puis poules, moutons et abeilles. Le groupe « grotte » : peindre avec le doigt, porter, poser, puis toute la grotte jusqu'à l'œuf. Le groupe « ville » : les deux ports, la traversée, les huit lieux, la grande roue, la tour, les jeux, les annonces, la fête, l'invitation d'un citadin, les quêtes de niveau | 0 échec après corrections |
| Anciennes parties (`tests/reprise.gd`) | Des parties enregistrées par les versions 0.3 à 0.21 (solo, île commune, île créative) et des cas difficiles arrangés (maison, arbre et meubles à l'endroit du quai, joueur debout à la place de la maison du port) : niveau, piécettes, objets, bâtiments, chemins à pied, enregistrement | 38 parties reprises dans la 0.14 sans rien perdre, le 28 décembre. Trois parties jouées dans la 0.21 (bateau, village, grande ville) reprises dans la 0.22 : 95 vérifications, 0 échec, le 30 décembre. Sept parties, une par époque, sont rejouées à chaque version |
| Multijoueur (`tests/duo.gd`) | Plusieurs copies du jeu se parlent par le réseau : tout ce qui se fait à deux, cinq joueurs et un sixième refusé, droits, île commune, village entier, constructions comparées élément par élément, coupures, messages falsifiés, jeux entre amis, arbres, trous et trampoline, Wi-Fi lent simulé, téléphone qui se fige ; la grande ville à trois : mêmes citadins au même endroit, même heure, cadeaux, celui qui l'anime s'en va et un autre prend la suite, deux villes ouvertes en même temps qui se rejoignent, joueur que l'on ne veut plus voir, jeu trafiqué chez l'un puis chez l'autre ; les mêmes scènes par le petit serveur, sur un réseau mobile simulé, avec une liaison qui casse et un serveur qui ne répond plus | 0 échec après corrections |
| Partie complète sur Android 14 virtuel (`tests/emulateur.sh`) | Trente-quatre émulateurs jouent chacun un groupe d'étapes ; l'un d'eux joue à deux avec un ordinateur, un autre touche à tout au hasard | 2 525 contrôles, 0 échec, aucune erreur du moteur le 2 janvier (0.27). Chaque version est jugée par cette batterie avant de paraître (branches `ci-results` et `ci-results-verif`) |
| L'aventure entière par un joueur imaginaire (`tests/joueur.gd`) | Du premier matin à la dernière nuit, 63 chapitres et 213 étapes, en suivant seulement ce que l'écran lui dit ; il quitte et reprend sa partie toutes les quatorze étapes | Cinq parties entières le 31 décembre (0.25), trois le 1er janvier (0.26), quatre le 2 janvier (0.27) : chaque fois les 213 étapes. Celles de la 0.27 ont trouvé que « Me guider » ne menait pas à l'eau. |
| Marché des joueurs (`serveur/essai/marche.mjs`, étape `marche_joueurs`) | Prix trop haut ou trop bas refusés, achat en double, réponse perdue, colis, retour des invendus, nom grossier, signalements, étal d'un autre | 46 contrôles au serveur, 44 dans le jeu, 0 échec le 1er janvier |
| À plusieurs, sur GitHub (`.github/workflows/duos.yml`) | Dix-sept lots : liaison, île, visites, modes, donjons, courses, promenades, aventures, ville, internet, grands jeux, foule, et les quatorze maisons ; de deux à vingt joueurs | 2 204 contrôles, 0 échec le 2 janvier (0.27). `image figee` dans un journal compte les arrêts de l'image : 1 011 avant la réparation de la recherche sur le Wi-Fi, 5 après, tous provoqués par l'essai |
| L'APK à installer, sur Android 14 virtuel | Lancement, toucher, passage par l'accueil, retour dans le jeu | Branche `ci-results` |
| Contrôle de l'île (`tests/controle.gd`) | Chaque arbre, rocher, fleur, objet, bâtiment et trouvaille, sur plusieurs îles et plusieurs jours : rien dans l'eau, rien l'un dans l'autre, aucun feuillage dans un toit, aucun chemin bouché, tout accessible à pied | 8 008 choses regardées, 0 défaut le 28 décembre |
| Partie commencée avec la 0.8.0 | Reprise dans la 0.8.1 (une partie neuve, une île pleine), magasins ajoutés, puis jeu au hasard | Réussi le 24 décembre |
| Joueur au hasard (`tests/singe.gd`) | Touche à tout, ouvre, ferme, ramasse, voyage, change de jour ; on cherche les erreurs, les blocages, les boutons sans effet, les personnages qui flottent et les parties abîmées | Plus de 83 000 gestes sur 75 parties, dont trois dans la grande ville et deux lâchées dans la grotte, 0 erreur après corrections |
| De deux à cinq joueurs au hasard sur la même île (`tests/duo.gd`, scène `hasard`) | Chacun touche à tout de son côté, puis toutes les îles sont comparées élément par élément, quatre fois par partie | Neuf parties, dont une à cinq : 2 100 éléments identiques à chaque fois |
| Tour de l'île et des pièces en images (`tools/dev/tour.tscn`) | Photos sous des angles tirés au hasard : promenade, construction, 29 pièces, dialogues, trouvailles, longue-vue, regardées une à une | 330 images le 23 décembre, six défauts trouvés et corrigés |
| Tous les textes de toutes les fenêtres (`tests/textes.gd`) | Rien de coupé, rien qui dépasse, aux trois tailles de texte, sur téléphone et sur tablette | 23 562 textes en anglais, 23 453 en espagnol, autant en français, le 2 janvier (0.27) : rien ne dépasse |
| Le jeu entier en anglais et en espagnol (`tests/parcours.gd`, `langue=en`, `langue=es`) | Dix groupes d'étapes joués dans chaque langue : aucune phrase ne reste en français, et les phrases composées pendant le jeu (1 570) sont relues | Réussi le 30 décembre |
| Fermer le jeu dans une autre langue (`tests/fermeture.tscn`) | Le programme se ferme sans erreur | Réussi le 30 décembre, à chaque version depuis |
| Toute la chaîne d'achat, avec un faux magasin (`tests/caisse.tscn`, `serveur/essai/galerie.mjs`, étape `galerie` du parcours) | Prix, code d'un adulte, plafond, achat, reçu signé ou falsifié, deuxième envoi du même achat, coupure, remboursement, achats retrouvés | Réussi le 30 décembre. **Aucun vrai paiement n'a jamais été essayé** : il faut le compte Google Play |
| Tout est à portée de doigt (`t_portee`) | D'où que l'on vienne, toucher une chose y mène assez près pour s'en servir ; 150 trajets ne traversent rien | Île neuve et île modèle, 0 échec |
| Partie commencée avec la 0.6 | « Continuer » dans la 0.7, comparaison avec l'ancien fichier, puis plusieurs minutes de jeu | Réussi le 23 décembre, sur une partie jouée et sur une île pleine |
| Téléphone resté en 0.6 | Il voit l'île d'un ami en 0.7, avec la phrase « installez la même APK des deux côtés » | Réussi le 23 décembre |
| Fenêtres « Enregistrer » et « Ouvrir » d'Android | Copier sa partie dans Téléchargements, puis la reprendre | Réussi le 23 décembre |
| Chacun des 106 nouveaux objets | Posé là où le jeu l'annonce, chaque place assise essayée, trampoline, borne d'arcade, instruments, lampes, lits superposés | 40 vérifications, 0 échec |
| Caméra des pièces | 200 places tirées au hasard dans huit pièces, sur téléphone et tablette : le personnage est toujours tout entier à l'image | 0 échec |
| Annonce des nouvelles versions | Réponses justes, fausses, coupées ou d'une autre adresse avec un petit serveur d'essai ; vraie question à GitHub depuis l'Android virtuel | Réussi le 23 décembre |
| Calcul des chemins sur un autre cœur (`tools/dev/deux_fils.gd`) | Des centaines de recherches pendant que l'île se charge | Un arrêt et deux blocages en trois essais avant correction, aucun en 42 tours après |
| Paquet Google Play (AAB) | Fabrication, contrôle par l'outil de Google, version visée | Réussi le 23 décembre |

Une image vide, une erreur graphique ou une erreur de script fait échouer l'essai.

## Bugs

| Problème | État |
|---|---|
| Sur une île bien remplie, lâcher une maison sur une autre figeait l'image jusqu'à treize secondes, un meuble ou un rocher, deux secondes | Trouvé par l'audit et corrigé avant la mise en ligne de la 0.27 : `Chantier._close_to`, `Batiments.searching` |
| Certains jours, dont le 2 janvier, le grand labyrinthe demandait plus de six secondes de calcul en ouvrant sa fenêtre | Dans la 0.26. Trouvé par l'audit et corrigé dans la 0.27 : `Dedale._furnish`, une recherche par dalle au lieu d'une par paire ; au pire 0,14 s sur toute une année |
| En construction, la vue s'arrêtait aux bords de l'ancienne île : on ne pouvait rien bâtir sur les terres du nord, ni tout à l'est et à l'ouest | Trouvé par l'audit et corrigé avant la mise en ligne de la 0.27 : `IslandData.TERRE`, essais `t_terre` et `vue_partout`. L'hélicoptère s'y pose aussi |
| Une maison qui s'efface devant la caméra restait à moitié invisible si l'un de ses morceaux (une fumée, un fanion) venait de disparaître | Trouvé par le joueur au hasard et corrigé avant la mise en ligne de la 0.27 : `Degage._wear`. Le même piège a été retiré de vingt-trois autres endroits |
| « Tout enlever » et « Remettre comme avant » figeaient l'image plusieurs secondes sur la grande île, chez soi comme chez les amis | Trouvé par l'audit et corrigé avant la mise en ligne de la 0.27 : `WalkMap.build_aside(true)` |
| Un port lâché loin d'une plage glissait parfois hors de l'image, et le bouton vert se dérobait sous le doigt pendant qu'il glissait | Trouvé par l'audit et corrigé avant la mise en ligne de la 0.27 : `Chantier._keep_in_sight`, `ChantierUI._process` |
| Après un trait de « Modeler », un arbre tout proche pouvait rester en l'air | Trouvé par les gestes au hasard et corrigé avant la mise en ligne de la 0.27 : `Chantier._land` |
| À plusieurs, l'image se figeait d'une seconde et demie à trois secondes pendant la recherche d'amis sur le Wi-Fi (présent depuis la 0.6) | Trouvé par l'audit et corrigé dans la 0.27. `PacketPeerUDP.put_packet` attend quand la réserve du système est pleine, et environ 256 appels vers des adresses qui ne répondent pas suffisent à la remplir : `Recherche` répartit ses appels entre plusieurs prises, et n'en confie jamais plus de 90 à chacune (essai `t_recherche`, à lancer avec un réseau vide) |
| Chez un ami au téléphone lent, un objet à ramasser était refusé, ou ses fruits donnés malgré le refus | Trouvé sur GitHub et corrigé dans la 0.27 : `Ami.last2`, `Partage._answer`, `Partage._grant`, scène à deux `nature` |
| Au skatepark, la caméra tournait toute seule | Corrigé avant la mise en ligne de la 0.27 : la caméra du joueur, et `Skatepark._wish` traduit le manche selon la vue |
| Une maison effacée devant la caméra laissait un cadre sombre sur le sol, en qualité économique | Dans la 0.26. Trouvé sur les photos et corrigé dans la 0.27 : `Degage.tell`, `shaders/sol.gdshader` |
| Les enseignes étaient creuses de dos ; des noms de joueurs passaient sur les scores ; un mot d'aide était coupé au bord de l'écran | Trouvé sur les photos et corrigé avant la mise en ligne de la 0.27 : `Enseigne._back`, `PartieRecre._tags`, `Manette._words` |
| Chez Maître Rébus, le symbole caché était parfois une plume qui n'existait pas : rien à l'écran, et rien à trouver (une fois sur seize) | Trouvé en relisant les journaux des essais et corrigé dans la 0.27 : `SymbolePanel.SIGNES`. Une image inconnue se remplace par une étoile, et fait échouer tous les essais (`Style.lost`) |
| Trois idées du jour (champilunes, cristaux, coton de nuage) s'affichaient sans image | Trouvé par l'audit des boutons et corrigé dans la 0.27 : `Progres.picture_of`, essai `t_objectifs` |
| « Me guider » ne montrait aucun chemin pour pêcher, boire ou plonger tant que l'on n'était pas déjà au bord de l'eau ; on ne pouvait pas boire au lac | Trouvé par le joueur imaginaire et corrigé dans la 0.27 : `Peche.bank`, `Plongee.closest`, `Repas._thirsty`, étapes `sentier` et `bulles` |
| Sur iPhone, la page gardait le jeu deux fois en mémoire pendant la première minute : un téléphone un peu juste pouvait la fermer | Trouvé par l'audit et corrigé dans la 0.27 : `outils_web/ranger.py` prend la copie téléchargée au lieu de la recopier (mesuré dans le Safari d'un Mac : 1 477 Mo au pire moment avec la 0.26, 1 157 avec la 0.27) |
| La caméra pouvait se perdre si on lui demandait de montrer un endroit disparu | Jamais vu en jeu, rendu impossible dans la 0.27 : `CameraRig._goal`, essai `t_camera_perdue` |
| À la régate, un bateau pouvait toucher un aéroport construit là où l'on part | Trouvé sur les photos et corrigé dans la 0.27 : `Regate._free_line` |
| Un obstacle retiré restait dans le classement des obstacles : à force de déplacer des choses, tout devenait un peu plus lent | Trouvé par relecture et corrigé dans la 0.27 : `WalkMap._unregister`, essai `t_planchers` |
| Les plantes en pot n'avaient pas de rayon dans la maison, ni les tapis dehors : on les achetait sans pouvoir les poser | Trouvé par le joueur automatique et corrigé avant la mise en ligne de la 0.26 : `ChantierUI.CATS`, rayon « Plantes » ; l'essai `t_rayons` passe chaque objet en revue |
| Le sac plein, la graine du Grand Soleil allait dans la réserve et ne germait jamais : la quête attendait pour toujours | Trouvé par le joueur automatique et corrigé avant la mise en ligne de la 0.26 : `Nuages.at_home`. Le phare compte aussi les verres polis de la réserve |
| Le ventre vide, on courait moins vite dans les jeux aussi : certains sauts du Grand Parcours devenaient impossibles | Trouvé par le joueur automatique et corrigé avant la mise en ligne de la 0.26 : `Repas.tick` et `PartieRecre.go`, dans un jeu tout le monde court à la même vitesse |
| Sur un téléphone qui affiche moins de vingt images par seconde, le personnage marchait au ralenti | Trouvé sur un Android virtuel et corrigé avant la mise en ligne de la 0.26 : `Player._process`, deux petits pas au lieu d'un ; son compagnon aussi |
| À « 1, 2, 3, soleil », un téléphone lent pouvait être puni alors que l'on avait lâché le manche | Trouvé sur un Android virtuel et corrigé avant la mise en ligne de la 0.26 : `UnDeuxTrois._judge` |
| Au niveau 15, la grande nouvelle cachait la moitié de l'écran et un bouton | Trouvé sur un Android virtuel et corrigé avant la mise en ligne de la 0.26 : au plus quatre lignes par carte (`Annonce.LIGNES`) |
| Au concours de pêche, il fallait se retourner vers la mer après chaque prise pour relancer | Trouvé par le joueur automatique et corrigé avant la mise en ligne de la 0.26 : `Peche._end`, on se remet face à l'eau, partout |
| Certains jours, une étoile d'or du labyrinthe était derrière la cloche : impossible de la prendre sans finir la partie | Trouvé par le joueur automatique et corrigé avant la mise en ligne de la 0.26 (`Dedale.reach`, essai `t_dedale`) |
| Un char de la parade passait à travers un joueur resté sur la route | Trouvé et corrigé avant la mise en ligne de la 0.26 : `Recre._make_way`, il l'écarte |
| À deux, le classement de la parade mélangeait les noms | Trouvé et corrigé avant la mise en ligne de la 0.26 : la liste du cortège était triée sur place |
| Au marché des joueurs, n'importe qui pouvait lire les colis d'un vendeur avec son numéro public | Trouvé et corrigé avant la mise en ligne de la 0.26 : les colis ne se lisent qu'avec la clé de la partie |
| À plusieurs, une course à pied, les roues, les étoiles ou la décoration ne partaient pas chez l'ami | Trouvé et corrigé avant la mise en ligne de la 0.25 : une course au circuit interceptait le message (`partage.gd`) |
| Quand un ami arrivait pendant une course de voiture, la course se bloquait (signalé le 31 décembre) | Corrigé dans la 0.25 ; la course se propose aussi à deux |
| « Remonter » ne marchait pas partout dans l'eau (signalé le 31 décembre) | Corrigé dans la 0.25 : `Plongee.hop_out`, `bank` |
| La boxe se bloquait si la ligne avec la ville tombait en plein combat | Trouvé et corrigé avant la mise en ligne de la 0.25 (`Parties.seat`) |
| L'établi rangé tout seul dans la réserve quand on posait la cabane : plus rien ne se fabriquait | Trouvé et corrigé avant la mise en ligne de la 0.25 |
| La carte des gestes cachait un petit bouton, « Pêcher » par exemple | Trouvé et corrigé avant la mise en ligne de la 0.25 : ce qu'elle couvre s'efface, puis revient (`Hud._tuck`) |
| Des bulles juste à côté du bateau amarré : on ne pouvait pas plonger, le bouton disait « Prendre la mer » | Trouvé et corrigé avant la mise en ligne de la 0.25 ; essai sur 192 bouillons |
| Au skatepark, une chute effaçait tous les points de l'enchaînement | Trouvé et corrigé avant la mise en ligne de la 0.25 : on perd la multiplication, jamais les points |
| À l'arène, au manoir, à la récré, « Jouer à plusieurs » attendait sans fin (signalé le 30 décembre) | Corrigé dans la deuxième petite mise à jour de la 0.23 |
| Au manoir, on ne voyait pas les tirs de l'autre (signalé le 30 décembre) | Corrigé dans la deuxième petite mise à jour de la 0.23 |
| Au fond de la mer, on traversait les objets (signalé le 30 décembre) | Corrigé dans la deuxième petite mise à jour de la 0.23 : `AbysseWalk` lit la vraie forme des objets |
| À vélo et à trottinette, on se penchait du mauvais côté | Corrigé dans la deuxième petite mise à jour de la 0.23 |
| Le pilote de l'hélicoptère ne se voyait pas | Corrigé dans la 0.24 : la cabine était pleine |
| En visite, le garage d'un ami était vide | Trouvé et corrigé avant la mise en ligne de la 0.24 |
| Une visite chez un ami se coupait quand son île mettait plus de sept secondes à s'afficher | Trouvé et corrigé avant la mise en ligne de la 0.24 : pendant le chargement, le silence de celui qui reçoit ne compte plus (`Partage.LOADING`) |
| On passait à travers le grand coffre du temple et du manoir, et à travers le gong de l'arène | Corrigé dans la 0.24 : `LieuManoir.show_prize`, essai `t_temple` |
| De l'eau au fond de la barque du ponton | Corrigé dans la 0.24 : fond de bois, et la barque flotte un peu plus haut |
| Au ponton, le bateau d'un ami recouvrait le nôtre | Corrigé dans la 0.24 : deux places, chacun la sienne (`Navigation._choose_berth`) |
| Toucher deux fois très vite « L'adopter » payait deux compagnons | Corrigé dans la 0.22 : une fenêtre qui s'ouvre ou se ferme ne se touche pas (`Panneau._glaze`), et un toucher en écho ne compte pas (`Bouton._echo`) |
| Un objet posé contre un panneau ne pouvait pas se ramasser ; une lampe et un registre étaient cachés par un autre bouton | Corrigé dans la 0.22 : `Interactions.POSES`, `Main._beside` |
| Le bouton retour d'Android ne faisait rien devant la garde-robe et chez le coiffeur | Corrigé dans la 0.22 |
| 424 meubles restaient en mémoire à chaque tour des pièces | Corrigé dans la 0.22 : 6 au plus (`Lots._untie`) |
| Les poissons autour du bateau disparaissaient quand on montait ou descendait (signalé le 29 décembre) | Corrigé dans la 0.22 |
| Sur iPhone, aucun son (signalé le 29 décembre) | Corrigé dans la 0.22 : `outils_web/page.html`, à confirmer sur le téléphone de l'ami du propriétaire. La mémoire des musiques y est limitée à 140 Mo |
| Une deuxième partie lancée à l'arène ou à la récré dans les 90 secondes n'était annoncée à personne | Corrigé dans la 0.22 |
| En « Très grande » taille de texte, titres coupés et boutons hors du cadre dans treize fenêtres | Corrigé dans la 0.22 : `Tuile.title_size`, `Bouton.shown_size` |
| Texte blanc illisible sur les boutons couleur sable | Corrigé dans la 0.22 : `Bouton.pill` |
| « De Aubin », « le potager de Alix », « Boutique : c'est fermée », « Brume est rentré » | Corrigé dans la 0.22 : `Style.fill`, `Db.ELLES` |
| Le conseil de fluidité parlait d'une page « Image », qui s'appelle « Graphismes » | Corrigé dans la 0.22 |
| La caméra traversait la Galerie et l'aéroport ; carrés noirs autour des compagnons lumineux dans leur portrait ; joueur invisible au coup de gong de l'arène ; fermeture en erreur dans une autre langue | Trouvés et corrigés avant la sortie de la 0.22 (essais `t_camera_toits`, `tests/fermeture.tscn`) |
| Changer de langue en pleine partie vidait les panneaux des magasins | Trouvé par le joueur au hasard sur un téléphone virtuel, corrigé avant la sortie de la 0.22 : `Enseigne._again` (essai `t_langues`) |
| Changer de langue en pleine partie : nom de l'action coupé au bord de l'écran, prénom du compagnon traduit un instant | Corrigé avant la sortie de la 0.22 : `Hud._resay`, `Main._keep_names` (étape `langues`) |
| Compagnon nourri, ou nuit chez un ami, au moment où la partie se coupe : le joueur restait bloqué | Corrigé avant la sortie de la 0.22 : `Compagnons._lost`, `Main._sleep` (étape `compagnon`) |
| Au manoir, le titre de la salle cachait la figure du Baron | Corrigé avant la sortie de la 0.22 : la caméra lève les yeux (`Donjon.camera`) |
| Un jour de marché, à midi passé, une boutique ouverte pouvait être vide : son marchand était encore en chemin | Corrigé avant la sortie de la 0.22 : `Marchands.hurry` (étape `marchands`) |
| Selon l'endroit où l'on posait l'aéroport, un rocher du rivage pouvait barrer sa passerelle, et toucher la porte n'y menait pas | Corrigé dans la 0.23 : la mairie refuse une place dont la passerelle est encombrée (`Batiments._check_sea`), un rocher resté là dans une partie plus ancienne s'en va (`Monde.degager`), et les chemins suivent une allée étroite (`WalkMap.add_way`, essai `t_passerelles`) |
| Un long conseil, en bas de l'écran, recouvrait le bouton pour sauter | Corrigé dans la 0.23 : il passe sur deux lignes (`Hud._short_lines`) |
| Au manoir, la croix cachait le premier cœur | Corrigé dans la 0.23 : `Donjon._paint` |
| À la deuxième plongée, le personnage s'enfonçait dans le sable | Corrigé avant la sortie de la 0.23 : `Abysses.dive` |
| Sous le casque de plongée, les grandes coiffures traversaient le verre | Corrigé avant la sortie de la 0.23 : `hair.gdshader`, `bocal` |
| Les trois poissons géants étaient presque impossibles à remonter : la ligne perdait autant qu'elle gagnait. L'essai les pêchait avec la pêche facile, et ne le voyait pas | Corrigé dans la petite mise à jour de la 0.23 : `Peche.pace`, `Peche.soft` ; l'essai `t_combat_peche` fait pêcher chaque poisson par un joueur ordinaire, avec son temps de retard |
| Sans cœurs, le personnage devait s'asseoir par terre, et il restait debout (temple, manoir, arène, lumière de minuit) | Corrigé dans la petite mise à jour de la 0.23 : `Player.floored` |
| Un toit tout proche de la caméra pouvait remplir un tiers de l'image (au sud de la place) | Corrigé dans la petite mise à jour de la 0.23 : `CameraRig._make_room`, essai `t_camera_toits`. Au village, un toit couvre plus d'un cinquième de l'image dans 7 à 8 % des positions essayées autour des bâtiments, contre 18 à 22 % avant |
| En quittant l'île d'un ami, l'île se construisait deux fois avant l'accueil | Corrigé dans la petite mise à jour de la 0.23 : `Main._back_to_title` choisit d'abord la partie, puis construit son île une seule fois |
| « Homme ou femme ? » dépassait un peu de son cadre, seulement en très grande taille de texte | Trouvé le soir de la sortie de la 0.23, corrigé dans la petite mise à jour de la 0.23 : `CorpsPanel` |
| À l'arène, jouer à plusieurs ne marchait pas : chacun ouvrait sa partie et attendait l'autre sans fin (signalé par le joueur) | Corrigé dans la deuxième petite mise à jour de la 0.23 : la dernière partie ouverte rejoint la première (`Defis._twin`, `Recre._twin`). Essai à deux « ensemble » |
| Une invitation se perdait si la maison mettait longtemps à s'ouvrir, et la suivante n'arrivait qu'une minute et demie plus tard | Corrigé dans la deuxième petite mise à jour de la 0.23 : `Defis._offers`, `Defis._join`. L'essai « ensemble » gèle l'ouverture pendant cinq secondes |
| Au manoir, on ne voyait pas les tirs des autres joueurs (signalé par le joueur) | Corrigé dans la deuxième petite mise à jour de la 0.23 : `Donjon.tell_shot`, `OmbresManoir.shot_of` ; leurs étoiles sont bleues |
| Au fond de la mer, on traversait les objets par-dessus, et l'on butait loin d'eux sur les côtés (signalé par le joueur) | Corrigé dans la deuxième petite mise à jour de la 0.23 : la vraie forme de chaque objet (`data/abysses_solides.json`, `AbysseWalk.hold_at`), essai `t_abysses` |
| À vélo, à trottinette, en skateboard et en rollers, on se penchait vers l'extérieur des virages, depuis la 0.5 | Corrigé dans la deuxième petite mise à jour de la 0.23 : `Monture._lean`, essai `t_penche` |
| Au retour de la ville dans une partie privée, les habitants de la ville calculaient avec le plan de l'île, pas encore montée : erreurs dans le journal, rien de visible | Corrigé dans la deuxième petite mise à jour de la 0.23 : `Habitants.between` |
| Un habitant arrêté devant le kiosque de la récré prenait le bouton : « Parler » au lieu de « Jouer » (vu par l'essai de la ville, sur Android virtuel) | Corrigé dans la deuxième petite mise à jour de la 0.23 : le comptoir passe devant (`Recre.load_world`), essai `t_kiosque_devant` |
| En ville, casser un rocher du parc provoquait une erreur et rien ne tombait (vu par le joueur au hasard, graine 71) | Corrigé en 0.21 : `Pickups._loot()` |
| Courrier, histoires, mairie, musée : « Jour 20913 » au lieu de la date | Corrigé en 0.21 : `Saison.when` et `Saison.brief` |
| La canne à pêche pointait derrière la tête, la hache et la pioche frappaient en l'air (présent depuis le début, vu sur les photos du bateau) | Corrigé dans la 0.21 : `scripts/characters/poignet.gd`, essai `t_poignet` |
| Quand on montrait une prise, le panneau qui la nomme passait devant | Corrigé dans la 0.21 : la prise est plus grande et au milieu de l'image, sous le panneau (`Main.celebrate`) |
| Sur huit sièges, le personnage flottait de 16 à 27 cm | Corrigé dans la 0.21 (essai `t_sieges`) |
| Les plus gros poissons demandaient parfois plus d'une minute et demie | Corrigé dans la 0.21 : nouveau réglage du combat (`Peche`) |
| Dans une partie privée, des étapes de quêtes réussies par un ami ne comptaient pas pour l'île | Corrigé dans la 0.21 : tous les compteurs utiles voyagent (`Avancee.counters`, essai `t_compteurs`) |
| Sur une grève, « Pêcher » et « Prendre la mer » se disputaient le bouton | Trouvé et corrigé avant la sortie de la 0.21 : la coque compte, pas son centre (`Navigation._reach`) |
| Un insecte posé près de la fontaine cachait « Boire » (trouvé par l'essai « aventures ») | Corrigé dans la 0.19 : quand un insecte prend le bouton, ce que l'on ferait sans lui reste proposé à côté (`Insectes._under`, étape `ventre` du parcours) |
| Deux marchands de Belle-Étoile montaient sur scène avec le groupe | Corrigé dans la 0.19 : les musiciens, les clients et les commandes sont des habitants sans magasin (`Citadins.keeper`) |
| Au Monde des Nuages, les plumes et les autres objets étaient trop petits (signalé le 28 décembre) | Corrigé dans la 0.19 : trois à quatre fois plus gros, cercle de lumière dessous, visibles de jour comme de nuit |
| Les cœurs de vie de la grande cage se voyaient mal (signalé le 28 décembre) | Corrigé dans la 0.18 : deux fois plus gros, et au-dessus de la tête quand on est touché |
| Sur le grand quai, « Pêcher » s'affichait partout, et au milieu la ligne traversait les planches (signalé le 28 décembre) | Corrigé dans la 0.17 : il faut de l'eau libre à moins de 1,4 m, rien au-dessus (quai, ponton, pont, paquebot) ; étape `quai` du parcours |
| Au Monde des Nuages, on tombait dans le vide et on restait coincé (signalé le 28 décembre) | Corrigé dans la 0.17. Avec la combinaison, le vide passait pour une berge : on descendait sous les nuages près du magasin et du gros coussin (`WalkMap._swim_ok`, `IslandData.abyss`). Du haut de la colline, 24 sauts menaient à plus de 50 m de détour et 31 à un rebord sans issue : `Player._comes_back` les refuse. En dernier recours, `Nuages._lift` remonte le joueur. Contrôle de tous les bords, de tous les sauts, de tous les lieux et de tous les ponts : `tests/bords.tscn` ; en jeu : étape `vide` |
| Le pont arc-en-ciel partait d'un rebord au pied de la colline : l'îlot de Cendre était coupé du reste | Corrigé dans la 0.17 : il part du haut, au bout du chemin (`tools/art/nuages.py`) |
| Devant un arbre, le bouton restait sur « Secouer » alors qu'on regardait un habitant ; au comptoir, il visait parfois le client d'à côté | Corrigé dans la 0.17 : `Interactions.best`, priorité du marchand dans `habitants.gd` |
| Quatre petits panneaux blancs flottaient au bord des îlots | Corrigé dans la 0.17 : des chutes de lumière mal placées, enlevées |
| Les gouttes d'arc-en-ciel étaient posées hors du monde à l'arrivée, et n'apparaissaient qu'à la demi-heure suivante | Corrigé dans la 0.17 : elles sont posées une fois les chemins calculés (`Nuages.world_ready`) ; l'essai vérifie qu'on peut y aller à pied |
| À plusieurs, quand les deux téléphones n'étaient pas au même jour, l'heure de l'ami rejoignait celle de l'hôte trop lentement | Corrigé dans la 0.17 : `Clock.follow` se cale d'un seul coup ; les demi-heures se comptent en temps universel (`Clock.world`) |
| Falaises modelées en dents de scie, rives crénelées, cascades en lamelles | Refait dans la 0.14 (essais `t_relief`, `t_modeler`) |
| Pointes de rocher devant la maison et rives pointues près d'un pont (capture du 28 décembre) | Corrigé dans la 0.14.1. Le pinceau ne pouvait pas toucher le sol collé à une maison ou à un pont : il y restait des bouts de falaise d'un ou deux points, que le nouveau dessin étirait en pics. `scripts/world/rabot.gd` les retire une fois par partie, puis à la fin de chaque geste ; le pinceau a maintenant le droit de ramener ces restes au niveau de la maison (essai `t_rabot` : 126 gestes au hasard, aucun pic, tout s'annule) |
| Sans filet, un insecte posé sur un tronc cachait « Couper du bois » : l'arbre ne donnait rien (trouvé par l'essai « histoire ») | Corrigé dans la 0.14.1 : toutes les actions de l'arbre restent proposées à côté (`Insectes.extras`, étape `arbres` du parcours) |
| Un bouton d'action secondaire se perdait si l'action changeait pendant l'appui (insecte qui s'envole, habitant qui marche) ; près de l'eau, « Pêcher » ne répondait pas à côté d'un habitant (trouvé par l'essai « histoire ») | Corrigé dans la 0.15 : la liste attend que le doigt se relève, un bouton toujours proposé reste le même, et l'action vise ce que l'on voyait. Essai : `arbres`, l'insecte s'envole sous le doigt |
| Boules, étoile et guirlande suspendues dans le vide quand le grand sapin s'efface devant la caméra | Corrigé dans la 0.14.1 : elles s'effacent avec lui |
| Rond transparent autour du personnage derrière une maison, un arbre ou un objet (28 décembre) | Retiré dans la 0.15, à la demande du propriétaire : tout reste plein. La caméra connaît le volume de chaque bâtiment (`data/volumes.json`, fabriqué par `tools/art/volumes.py`) et se redresse pour passer au-dessus des toits (`CameraRig._over_roofs`) ; contre un immeuble trop haut, elle reste du côté du joueur. Un arbre ou un meuble ne s'efface, en entier, que s'il colle à l'objectif. Essais `t_vue_degagee`, `t_camera_toits`, `t_meubles_pleins`, étape `meubles` du parcours |
| Zoom à deux doigts qui laissait la caméra trop près ou trop loin | Retiré en promenade dans la 0.14.1, à la demande du propriétaire |
| En construction, le doigt pouvait prendre une lampe dont le haut passait derrière la caméra au lieu de l'objet touché | Corrigé dans la 0.14 (étape `demandes`) |
| Le logo du courrier restait à l'ancienne place quand on déplaçait la boîte | Corrigé dans la 0.14 |
| Un bâtiment devant la caméra se couvrait de points | Corrigé dans la 0.14 : il s'ouvre d'un bloc |
| Traits d'ombre sur le sol des magasins, neige collée aux falaises | Corrigé dans la 0.14 |
| « Un ponton bloque le passage » en posant un objet dehors | Règle retirée dans la 0.14 |
| En ville, un jeu trafiqué qui animait la rencontre pouvait changer le niveau, les outils ou les quêtes d'un autre joueur, et faire dire n'importe quoi aux habitants | Trouvé avant toute version publiée, corrigé dans la 0.10 (essai `intrus`) |
| Le rappel de quête prenait parfois deux à quatre fois trop de hauteur après un changement de texte | Corrigé dans la 0.10 (essai `t_rappel`) |
| Une bulle de texte pouvait passer derrière le rappel de quête ou les boutons du haut | Corrigé dans la 0.10 (essai `t_bulles`) |
| À la fête, les bulles des habitants se couvraient ; une nouvelle pouvait cacher la fin du rappel de quête | Corrigé dans la 0.10 : trois conversations lisibles à la fois, jamais l'une sur l'autre, et la nouvelle se place à droite du rappel |
| Quitter le jeu pendant qu'une île se chargeait laissait un calcul en route | Corrigé dans la 0.10 : il se termine d'abord |
| Un arbre ou une maison pouvait manquer à l'image quand on le découvrait juste à la distance où sa version simple prend le relais (présent depuis la 0.2) | Corrigé dans la 0.10 : les deux versions se recouvrent (essai `t_deux_versions`) |
| Environ un visiteur sur dix arrivait invisible : il était entré dans une boutique avant d'avoir planté sa tente (présent dans la 0.9) | Corrigé dans la 0.10 : il attend devant sa tente |
| « Parler » pouvait disparaître sous le doigt quand un habitant marchait | Corrigé dans la 0.10 : la touche reste jusqu'à ce qu'il soit vraiment parti |
| En revenant d'une île à plusieurs au titre, la partie solo pouvait gagner quelques piécettes toute seule | Corrigé dans la 0.10 : rien ne vit pendant que l'île se remonte |
| Des habitants flottaient, assis dans le vide, quand leur siège avait disparu ou n'était pas encore affiché (présent dans la 0.8.0) | Corrigé dans la 0.8.1 : un habitant ne s'assoit que sur un siège réservé et présent |
| À la mairie, le bouton ouvrait les dossiers au lieu de parler à Aubin | Corrigé dans la 0.8.1 |
| Un bouton de fiche pouvait dépasser du bas de la fenêtre | Corrigé dans la 0.8.1 |
| Le succès « Par ici » était donné d'avance, grâce aux chemins du village | Corrigé avant toute version publiée |
| Arrêt brutal, rare, pendant le chargement d'une île : deux cœurs du téléphone lisaient le même plan des chemins (présent de la 0.5 à la 0.7) | Corrigé dans la 0.8 : le calcul se fait sur une copie |
| Fruits perdus si une tente se montait pendant qu'ils tombaient d'un arbre (présent dans la 0.7) | Corrigé dans la 0.8 |
| Rejoindre un ami depuis un téléphone lent : un seul appel sans réponse, et le jeu renonçait | Corrigé dans la 0.8 : trois appels |
| Escaliers de la cave et du grenier : le bouton montrait un pantalon et un tee-shirt | Corrigé dans la 0.8 |
| Jouets d'intérieur rangés dans l'onglet « Jardin » de l'établi | Corrigé dans la 0.8 : onglet « Jeux » |
| Chez un ami, un objet ramassé pouvait disparaître au lieu d'arriver dans le sac, surtout sur un téléphone qui peine (présent dans la 0.6) | Corrigé dans la 0.7 : l'accord de l'hôte et la nouvelle « ce n'est plus sur l'île » arrivaient dans la même image |
| Un ami qui a seulement le droit de ramasser ne pouvait pas éteindre une lampe (présent dans la 0.6) | Corrigé dans la 0.7 |
| Toucher un buisson, une chaise ou un rocher serré entre deux obstacles : le personnage s'approchait, puis rien (présent dans la 0.6) | Corrigé dans la 0.7 : il cherche par quel côté passer |
| Pancarte et lampes du décor d'une fête : boutons sans effet (présent dans la 0.6) | Corrigé dans la 0.7 : la pancarte donne la règle du jour |
| « Écouter », au kiosque à musique : bouton sans effet (présent dans la 0.5 et la 0.6) | Corrigé dans la 0.7 : on y choisit l'air que l'on veut |
| Arrêt d'une demi-seconde à l'ouverture d'une fête, au lever du jour ou quand un habitant partait loin | Corrigé dans la 0.7 : trajets calculés cinq fois plus vite, herbe refaite par petits morceaux |
| Un habitant en marche s'éloignait pendant qu'on touchait « Parler » | Corrigé dans la 0.7 : il s'arrête un instant et se tourne vers le joueur |
| Un pont posé en biais n'était pas emprunté par la marche automatique | Corrigé dans la 0.7 |
| Un endroit où l'on était resté coincé restait interdit à la marche automatique jusqu'au redémarrage, parfois tout un pont | Corrigé dans la 0.7 : il se rouvre au bout de six secondes, et un habitant n'arrête plus personne |
| Avec cinq réponses possibles, le dernier bouton couvrait la réplique | Corrigé dans la 0.7 |
| En « Très grande » taille de texte : répliques coupées, noms hors de la carte ; le réglage n'agissait sur les dialogues qu'au lancement suivant | Corrigé dans la 0.7 |
| Une bonne nouvelle pouvait s'afficher par-dessus les réponses d'un dialogue | Corrigé dans la 0.7 : elle attend la fin de la conversation |
| En construction, la caméra plongeait au ras du sol quand on passait derrière une falaise | Corrigé dans la 0.7 : elle garde sa distance et se redresse (essai `t_camera_chantier`, 1 500 endroits) |
| Un meuble, une tente ou un poteau de pièce pouvait cacher le joueur ou remplir l'écran | Corrigé dans la 0.7 : il laisse voir à travers, comme les arbres et les maisons |
| Dans une grande pièce, caméra levée, le bord du fond étoilé se voyait | Corrigé dans la 0.7 |
| Pendant un dialogue sur la place, un autre habitant pouvait passer devant la caméra | Corrigé dans la 0.7 : le cadrage évite la foule, et un passant qui gêne encore s'efface le temps de la conversation |
| Au pied d'une falaise ou d'un mur, la caméra qui montre une trouvaille pouvait se retrouver dedans | Corrigé dans la 0.7 : elle choisit un côté libre (essai `t_plans_degages`, 900 endroits) |
| Ombres coupées : personnages, meubles et arbres semblaient flotter au-dessus du sol | Corrigé dans la 0.7 : ombres douces au pied de chaque chose (`scripts/world/taches.gd`) |
| Une longue-vue posée face à une maison ne montrait que son mur | Corrigé dans la 0.7 : elle regarde vers l'horizon libre, ou par-dessus les toits |
| Revenir au menu avec des amis sur l'île les renvoyait chez eux sans prévenir | Corrigé dans la 0.7 : le jeu demande confirmation |
| Course en solo injuste sur un téléphone lent : le chronomètre allait plus vite que le personnage | Corrigé dans la 0.7 |
| Nuages coupés net au nord du ciel, et étirés tout en haut | Corrigé dans la 0.7 |
| Rayures d'ombre sur les toits ronds | Corrigé dans la 0.7 |
| Sable et objets clairs brûlés par le soleil, image plus sombre sans ombres | Corrigé dans la 0.7 |
| Personnage caché par une falaise ou par un arbre collé à la caméra | Corrigé dans la 0.7 |
| Le train de nuages traversait le belvédère et ses promeneurs | Corrigé dans la 0.7 : il vole haut et ne descend que devant la gare |
| Musique coupée en changeant vite de lieu | Corrigé dans la 0.7 |
| Papillons sous la neige, lucioles sous la pluie | Corrigé dans la 0.7 |
| Un geste (« Coucou », joie) cachait la main derrière la tête | Corrigé dans la 0.7 |
| Fermeture brutale en quittant, après une fenêtre de fichiers d'Android | Corrigé dans la 0.7, avant toute version publiée |
| En revenant d'une île commune au menu, sa vraie partie pouvait reprendre au jour de l'autre | Corrigé dans la 0.6, avant toute version publiée |
| Chez un ami, « annuler » s'effaçait aussitôt après chaque pose | Corrigé dans la 0.6, avant toute version publiée |
| Deux amis arrivés en même temps ne se voyaient pas | Corrigé dans la 0.6, avant toute version publiée |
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
- Île terminée (34 bâtiments, 16 habitants dehors, 500 objets), qualité économique : 277 000 triangles et 340 appels de dessin en moyenne, 645 000 et 623 au plus, vers les bords chargés de bâtiments. Une île neuve : 200 000 à 240 000. La ville : 173 000 en moyenne, 290 000 au plus.

## Décisions techniques

| Décision | Raison |
|---|---|
| Temps réel partout ; la nature a son propre rythme, le tour de trente minutes | Demande du 28 décembre : « je veux que le jeu soit tout le temps en temps réel ». S'il fallait attendre le lendemain pour chaque arbre, une quête de dix bûches durerait des jours |
| La nuit, on sonne et le marchand ouvre | Beaucoup de joueurs jouent le soir : aucun magasin ne doit les bloquer |
| Les essais règlent la montre du jeu sur un jour fixe (lundi 5 avril 2027) | Un essai donne le même résultat quel que soit le jour où on le lance |
| Godot 4.7.2, rendu Compatibility (OpenGL ES 3) | Le plus large choix de téléphones, fabrication sans licence |
| Déplacements sans moteur physique (`scripts/world/walk_map.gd`) | Même résultat sur le téléphone et sur un futur serveur |
| Contenu en JSON (`data/`) | Ajouter un objet, une tenue ou un habitant sans toucher au code |
| Un module par sujet (`scripts/systemes`) | Pêche, potager ou missions se modifient sans risque pour le reste |
| Météo, stocks et trouvailles tirés d'une graine et du jour | Même résultat sur deux téléphones, et la sauvegarde reste petite |
| Tout ce qui appartient à l'île est dans `state.world` | C'est ce bloc, et lui seul, qu'un ami visitera |
| Multijoueur sans serveur : le téléphone de l'hôte décide de tout ce qui touche son île (`scripts/systemes/partage.gd`) | Demande du 22 décembre. Un ami demande, l'hôte vérifie, puis tout le monde voit le résultat |
| Seules les différences voyagent (`scripts/net/rustine.gd`) | Quel que soit le système qui modifie l'île, les autres téléphones reçoivent ce qui a changé et rien d'autre |
| Tout message reçu est contrôlé (`scripts/net/protocole.gd`) | Un jeu modifié ne peut ni voler, ni construire sans droit, ni faire planter l'hôte. Il peut en revanche tricher sur son propre sac : personne ne le vérifie sans serveur |
| Pas de compte : la partie se copie dans un fichier que le joueur garde où il veut (`scripts/core/fichiers.gd`) | Rien à collecter ni à protéger ; le jeu ne voit que le fichier choisi |
| Le code famille n'est gardé que sous forme d'empreinte | Le lire dans le téléphone ne donne pas le code |
| Total de lumière calculé dans `shaders/soft_light.gdshaderinc` | Le moteur mobile additionne autrement avec et sans ombres : une seule formule donne la même image |
| Modèles, textures et sons fabriqués par programme (`tools/art`) | Originalité garantie, tout peut être refait ou ajusté |
| Trois versions des végétaux : proche, lointaine, ombre | Deux fois moins de triangles pour la même image |
| Sans ombres portées, l'ombre des choses immobiles est une seule petite image que le sol consulte | Aucun dessin de plus à faire ; elle se recalcule en 10 ms quand on pose ou retire quelque chose |
| Seuls les meubles qui gênent la vue passent à la matière percée | Percer empêche les téléphones d'aller vite : les autres meubles gardent la matière pleine |
| Identifiant d'application neutre (`com.delfynsmagie.ile.prototype`) | Le nom du jeu peut changer sans perdre les parties ni casser les mises à jour |
| Nom du jeu écrit une seule fois (`project.godot`) | Le logo, l'écran titre et l'APK le reprennent |
| Clé de signature de test publique | Les mises à jour s'installent par-dessus. La version de magasin aura une clé secrète |
| Mise en téléchargement (Releases) à la main, ou automatique si la variable `PUBLIER` du dépôt vaut `oui` | Décision réservée au propriétaire du dépôt |
| L'annonce d'une version lit seulement l'adresse de renvoi de GitHub | Pas de limite de demandes, rien à analyser ; l'adresse du fichier est toujours la nôtre |

## Où se trouve quoi

- `scripts/main.gd` : enchaînement du jeu (titre, création, jeu, dialogues, maison, sauvegarde).
- `scripts/core` : partie, horloge, saisons, dialogues, réglages, son.
- `scripts/systemes` : construction, météo, habitants, villageois (`residents.gd`), hache (`bucheron.gd`), photo, potager, pêche, insectes, fouilles, missions, courrier, commerce, musée, fêtes, voyages, véhicules, progrès, guide.
- `scripts/net` : liaison entre téléphones, recherche des îles proches, protocole, différences, amis affichés, échanges.
- `scripts/world` : île, bâtiments, objets posés, ramassage, déplacements, lumière, effets, pièces.
- `scripts/characters` : joueur, habitants, visages, animations.
- `scripts/ui` : écrans.
- `data` : contenu ; `tools/contenu` fabrique les textes, `tools/art` les modèles et les sons.

## Prochaines étapes


1. Par le propriétaire : essai sur de vrais téléphones, dont la grande ville à deux, sur le même Wi-Fi puis par internet ; compte Google Play (`docs/PUBLICATION.md`).
2. Selon ces essais : réglages de fluidité, puis d'autres langues ou des nouveautés.
