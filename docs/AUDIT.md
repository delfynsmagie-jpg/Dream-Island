# Audit complet du jeu, version 0.27

Demande du propriétaire, le 1er janvier : un contrôle intégral du jeu en dix points, avec les réparations faites directement, sans rien casser de ce qui marche. Ce document dit ce qui a été regardé, ce qui a été réparé, et ce que je ne peux pas vérifier d'ici.

Le jeu est fait avec Godot 4.7.2 (pas Unity). J'ai gardé ce moteur : le refaire dans un autre aurait voulu dire repartir de zéro et perdre les parties en cours, sans rien gagner sur un téléphone.

## Comment le contrôle a été fait

| Contrôle | Ce qu'il fait | Résultat |
|---|---|---|
| Lecture automatique du code | Les 429 scripts du jeu (132 000 lignes) se compilent sans erreur ; recherche des boucles sans fin, des divisions par zéro, des listes vides, des fichiers mal lus, du code jamais utilisé | 0 erreur ; 8 restes inutiles enlevés ; une boucle rendue sûre |
| Règles du jeu (`tests/unites.gd`) | Contenu, sauvegarde, terrain, commerce, quêtes, réseau, langues, accès à chaque objet | @UNITES@ |
| Chaque chose que l'on peut toucher (`tests/audit.gd`, `quoi=actions`) | Sur l'île, dans ses 32 pièces, en ville et dans ses 27 lieux, sur les cinq îles et dans les nuages : on s'en approche à pied, on la touche, et l'on vérifie que la main revient | 752 choses dans 66 lieux, 0 blocage, 0 bouton sans effet |
| Chaque bouton de chaque fenêtre (`quoi=boutons`) | Touché deux fois de suite, comme un doigt qui tremble, puis retour au jeu | @BOUTONS@ |
| Des heures de jeu en boucle (`quoi=duree`) | On surveille ce qui s'accumule en mémoire | @DUREE@ |
| Messages absurdes | Pendant chacun des 26 jeux de la ville, un faux joueur envoie 4 800 messages faux, trop longs ou abîmés, qu'il mène la partie ou non | 249 600 messages, aucune partie bloquée ; une faute corrigée (labyrinthe) |
| Partie complète sur Android 14 virtuel | 34 téléphones virtuels jouent chacun une partie du jeu, avec de vrais touchers | @EMULATEURS@ |
| À plusieurs, sur GitHub | 17 lots de scènes, de deux à vingt joueurs | @DUOS@ |
| Anciennes parties | Reprise de parties enregistrées par les versions 0.3 à 0.26 | @REPRISE@ |

## Les dix points

@POINTS@

## Ce que je ne peux pas vérifier d'ici

@LIMITES@
