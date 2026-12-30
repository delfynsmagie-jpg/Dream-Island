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

Trouvés dans les nouveautés, avant que quiconque y joue : la caméra traversait la Galerie et l'aéroport ; la fumée de l'îlot provoquait une erreur une fois la maison partie ; un boxeur qui quittait la partie en plein coup provoquait une erreur ; des carrés noirs entouraient les compagnons lumineux dans leur portrait ; un nombre disparaissait d'une phrase en anglais.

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
