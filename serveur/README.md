# Le petit serveur d'Island Crossing

Il permet à des joueurs qui ne sont pas sur le même Wi-Fi de se retrouver, dans la grande ville ou dans une partie privée, et il garde les parties privées ouvertes. Sans lui, tout cela marche encore, sur le même Wi-Fi seulement.

## Ce qu'il fait

- Il met jusqu'à vingt joueurs dans la même ville, puis il en ouvre une autre. Il garde quatre places pour les amis de ceux qui y sont déjà.
- Il fait passer leurs messages d'un téléphone à l'autre, sans les lire.
- Pour une partie privée, il garde la dernière copie de l'île (1,2 Mo au plus), rangée sous un nom calculé à partir de son code, et la rend à celui qui a ce code. Personne n'y est venu depuis 200 jours : elle s'efface.
- Il ne garde ni adresse, ni message, ni partie solo, et n'écrit aucun journal.
- Il tient la caisse de la Galerie des Merveilles : il demande à Google si un achat est vrai, et signe un reçu (voir `docs/GALERIE.md`). Il garde pour cela le numéro de commande et le reçu, sous un numéro de compte tiré au hasard. Ni nom, ni carte.

- Il tient le classement mondial, pour ceux qui l'ont demandé : le nom du personnage, son niveau, son avancement et ses points, sous un numéro tiré au hasard. Il compte les points lui-même, avec la même table que le jeu (`src/avancement.json`), refuse les noms qui ne vont pas, et cache un nom que trois joueurs ont signalé. On s'en va d'un geste : la ligne s'efface. Une ligne que personne n'a mise à jour depuis 400 jours s'efface aussi.

- Il tient le concours de la plus belle île, pour celles que l'on y inscrit : une copie de l'île, sans rien de personnel, gardée le temps de la semaine, et les cœurs qu'elle reçoit.
- Il tient le marché des joueurs (`src/marche.js`) : ce que chacun pose sur son étal, à quel prix, et les colis qui attendent leur destinataire. Les prix sont bornés par `src/denrees.json`, la même table que le jeu. Ce qui n'est pas vendu en cinq jours revient à son propriétaire, et un colis reçu s'efface. On n'écrit rien : ni message, ni nom d'objet. Le nom du personnage ne reste que tant qu'il y a quelque chose sur son étal.

- Il tient le grand chantier de la ville (`src/chantier.js`) : ce que chacun apporte au monument que toute la ville bâtit, avec une limite par jour et par personne, et les noms de ceux qui ont le plus donné. Un nom que trois joueurs ont signalé n'est plus montré.

Le jeu, lui, vérifie tout ce qu'il reçoit : un autre joueur ne peut toucher ni à la partie, ni à l'île, ni au sac de personne. En ville, on se parle seulement avec des phrases toutes faites.

## L'installer (une fois)

Il tourne chez Cloudflare, avec l'offre gratuite. Deux façons de faire, au choix.

**Avec une clé, sans relier Cloudflare à GitHub**

1. Chez Cloudflare, créer une clé d'accès (« API token ») avec deux droits seulement : modifier les Workers (`Workers Scripts : Edit`) et lire les réglages du compte (`Account Settings : Read`).
2. Dans ce dépôt GitHub : Settings, Secrets and variables, Actions, New repository secret. Nom : `CLOUDFLARE`. Contenu : la clé. Elle ne s'écrit nulle part ailleurs.
3. À chaque changement de ce dossier, GitHub installe le serveur, puis l'essaie (`installer.sh`). L'adresse est écrite à la fin de son travail « Serveur des rencontres ».

**Avec le bouton de Cloudflare**

1. Toucher ce bouton, puis suivre les étapes (compte Cloudflare et compte GitHub) :

   [![Installer sur Cloudflare](https://deploy.workers.cloudflare.com/button)](https://deploy.workers.cloudflare.com/?url=https://github.com/delfynsmagie-jpg/Dream-Island/tree/main/serveur)

2. À la fin, Cloudflare donne une adresse qui ressemble à `https://island-crossing-ville.quelque-chose.workers.dev`.

L'adresse se note ensuite dans le jeu, dans `data/serveur.json`, sous cette forme : `"ville": "wss://island-crossing-ville.quelque-chose.workers.dev/ville"`. Les rencontres par internet apparaissent alors dans la version suivante.

L'adresse n'est pas un secret : chaque téléphone qui a le jeu la connaît. La clé, elle, reste dans les secrets du dépôt ; une fois le serveur installé, on peut la supprimer sans l'arrêter.

Depuis un ordinateur, `npm install` puis `npx wrangler deploy` dans ce dossier font la même chose.

## Ce que ça coûte

Rien avec l'offre gratuite de Cloudflare. Elle a une limite par jour, remise à zéro à minuit (heure universelle) : environ une journée entière d'une ville animée. Au-delà, les rencontres par internet s'arrêtent jusqu'au lendemain, sans facture, et le jeu continue sur le Wi-Fi.

## Le fermer

Dans Cloudflare, page du Worker, réglages, variables : mettre `OUVERT` à `non`. Les rencontres par internet se ferment aussitôt pour tout le monde. Supprimer le Worker a le même effet.

## L'essayer sur un ordinateur

```
npm install
npx wrangler dev --port 8787
node essai/essai.mjs
node essai/galerie.mjs     # la caisse, avec un faux Google ; il lance son propre serveur
node essai/articles.mjs
node essai/classement.mjs  # le classement mondial ; il lance aussi son propre serveur
node essai/expo.mjs        # le concours des îles
node essai/marche.mjs      # le marché des joueurs
```

Puis, avec le jeu : `godot --headless --path .. res://tests/duo.tscn -- role=hote scene=ville relais=ws://127.0.0.1:8787/ville …`
