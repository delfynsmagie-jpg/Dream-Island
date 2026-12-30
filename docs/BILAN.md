# Bilan de la version 0.22

Ce que demandait le cahier des charges du 29 décembre : un jeu contrôlé de bout en bout, une vraie boutique avec des paiements sûrs, trois qualités d'image. Et toutes les demandes faites ce jour-là, dans une seule version.

## Problèmes trouvés et corrigés

| Problème | Ce qui se passait | Correction |
|---|---|---|
| Double achat | Deux touchers très rapides sur « L'adopter » payaient deux compagnons | Une fenêtre qui s'ouvre ou se ferme ne se touche plus, et un toucher en écho ne compte pas (`Panneau._glaze`, `Bouton._echo`) |
| Objet impossible à ramasser | Posé contre un panneau, il ne répondait pas | `Interactions.POSES` |
| Bouton retour d'Android | Sans effet devant la garde-robe et chez le coiffeur | `Main` |
| Lampe et registre introuvables | Cachés par un autre bouton | Ils ont leur propre bouton (`Main._beside`) |
| Mémoire qui montait | 424 meubles restaient en mémoire à chaque tour des pièces | 6 au plus (`Lots._untie`) |
| iPhone muet | Aucun son, pour personne | Le son démarre au premier toucher (`outils_web/page.html`), et la mémoire des musiques est limitée à 140 Mo (`outils_web/ranger.py`) |
| Poissons qui disparaissaient | En montant sur le bateau ou en descendant | Le banc est gardé (`Peche`) |
| Invitations perdues | Une deuxième partie lancée dans les 90 secondes n'était annoncée à personne | Chaque nouvelle partie prévient (`invite_recre.gd`) |
| Textes trop longs | Treize fenêtres jamais essayées en « Très grande » taille : titres coupés, boutons hors du cadre | Tailles et mises en page souples (`Tuile`, `Bouton`, `galerie_panel.gd`) |
| Boutons clairs illisibles | Du blanc sur du sable | Encre foncée sur les couleurs claires (`Bouton.pill`) |
| Mauvais conseil | « Réglages, Image » : cette page s'appelle « Graphismes » | Le bon nom |
| Geste interrompu | La petite scène d'arrivée d'un visiteur coupait ce qu'on faisait | Elle attend que les mains soient libres |

Trouvés dans les nouveautés, avant que quiconque y joue : la caméra traversait la Galerie et l'aéroport ; la fumée de l'îlot provoquait une erreur une fois la maison partie ; un boxeur qui quittait la partie en plein coup provoquait une erreur ; des carrés noirs entouraient les compagnons lumineux dans leur portrait ; un nombre disparaissait d'une phrase en anglais ; changer de langue en pleine partie vidait les panneaux des magasins, coupait le nom de l'action et traduisait le prénom du compagnon ; un jour de marché, à midi passé, une boutique ouverte pouvait être vide, son marchand encore en chemin ; le titre de la salle cachait la figure du Baron, au manoir. Deux blocages possibles aussi, très rares : nourrir son compagnon, ou dormir chez un ami, au moment précis où la partie se coupe.

## Fonctionnalités ajoutées

- **Galerie des Merveilles** : 57 articles en cinq rayons, essayage gratuit, historique, restauration, contrôle parental.
- **Paiements** : Google Play, vérifiés par le petit serveur, qui signe un reçu. Un achat ne se verse qu'une fois. La caisse est fermée tant que le compte Google Play n'existe pas.
- **Trois qualités d'image** : Économique, Normal, Ultra, avec un conseil selon le téléphone.
- **Trois langues** : français, anglais, espagnol.
- **Sur l'île** : marché, marchands qui rentrent chez eux, or et outils dorés, musée agrandi, cabane des visiteurs au bord de l'eau, « Modeler l'île » refait, reprise dans sa maison.
- **En mer et dans les airs** : trois poissons géants, pêche à bord, bateau que l'on siffle, Îlot aux Énigmes, bateau de marchandises, aéroport, avion et hélicoptère.
- **À Belle-Étoile** : arène, manoir et son boss, grand parcours.
- **Partout** : heure, temps et saison en direct sur les cartes ; bouton Discord.

