"""Le Circuit Etincelle dans les listes du jeu : succes, objectifs, noms. Peut se relancer sans rien changer.

Usage : python3 tools/contenu/circuit.py
"""
import json
import os

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")


def lire(n): return json.load(open(os.path.join(D, n), encoding="utf-8"))


def ecrire(n, d, **k): json.dump(d, open(os.path.join(D, n), "w", encoding="utf-8"), ensure_ascii=False, **(k or dict(indent=1)))


# --- succes : les trois courses comptent ensemble, puis chacune a les siens
S = lire("succes.json")
S["roller_1"]["desc"], S["roller_2"]["desc"], S["roller_3"]["desc"] = "Finir 3 courses au Circuit Étincelle.", "Gagner 5 courses au Circuit Étincelle.", "Gagner 40 courses au Circuit Étincelle."
NEUFS = [
    ("auto_1", "Pied au plancher", "Gagner une course de voitures.", "voiture", "stat:victoires_voiture", 1, 200, ""),
    ("auto_2", "Vingt-cinq drapeaux", "Gagner 25 courses de voitures.", "voiture", "stat:victoires_voiture", 25, 1500, "As du volant"),
    ("auto_3", "Cent fois premier", "Gagner 100 courses de voitures. La voiture de course est à toi.", "voiture", "stat:victoires_voiture", 100, 3000, "Légende du volant"),
    ("derape_1", "Toujours de travers", "Réussir 50 dérapages.", "derapage", "stat:derapages", 50, 600, "Roi de la glisse"),
    ("moto_1", "Premier rugissement", "Gagner une course de motos.", "moto", "stat:victoires_moto", 1, 200, ""),
    ("moto_2", "La terreur du canyon", "Gagner 25 courses de motos.", "moto", "stat:victoires_moto", 25, 1500, "Terreur du canyon"),
    ("moto_3", "Cent fois première", "Gagner 100 courses de motos. La moto de course est à toi.", "moto", "stat:victoires_moto", 100, 3000, "Légende du guidon"),
    ("figure_1", "La tête en bas", "Réussir 50 figures à moto.", "moto", "stat:figures", 50, 600, "Acrobate"),
]
for i, nom, desc, ic, mesure, n, songes, titre in NEUFS: S[i] = dict(nom=nom, desc=desc, icone=ic, mesure=mesure, n=n, songes=songes, titre=titre)
ecrire("succes.json", S)

# --- objectifs du jour et de la semaine
O = lire("objectifs.json")
CHANGE = {"Finir {n} course(s) de rollers": "Finir {n} course(s) au circuit", "Finir {n} courses de rollers": "Finir {n} courses au circuit", "Ramasser {n} étoiles sur la piste de rollers": "Ramasser {n} étoiles pendant les courses"}


def tour(o):
    if isinstance(o, str): return CHANGE.get(o, o)
    if isinstance(o, list): return [tour(x) for x in o]
    if isinstance(o, dict): return {k: tour(v) for k, v in o.items()}
    return o


ecrire("objectifs.json", tour(O))

# --- les noms
M = lire("meubles.json"); M["objets"]["portail_rollers"].update(nom="Portail du circuit", desc="De l'autre côté, ça roule. En rollers, en voiture ou à moto."); ecrire("meubles.json", M)
W = lire("wardrobe.json"); n = 0
for w in W["items"]:
    if w.get("verrou") == "Chez Rustine, à la Piste Étincelle": w["verrou"] = "Chez Rustine, au Circuit Étincelle"; n += 1
ecrire("wardrobe.json", W, separators=(",", ":"))
print("circuit :", len(NEUFS), "succes,", n, "vetements")
