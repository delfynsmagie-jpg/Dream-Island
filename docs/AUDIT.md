# Audit complet du jeu, version 0.27

Demande du propriétaire, le 1er janvier : un contrôle intégral du jeu en dix points, avec les réparations faites directement, sans rien casser de ce qui marche. Ce document dit ce qui a été regardé, ce qui a été réparé, et ce que je ne peux pas vérifier d'ici.

Le jeu est fait avec Godot 4.7.2 (pas Unity). J'ai gardé ce moteur : le refaire dans un autre aurait voulu dire repartir de zéro et perdre les parties en cours, sans rien gagner sur un téléphone.

## Comment le contrôle a été fait

| Contrôle | Ce qu'il fait | Résultat |
|---|---|---|
| Lecture automatique du code | Les 429 scripts du jeu (132 000 lignes) se compilent sans erreur ; recherche des boucles sans fin, des divisions par zéro, des listes vides, des fichiers mal lus, du code jamais utilisé | 0 erreur ; 8 restes inutiles enlevés ; une boucle rendue sûre |
| Règles du jeu (`tests/unites.gd`) | Contenu, sauvegarde, terrain, commerce, quêtes, réseau, langues, accès à chaque objet | 191 444 vérifications, 0 échec |
| Chaque chose que l'on peut toucher (`tests/audit.gd`, `quoi=actions`) | Sur l'île, dans ses 32 pièces, en ville et dans ses 27 lieux, sur les cinq îles et dans les nuages : on s'en approche à pied, on la touche, et l'on vérifie que la main revient | 749 choses essayées dans 66 lieux, 0 blocage, 0 bouton sans effet |
| Chaque bouton de chaque fenêtre (`quoi=boutons`) | Touché deux fois de suite, comme un doigt qui tremble, puis retour au jeu | 740 boutons, 0 échec. Trois idées du jour n'avaient pas d'image : corrigé |
| Des heures de jeu en boucle (`quoi=duree`) | On surveille ce qui s'accumule en mémoire | Trente minutes de boucles en accéléré : au plus 3 éléments et 0,4 Mo de plus par passage. Rien ne s'accumule |
| Messages absurdes | Pendant chacun des 26 jeux de la ville, un faux joueur envoie 4 800 messages faux, trop longs ou abîmés, qu'il mène la partie ou non | 249 600 messages, aucune partie bloquée ; une faute corrigée (labyrinthe) |
| Partie complète sur Android 14 virtuel | 34 téléphones virtuels jouent chacun une partie du jeu, avec de vrais touchers | 2 525 contrôles, 0 échec, aucune erreur du moteur. Les 1 458 photos d'une passe complète ont été regardées une par une |
| À plusieurs, sur GitHub | 17 lots de scènes, de deux à vingt joueurs | 2 204 contrôles, 0 échec. Images figées pendant ces parties : 1 011 avant les réparations, 5 après, celles que l'essai provoque exprès |
| Anciennes parties | Reprise de parties enregistrées par les versions 0.3 à 0.26 | 53 parties reprises, rien de perdu |

## Les dix points

### 1. Le moteur de jeu : marcher, sauter, nager, conduire, agir

*Regardé* : les 749 choses que l'on peut toucher, les véhicules, la nage et la plongée, les sauts, les jeux, les quêtes, et un joueur imaginaire qui suit l'aventure du premier matin à la dernière nuit.

*Réparé*
- Sur une île bien remplie, lâcher une maison sur une autre figeait l'image jusqu'à treize secondes, un meuble ou un rocher, deux secondes. Il faut maintenant une demi-seconde au plus, et l'objet suit le doigt sans saccade (`Chantier._close_to`).
- On ne redescendait pas de la terrasse de la piscine par les côtés, et l'on restait bloqué devant les modules du skatepark (`walk_map.gd`, `skatepark.gd`).
- Une plateforme se quitte de tous les côtés, dans tout le jeu.
- On tire en courant au stade. On sert au restaurant en s'approchant, sans bouton.
- « Parler » disparaissait quand un trésor était enterré à côté de la personne (`PAR_TERRE`).
- Se baigner restait « en cours » si l'on était emmené ailleurs, et plus rien ne répondait.
- Le voleur du jeu « Qui a volé le chapeau ? » pouvait chercher une cachette sans fin : sa recherche a maintenant une limite.
- En construction, la vue s'arrêtait aux bords de l'ancienne île : plus du tiers des terres était hors d'atteinte (`IslandData.TERRE`).
- « Tout enlever » et « Remettre comme avant » figeaient l'image plusieurs secondes sur la grande île (`WalkMap.build_aside`).
- Un port lâché loin d'une plage glissait parfois hors de l'image, et le bouton vert se dérobait sous le doigt.
- « Me guider » ne montrait aucun chemin pour pêcher, boire ou plonger tant que l'on n'était pas déjà au bord de l'eau : il y mène maintenant, d'où que l'on soit. Et l'on boit aussi au lac.
- Au skatepark, la caméra était tenue par le jeu et tournait toute seule : c'est maintenant celle du joueur, et le manche suit ce que l'on voit.

