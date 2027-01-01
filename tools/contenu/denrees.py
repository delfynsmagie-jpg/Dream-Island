#!/usr/bin/env python3
"""Ce qui se vend au marche des joueurs, et sa valeur : la meme table pour le serveur (serveur/src/denrees.json) que dans le jeu.

python3 tools/contenu/denrees.py      Le jeu calcule la sienne d'apres ses fiches (Marche.goods) ; un petit essai verifie que les deux sont pareilles."""
import json
import os

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
TYPES = ("legume", "fruit", "plante", "produit", "plat")      # voir Marche.TYPES
o = json.load(open(os.path.join(R, "data", "objets.json"), encoding="utf-8"))
d = {k: int(v["valeur"]) for k, v in sorted(o.items()) if isinstance(v, dict) and v.get("type") in TYPES and int(v.get("valeur") or 0) > 0}
json.dump(d, open(os.path.join(R, "serveur", "src", "denrees.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
print(len(d), "denrees")