Le détail de chaque point est dans `docs/SUIVI.md`, et celui de la boutique dans `docs/GALERIE.md`.

## Fichiers

822 fichiers ajoutés ou modifiés depuis la 0.21, dont plus de la moitié sont des modèles, des images et des icônes. Les principaux :

| Partie | Fichiers |
|---|---|
| Galerie et paiements | `scripts/core/galerie.gd`, `scripts/net/caisse.gd`, `scripts/systemes/merveilles.gd`, `scripts/ui/galerie_panel.gd`, `scripts/world/lieu_galerie.gd`, `etalage.gd`, `data/galerie.json`, `serveur/src/galerie.js` |
| Qualités d'image | `scripts/core/settings.gd`, `appareil.gd`, `scripts/ui/reglages.gd` |
| Langues | `scripts/core/langue.gd`, `data/langues/`, `tools/langues/` |
| Vie du village | `scripts/systemes/marchands.gd`, `visiteurs.gd`, `scripts/world/formes.gd`, `salle_musee.gd` |
| Mer et airs | `scripts/systemes/peche.gd`, `navigation.gd`, `enigmes.gd`, `regate.gd`, `cargo.gd`, `vol.gd`, `mission_vol.gd` |
| Défis de la ville | `scripts/defis/`, `scripts/systemes/defis.gd` |
| iPhone | `outils_web/page.html`, `ranger.py`, `ecoute.mjs` |
| Essais | `tests/audit.gd`, `caisse.gd`, `langue.gd`, `fermeture.gd`, et tous les anciens complétés |

Aucune fonctionnalité n'a été retirée, sauf deux changements demandés : la gare des nuages ne mène plus qu'aux nuages, les trois îles se prennent au port ; et les quatre niveaux d'image sont devenus trois. Les parties commencées continuent.

## Essais

| Essai | Résultat |
|---|---|
| Règles du jeu, sauvegarde, prix, langues, caméra (`tests/unites.gd`) | 172 739 vérifications, 0 échec |
| Tout le jeu, en français, joué par douze téléphones Android virtuels | 1 188 contrôles, 0 échec, aucune erreur du moteur |
| Un treizième joue à deux avec un ordinateur, puis en ville par le vrai serveur ; un quatorzième touche à tout au hasard | Réussi |
| Tout le jeu, en anglais puis en espagnol, sur ordinateur | Aucune phrase restée en français |
| À plusieurs, de deux à cinq joueurs, avec coupures, triche et réseau lent | 36 scènes, 0 échec |
| Achats, avec un faux magasin et le vrai code du serveur | 90 vérifications, 0 échec |
| Boutons touchés deux fois très vite, dans toutes les fenêtres | 320 boutons |
| Parties commencées avec la 0.21 | 3 parties reprises, rien de perdu |
| Textes, en trois langues et trois tailles | 45 513 textes, 0 qui dépasse |
| Son de la version iPhone, dans un navigateur | Le son sort |

## Ce qui n'a pas pu être essayé

- **Un vrai achat.** Il faut le compte Google Play. Tout le reste de la chaîne est essayé avec un faux magasin.
- **Un vrai téléphone.** La fluidité, la chauffe et la batterie se jugent en jouant. Le jeu conseille une qualité, et s'allège tout seul s'il peine.
- **Le son sur un vrai iPhone**, depuis la correction : à demander à l'ami qui joue dessus.
- **Le fichier IPA** : jamais installé sur un vrai iPhone. Le lien web suffit pour jouer.

## Ce qui demande quelqu'un

1. **Pour ouvrir la caisse** : un adulte crée un compte développeur Google Play (25 dollars, une fois), puis range une clé dans GitHub. Les étapes sont dans `docs/GALERIE.md`. D'ici là, les boutons disent « Bientôt », et tout se regarde et s'essaie gratuitement.
2. **Les maisons encore vides de Belle-Étoile** : le propriétaire décidera de ce qu'il y met.
3. **D'autres langues** (allemand, italien, portugais) : à la demande.