### 2. Le monde : l'île, la ville, les autres îles

*Regardé* : chaque arbre, rocher, maison et objet est au sol, accessible, et rien n'est l'un dans l'autre ; des centaines de gestes au hasard dans « Modeler l'île » ; chaque bâtiment et chaque port déplacé partout.

*Réparé*
- Modeler : plus de puits au bord de l'eau, de mottes, de piquets de terre, d'éclats de roche, de sable à la verticale, ni d'eau en l'air. Une cascade tombe d'un seul coup dans son bassin.
- Un arbre tout près d'une falaise que l'on vient de tailler pouvait flotter à soixante centimètres : il suit le sol jusqu'au dernier changement.
- Ce qui se ramasse par terre suit le sol remodelé, et ne reste plus au fond d'une rivière toute neuve.
- Une rue qui suivait un port déplacé pouvait passer dans l'eau ou dans la roche : elle les contourne.
- Au départ de la régate, un bateau pouvait toucher les flotteurs d'un aéroport construit sur cette côte : la ligne de départ se place là où l'eau est libre (`Regate._free_line`).
- Chaque endroit de l'île se charge par morceaux ; les dessins du sol sont à la bonne taille pour chaque île.

### 3. À plusieurs

*Regardé* : 17 lots de scènes, à deux, trois, cinq, six, douze et vingt joueurs : visites, parties privées, tous les donjons, toutes les courses, les jeux de la ville, les coupures de réseau, les départs et les retours. 249 600 messages absurdes envoyés pendant les jeux.

*Réparé*
- **La recherche d'amis sur le Wi-Fi figeait l'image, d'une seconde et demie à trois secondes**, chez celui qui reçoit comme chez celui qui cherche. C'était là depuis les toutes premières versions à plusieurs, et cela expliquait bien des choses : des fruits perdus, un objet refusé, une fin d'histoire qui n'arrivait pas. Le système refuse d'envoyer plus d'environ 250 appels d'un coup vers des adresses vides, et le jeu attendait. Il les répartit maintenant, et n'attend plus jamais (`Recherche._call`, essai `t_recherche`).
- Chez un ami au téléphone lent, ramasser pouvait être refusé parce que son téléphone nous croyait encore loin ; et un refus pouvait quand même donner les fruits. Il regarde maintenant la dernière position reçue, patiente un instant, et un refus ne donne rien (`Partage._grant`, `Partage._answer`).
- Certains jours, le grand labyrinthe demandait jusqu'à quatorze secondes de calcul en s'ouvrant : au plus un cinquième de seconde maintenant (`Dedale._furnish`).
- Un message abîmé pouvait arrêter le labyrinthe ; trois autres jeux les lisaient sans les vérifier.
- À la lumière de minuit, un ami dont la lumière n'était pas encore allumée restait derrière : il part toujours avec les autres.
- La grande ville accueille vingt joueurs au lieu de douze, avec des places gardées pour les amis, et l'on change de ville tous ensemble quand elle est pleine.
- Un ami qui modèle le sol ou bouge une maison pendant que tu tiens une forme : ta forme en tient compte aussitôt.

### 4. Les sauvegardes et le serveur

*Regardé* : des parties de toutes les versions rouvertes dans celle-ci, des fichiers coupés, mélangés ou abîmés exprès ; le serveur (ville, classement, marché, Concours des Îles, grand chantier, Galerie) essayé avec de bonnes et de mauvaises demandes.

*Réparé*
- À l'ouverture, le jeu relit toute la partie et répare ce qu'une ancienne version avait abîmé (`core/reparer.gd`).
- Une partie commencée est recadrée sur la nouvelle grande île, sans qu'aucune case ne bouge (`Monde.recadrer`).
- Le serveur annonce son numéro d'édition : on sait s'il est à jour.

*Comment c'est protégé* : la partie est écrite en deux exemplaires, avec une somme de contrôle. Le serveur ne croit jamais un prix, un score ou un nom envoyé par un téléphone sans le vérifier.

### 5. Les images

*Regardé* : les photos des 34 téléphones virtuels, une par une ; tous les modèles de dos ; chaque caméra de chaque pièce.

*Réparé*
- La scène de concert et cinquante autres modèles étaient creux de dos.
- Un toit pouvait remplir l'écran, et le Grand Soleil des nuages se mettait devant nous : ils s'effacent le temps de passer.
- La caméra tournait toute seule près des bâtiments : elle ne bouge plus que sous ton doigt.
- Les arcs de la Boule à Neige coupaient la vue du joueur.
- Une maison qui s'efface devant la caméra restait parfois à moitié visible, et laissait un cadre sombre sur le sol : tout part ensemble, puis revient (`Degage`, `sol.gdshader`).
- Les enseignes étaient creuses de dos : une bande brune flottait au-dessus des portes. Elles ont un dos en bois.
- Dans les jeux de la ville, les noms des joueurs s'écrivaient par-dessus les scores : ils passent derrière.
- Un mot d'aide au-dessus du manche pouvait être coupé au bord de l'écran.
- Chez Maître Rébus, le symbole à trouver était parfois une plume qui n'existait pas : l'énigme ne montrait rien. Trois idées du jour n'avaient pas d'image non plus. Une image manquante fait maintenant échouer tous les essais.
- La caméra ne peut plus se perdre si on lui demande de montrer un endroit disparu.
- La lave, la porte du Palais de glace et le tour de chaque pièce ont été refaits.

