# Publier sur Google Play

Ce que le propriétaire du jeu doit faire lui-même, et ce qui est déjà prêt. Règles vérifiées le 23 décembre 2026 ; achats, le 30 décembre.

## Le nom

Le jeu s'appelle *World of Living Lands* depuis la 0.14.1 ; avant, c'était *Island Crossing*, nom déjà pris par un autre jeu mobile et trop proche d'une marque connue. Recherche du 28 décembre 2026 : aucun jeu trouvé sous ce nom exact. « Living Lands » seul sert déjà ailleurs : un petit jeu de rôle sur itch.io, et le nom d'une région dans le jeu *Avowed*. Avant de créer la fiche, on peut vérifier les marques déposées sur https://data.inpi.fr et https://www.tmdn.org/tmview.

Le nom s'écrit à un seul endroit, `config/name` dans `project.godot`. Le logo est celui donné par le propriétaire le 29 décembre (`tools/art/source/logo_proprietaire.png`) : `python tools/art/logo.py` le remet au propre et fabrique toutes les icônes. Si le nom change, il faut une nouvelle image. Ne changent jamais : l'identifiant de l'application, qui garde les parties en cours ; le fichier `island-crossing.apk`, que cherchent les versions déjà installées ; l'adresse du petit serveur.

## Étapes

1. **Compte développeur** sur https://play.google.com/console : 25 dollars, une seule fois, avec une pièce d'identité. Il faut être majeur.
2. **Clé d'envoi.** Une clé secrète prouve que les mises à jour viennent de toi. Elle ne doit jamais être mise dans ce dépôt, qui est public. Sur un ordinateur :
   `keytool -genkeypair -v -keystore envoi.jks -alias envoi -keyalg RSA -keysize 4096 -validity 10000`
   Garde le fichier et le mot de passe à deux endroits. La clé `outils_android/cle_de_test.keystore` est publique : elle ne sert qu'aux essais.
3. **Paquet AAB.** Range la clé dans les secrets du dépôt (Settings, Secrets and variables, Actions) : `CLE_ENVOI` (le fichier, converti en base64), `CLE_ENVOI_ALIAS`, `CLE_ENVOI_MOT_DE_PASSE`. Puis onglet Actions, « Google Play », « Run workflow ». Le fichier `island-crossing.aab` est à récupérer en bas de la page.
4. **Fiche du jeu** : textes et images ci-dessous, formulaires plus bas.
5. **Test fermé** : un compte personnel récent doit faire tester le jeu par au moins 12 personnes inscrites 14 jours de suite avant de pouvoir publier pour tous. Un compte d'entreprise n'y est pas obligé.
6. **Demande de mise en production**, puis examen par Google.

Déjà en règle : Android 16 visé (API 36, obligatoire depuis le 31 août 2026), pages mémoire de 16 Ko, versions 32 et 64 bits.

## Textes de la fiche

**Nom (30 caractères au plus)** : World of Living Lands

**Description courte (80 au plus)** : Bâtis ton île, accueille des habitants, pêche, décore, et joue à 5 en Wi-Fi.

**Description complète**

> Tu te réveilles sur une petite île, devant une maison au toit en bonnet de nuit. À toi d'en faire ton chez-toi.
>
> CONSTRUIS. Pose tes meubles, trace des chemins, creuse une rivière, élève une falaise. Agrandis ta maison pièce par pièce.
>
> ACCUEILLE. Onze commerçants et quinze villageois possibles, chacun avec ses horaires, ses manies et son histoire. Un visiteur débarque chaque semaine : restera-t-il ?
>
> EXPLORE. Pêche, papillons, fossiles, potager, recettes. Quatre saisons, sept temps, un musée à remplir et des îles rêvées à visiter.
>
> PARS EN VILLE. Un paquebot t'emmène à Belle-Étoile : des boutiques, une grande roue, un palais des jeux, 22 citadins à rencontrer et une fête chaque soir.
>
> ROULE. Skateboard, rollers, trottinette ou vélo, dans la couleur de ton choix.
>
> PARTAGE. Jusqu'à cinq amis sur la même île, chacun sur son téléphone, sur le même Wi-Fi ou un partage de connexion. Courses, chasse aux étoiles, concours de décoration.
>
> Pas de compte, pas de publicité, pas d'internet obligatoire. Tout se joue sans payer. L'île ne se fâche pas quand on l'oublie.

**Catégorie** : Jeux, Simulation. **Mots-clés** : île, décoration, habitants, détente, hors ligne.

**Politique de confidentialité** : https://github.com/delfynsmagie-jpg/Dream-Island/blob/main/docs/CONFIDENTIALITE.md

**Images** : dossier `docs/boutique` (icône 512 × 512, bannière 1024 × 500, captures 1920 × 1080).

## Formulaires

| Question | Réponse |
|---|---|
| Sécurité des données | Collecté : historique des achats (reçus de Google), seulement si l'on achète, sans lien avec une identité, pour rendre les articles. Rien d'autre n'est collecté, rien n'est partagé |
| Publicité | Non |
| Achats intégrés | Oui, de 0,50 € à 100 € par article (docs/GALERIE.md) |
| Accès réservé (identifiant, mot de passe) | Non, tout est ouvert |
| Classification (questionnaire IARC) | Ni violence, ni peur, ni jeu d'argent. Interaction entre joueurs : oui, seulement à proximité, avec messages filtrés |
| Public visé | À choisir. Inclure les moins de 13 ans soumet le jeu au règlement « Familles » de Google ; il est compatible, mais l'examen est plus long |

## Argent

La Galerie des Merveilles vend 57 articles : cinquante de 0,50 € à 5 €, et sept packs de piécettes, de 1 € à 100 €. Sa caisse est fermée tant que le propriétaire ne l'a pas ouverte : tout est dans `docs/GALERIE.md`.

Règles gardées : tout le jeu se joue sans payer, aucun article ne rend plus fort, prix en euros, aucun tirage au sort, aucune offre à durée limitée, aucun rappel qui pousse à acheter, un code d'adulte avant chaque achat. Google prend une part sur chaque vente. Vendre fait du propriétaire un vendeur : il doit déclarer ces revenus, et un mineur ne peut pas signer ce contrat lui-même.

## iPhone

Le jeu n'a pas été essayé sur iPhone. Il faudrait un Mac, un compte Apple payant chaque année et des essais sur un vrai appareil.
