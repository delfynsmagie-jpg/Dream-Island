# Recevoir les nouvelles versions sans rien supprimer

Une nouvelle version s'installe toujours par-dessus l'ancienne : même identifiant, même signature. La partie, les réglages et les photos restent en place. Il ne faut jamais désinstaller le jeu.

## 1. Mettre les versions en ligne toutes seules (une seule fois, par le propriétaire du dépôt)

Sur le site github.com, connecté avec le compte du dépôt :

1. ouvrir https://github.com/delfynsmagie-jpg/Dream-Island/settings/variables/actions (ou : Settings, Secrets and variables, Actions, onglet Variables) ;
2. toucher « New repository variable » ;
3. Name : `PUBLIER`
4. Value : `oui`
5. toucher « Add variable ».

À partir de là, chaque version dont tous les essais sont verts devient téléchargeable dans l'onglet Releases. L'APK est alors publique : toute personne qui a l'adresse peut la télécharger. Pour arrêter, supprimer la variable.

Sans cette variable, rien ne se publie. On peut aussi publier à la main : Actions, « APK Android », « Run workflow ».

## 2. Sur chaque téléphone

**Le plus simple.** L'écran titre du jeu affiche « Version … disponible ». On touche, le navigateur télécharge le fichier, on l'ouvre, on installe. (Réglages, Infos : « Chercher maintenant », ou couper l'annonce.)

**Le plus automatique.** L'application libre [Obtainium](https://github.com/ImranR98/Obtainium/releases) surveille le dépôt et installe les nouvelles versions :

1. installer Obtainium ;
2. « Ajouter une application » ;
3. coller `https://github.com/delfynsmagie-jpg/Dream-Island` et toucher « Ajouter », puis « Installer ».

Obtainium regarde toutes les six heures. Avec Android 12 ou plus récent, la mise à jour se fait en silence une fois que le jeu a été installé ou mis à jour par Obtainium ; avant Android 12, une notification demande de confirmer.

## 3. Avec Google Play, plus tard

Le magasin met à jour tout seul. Cette version-là ne contient pas l'annonce de l'écran titre (réglage `magasin` de `export_presets.cfg`). Étapes : `docs/PUBLICATION.md`.

## Côté technique

- `scripts/net/mise_a_jour.gd` : une demande HEAD à `github.com/…/releases/latest`, au plus toutes les six heures, sur l'écran titre. La réponse contient seulement un numéro ; l'adresse du fichier est toujours construite avec notre dépôt.
- `.github/workflows/apk.yml`, travail `publication` ; texte de la version : première partie de `docs/NOUVEAUTES.md`.
- Deux versions qui jouent ensemble doivent avoir les trois mêmes premiers nombres.