### 6. La vitesse

*Mesuré sur la même machine, avec l'île terminée (34 bâtiments, 16 habitants, 500 objets)*

| | 0.26 | 0.27 |
|---|---|---|
| Taille de l'île | 9 950 m² | 16 790 m² |
| Triangles à dessiner sur l'île, en moyenne / au plus | 262 000 / 623 000 | 277 000 / 645 000 |
| Appels de dessin sur l'île, en moyenne / au plus | 305 / 624 | 340 / 623 |
| Triangles à dessiner en ville, en moyenne / au plus | 151 000 / 267 000 | 173 000 / 290 000 |
| Calcul de chaque image | pareil | pareil |

Un geste dans « Modeler l'île » prenait jusqu'à 2,5 secondes avant mes réparations ; il prend maintenant 0,2 à 0,9 seconde.

- La mémoire ne monte pas avec le temps : après des dizaines d'allers et retours entre l'île, la ville, les nuages et les pièces, elle reste au même niveau.
- Le jeu baisse tout seul la finesse de l'image quand un téléphone peine, puis la remonte.

### 7. Les écrans et les boutons

*Regardé* : les 740 boutons de toutes les fenêtres ; les textes de toutes les fenêtres, en trois langues, aux trois tailles de texte, du téléphone très allongé à la tablette.

*Réparé*
- Le carnet et le téléphone se répétaient : chaque page est à un seul endroit.
- La croix de tous les défis répond de nouveau au doigt.
- « Jours sur l'île » comptait des tours de trente minutes : il compte de vrais jours.
- Deux phrases trop vagues ont été réécrites.

### 8. Le son

*Regardé* : chaque bruitage et chaque musique cités par le jeu existent. Les 214 fichiers ont été écoutés par le calcul : aucun n'est abîmé, aucun n'est muet, aucun ne sature. Les quatre volumes se règlent à part. Sur iPhone, le son se réveille au premier toucher.

Rien à réparer.

### 9. La sécurité

*Regardé* : ce qu'un téléphone peut envoyer aux autres ou au serveur ; les droits d'un ami en visite ; la chaîne d'achat, avec un faux magasin ; aucun mot de passe ni clé dans le code public.

- Un ami en visite ne prend et ne déplace rien sans ton autorisation, même avec un jeu modifié.
- Tout ce que l'on reçoit est borné : taille, nombre, position, mots.
- Aucun achat n'est simulé : la caisse reste fermée (« Bientôt ») tant que le compte Google Play n'existe pas.

### 10. Les appareils

- Android 7 et plus, 32 et 64 bits. iPhone : par le lien, dans Safari.
- Essayé sur un Android 14 virtuel, en entier. Écrans de 4:3 à 21:9.
- Français, anglais, espagnol : 15 731 phrases, aucune ne manque.
- Sur iPhone, *réparé* : en démarrant, la page gardait le jeu deux fois en mémoire, et c'est le moment où un téléphone la ferme le plus facilement. Elle ne le garde plus qu'une fois. Mesuré dans Safari : 1 477 Mo au pire moment avec la 0.26, 1 157 Mo avec la 0.27 (`outils_web/ranger.py`).
- La version iPhone a été jouée trois fois : dans le Safari d'un Mac, le même moteur que celui d'un iPhone (44 contrôles) ; avec l'application, sur un iPhone SE virtuel (30 contrôles, très lentement) ; et dans un navigateur, pour les quatorze maisons de la ville, les terres du nord, le volcan, la glace et le stade (483 contrôles). Aucun défaut du jeu.

## Ce que je ne peux pas vérifier d'ici

Ce qui demande un vrai appareil ou une décision, et que je ne peux donc pas corriger tout seul :

- **Un vrai téléphone Android.** Les images par seconde, la chaleur et la batterie n'ont jamais été mesurées sur un vrai téléphone.
- **Un vrai iPhone.** Le lien n'est essayé que dans des navigateurs d'ordinateur. Un ami du propriétaire n'entendait pas le son dans une version précédente : il faut lui redemander. Le fichier IPA n'a jamais été installé.
- **Deux vrais téléphones par internet**, chacun chez soi. Tous mes essais à plusieurs se font entre des programmes, avec une copie du serveur.
- **Un vrai paiement.** Il faut un compte Google Play, ouvert par un adulte (25 dollars, une seule fois).
- **Tricher sur sa propre partie.** Un joueur qui modifie son téléphone peut s'ajouter des objets chez lui. Il ne peut rien voler aux autres, et le classement borne ce qu'il envoie.
- **Android qui recrée l'application pendant qu'elle se charge** : elle se ferme, et il suffit de la rouvrir. Cela vient du moteur.
- **Le tout premier lancement** est plus long que les suivants : le téléphone prépare les images une fois pour toutes.
