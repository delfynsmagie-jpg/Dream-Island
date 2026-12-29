"""L'or et les outils dores : fiches, recettes, succes. Se relance sans rien doubler.
  python3 tools/contenu/dorures.py"""
import json, os

D = os.path.join(os.path.dirname(__file__), "..", "..", "data")
lire = lambda n: json.load(open(os.path.join(D, n), encoding="utf-8"))
def ecrire(n, d): open(os.path.join(D, n), "w", encoding="utf-8").write(json.dumps(d, ensure_ascii=False, indent=1))

O, R, S = lire("objets.json"), lire("recettes.json"), lire("succes.json")
O["minerai"].update(nom="Minerai de cuivre", desc="Un caillou qui a avalé un coucher de soleil.")
O["or"] = dict(nom="Pépite d'or", type="matiere", valeur=160, mesh="or", glb="or", desc="Rare, lourde, et contente qu'on l'ait trouvée.", genre="f")
OUTILS = {      # nom, or, reste, mot
    "hache": ("Hache dorée", 8, {"bois": 4}, "Elle ne s'use jamais. L'arbre, lui, se sent flatté.", "f"),
    "pioche": ("Pioche dorée", 10, {"bois": 4}, "Elle ne s'use jamais. Les cailloux s'écartent sur son passage.", "f"),
    "pelle": ("Pelle dorée", 8, {"bois": 4}, "Elle ne s'use jamais. Les vers de terre font la queue pour la voir.", "f"),
    "canne": ("Canne à pêche dorée", 8, {"branche": 4, "fibre": 4}, "Elle ne s'use jamais. Le poisson se dit que ça doit être important.", "f"),
    "filet": ("Filet doré", 8, {"branche": 4, "fibre": 6}, "Il ne s'use jamais. Les papillons y entrent par curiosité.", "m"),
    "arrosoir": ("Arrosoir doré", 6, {"argile": 4}, "Il ne s'use jamais. Il pleut chic.", "m"),
}
for k, (nom, n, mat, mot, g) in OUTILS.items():
    O[k + "_or"] = dict(nom=nom, type="outil", valeur=400, mesh=k + "_or", glb="or", desc=mot, genre=g, dore=k)
    R[k + "_or"] = dict(mat={"or": n, **mat}, niv=3, n=1, lieu="etabli")
S["or_1"] = dict(nom="Ça brille !", desc="Trouver une première pépite d'or.", icone="pioche", mesure="stat:pepites", n=1, songes=100, titre="")
S["or_2"] = dict(nom="La main dorée", desc="Fabriquer un outil doré.", icone="marteau", mesure="stat:outils_or", n=1, songes=400, titre="")
S["or_3"] = dict(nom="Tout ce qui brille", desc="Fabriquer les six outils dorés.", icone="marteau", mesure="stat:outils_or", n=6, songes=2500, titre="Main d'or")
ecrire("objets.json", O); ecrire("recettes.json", R); ecrire("succes.json", S); print(len(O), len(R), len(S))
