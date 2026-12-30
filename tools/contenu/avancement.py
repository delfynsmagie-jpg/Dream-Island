"""Les plus grands nombres possibles dans data/avancement.json, puis la meme table pour le serveur du classement, avec la liste des
gros mots. Les nombres viennent du jeu lui-meme : on lance l'essai t_avancement, et on lui donne son journal.

Usage : python3 tools/contenu/avancement.py <journal de t_avancement>
"""
import json
import os
import re
import shutil
import sys

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
p = os.path.join(R, "data", "avancement.json"); d = json.load(open(p, encoding="utf-8"))
vu = dict(re.findall(r"(\w+) : \d+ au plus dans la table, (\d+) dans le jeu", open(sys.argv[1], encoding="utf-8", errors="replace").read())) if len(sys.argv) > 1 else {}
for s in d["sortes"]: s["max"] = int(vu.get(s["id"], s["max"]))
json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
for n in ("avancement.json", "filtre.json"): shutil.copy(os.path.join(R, "data", n), os.path.join(R, "serveur", "src", n))
print({s["id"]: s["max"] for s in d["sortes"]}, "total", sum(s["max"] * s["pts"] for s in d["sortes"]))
