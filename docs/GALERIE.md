# La Galerie des Merveilles : la boutique et sa caisse

La boutique est finie et ouverte aux visites : on entre, on parle à Opaline, on regarde les 57 articles en 3D, on les essaie sur soi. **La caisse, elle, est fermée** : le bouton dit « Bientôt ». Elle s'ouvrira quand le jeu sera sur Google Play. Cette page dit comment, dans l'ordre.

## Ce qui est fait

| | |
|---|---|
| Le bâtiment, la salle, Opaline, cinq rayons, 57 articles | fait, essayé |
| Essayer sur soi, aperçu en 3D, filtres, historique, « Retrouver mes achats » | fait, essayé |
| Question avant chaque achat, code d'un adulte, plafond du mois, achats fermés | fait, essayé |
| Paiement par Google Play, vérifié par notre serveur, reçu signé | fait, essayé avec un **faux** magasin et un **faux** Google |
| Un vrai paiement | **jamais essayé** : il faut d'abord le compte Google Play |

## Comment un achat se passe

1. Le joueur touche « Acheter ». Le jeu demande s'il est sûr, prix écrit, puis le code d'un adulte.
2. Google Play ouvre sa fenêtre et encaisse. Le jeu ne voit ni nom, ni carte.
3. Le téléphone envoie le reçu de Google à notre serveur. Le serveur demande à Google si c'est vrai.
4. Le serveur signe un reçu à nous. Le jeu vérifie la signature. Sans elle, rien n'est donné.
5. L'article arrive. Le serveur le dit à Google. Sans cette réponse, Google rembourserait au bout de trois jours.

Ce qui est prévu : pas de réseau, jeu fermé au mauvais moment, paiement en attente, achat annulé, remboursement, même reçu montré deux fois, reçu trafiqué, reçu de quelqu'un d'autre, nouveau téléphone, serveur ou Google en panne. Chaque cas a son essai : `serveur/essai/galerie.mjs` (35) et `tests/caisse.gd` (46).

## Ouvrir la caisse

Tout se fait avec le compte Google Play du propriétaire. Aucune clé ne s'écrit dans une conversation, dans un message ou dans un fichier du dépôt : seulement dans les secrets de GitHub (Settings, Secrets and variables, Actions).

1. **Créer le compte développeur Google Play**, puis l'application, avec le nom de paquet `com.delfynsmagie.ile`. Voir `docs/PUBLICATION.md`.
2. **Créer le profil de paiement** (Play Console, Paramètres, Profil de paiement). Google y verse l'argent des ventes.
3. **Envoyer une première version** : GitHub, Actions, « Google Play ». Le module de paiement s'ajoute tout seul. Mettre le fichier dans un test interne.
4. **Créer un compte de service** (Google Cloud, IAM, Comptes de service, clé JSON), puis l'inviter dans Play Console, Utilisateurs et autorisations, avec trois droits : voir les données financières, gérer les commandes, gérer la présence sur le Play Store.
5. **Ranger le contenu du fichier JSON** dans un secret GitHub nommé `GOOGLE_PLAY_COMPTE`.
6. **Créer les 57 articles** : GitHub, Actions, « Articles du Google Play ». Une première fois sans cocher la case, pour relire la liste ; une seconde fois en la cochant.
7. **Relancer** GitHub, Actions, « Serveur des rencontres ». Son compte rendu finit par `CAISSE ouverte=true` et `CLE_PUBLIQUE …`.
8. **Noter la clé publique dans le jeu**, dans `data/serveur.json`, à la ligne `"galerie"`, puis refaire l'étape 3. Cette clé n'est pas un secret : elle sert au jeu à reconnaître un vrai reçu.
9. **Essayer avec un testeur de licence** (Play Console, Paramètres, Test de licence) : Google montre alors de faux moyens de paiement. Essayer un article, un pack, une annulation, un paiement lent, puis réinstaller le jeu et toucher « Retrouver mes achats ».
10. Ouvrir au public.

Tant qu'il manque une seule de ces étapes, le bouton dit « Bientôt » : le jeu ne fait jamais semblant de vendre.

## Fermer la caisse

- Pour tout le monde, tout de suite : Cloudflare, page du Worker, variables, `GALERIE` = `non`. Ce qui est acheté reste à chacun.
- Sur un téléphone : Réglages, Famille, « Achats dans la Galerie des Merveilles ».

## Changer un prix ou ajouter un article

Tout est dans `tools/contenu/galerie.py`. Il écrit `data/galerie.json` et la liste du serveur. Relancer ensuite « Articles du Google Play ». Ne jamais réutiliser l'identifiant d'un article retiré : Google le garde pour toujours.

## Sur iPhone et dans un navigateur

On visite, on essaie, on n'achète pas. Vendre sur iPhone demande un compte Apple payant et le système d'achats d'Apple : rien n'est commencé.

## Règles gardées

- Tout le jeu se joue sans payer. Les articles sont jolis ; aucun ne rend plus fort.
- Les piécettes s'achètent, mais elles se gagnent aussi en jouant, et rien ne réclame de payer.
- Aucun tirage au sort, aucune offre qui presse, aucun compte à rebours.
- Un adulte peut fermer la caisse, demander son code à chaque fois, et fixer un plafond.
