#!/usr/bin/env python3
"""Ce que la 0.27 annonce sur l'écran titre (data/neuf.json). Les maisons de la ville ont leurs fiches dans tools/art/maisons*.py."""
import json
import os

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
LIGNES = [
    ["maison", "Quatorze maisons de jeux", "Bowling, mini-golf, patinoire, danse, enquête, cuisine en folie… Toutes les maisons vides de la grande ville ont ouvert. Seul ou avec tes amis.", "#e0679a"],
    ["passeport", "Un passeport à tampons", "Un tampon par maison visitée. Au quatorzième, la ville te donne sa clé d'or.", "#8f7be0"],
    ["chrono", "Le grand panneau", "À l'entrée de la ville : l'heure, ce qui est ouvert, ce qui commence bientôt, et un bouton pour y aller.", "#4FA8D8"],
    ["ile", "Ton île a encore grandi", "Une grande prairie derrière la falaise, un lac, un petit bois, et deux côtes plus larges. Rien de ce que tu avais posé n'a bougé.", "#63b98d"],
    ["construire", "Tout se déplace", "Boutiques, mairie, pont, ports : mets-les où tu veux. « Tout enlever » range tous tes objets d'un coup, et on peut revenir en arrière.", "#F0955A"],
    ["manger", "Au restaurant, tu cuisines pour de vrai", "Coupe, mélange, fais cuire. Puis approche-toi du client : il est servi.", "#f0705e"],
    ["skateboard", "Le skatepark est libre", "Arrive en roulant, saute et enchaîne les figures. À pied, on te prête une planche.", "#6CC29A"],
    ["camera", "La caméra ne bouge plus toute seule", "C'est toi qui la tournes. Si un bâtiment cache ton personnage, il s'efface.", "#5b6fe0"],
    ["ballon", "Le ballon d'or", "Gagne cinquante matchs au stade, et il est à toi : tu peux le sortir sur ton île.", "#F2B134"],
    ["equipe", "Jusqu'à vingt dans la grande ville", "Et si la ville est pleine, on change de ville tous ensemble.", "#a98bea"],
]

if __name__ == "__main__":
    with open(os.path.join(D, "neuf.json"), "w", encoding="utf-8") as f:
        json.dump({"version": "0.27", "lignes": LIGNES}, f, ensure_ascii=False, indent=1)
    print("0.27 :", len(LIGNES), "nouveautés annoncées")
