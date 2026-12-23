"""Rythme de la partie : a quel niveau s'ouvre chaque chose. A relancer apres meubles.py, reliques.py ou livres.py.

Les fiches d'objets sont ecrites avec une progression lente (1 a 30) ; ce script les ramene au rythme du jeu,
ou l'essentiel (outils, peche, construction, falaises, boutiques, musee) s'ouvre pendant la premiere heure.
Une marque « rythme » dans chaque fichier evite de le faire deux fois.
"""
import json
import os

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
TOT = [0, 1, 1, 2, 2, 2, 3, 3, 4, 5, 5, 6, 6, 7, 8, 8, 9, 10, 10, 11, 12, 12, 13, 14, 15, 17, 18, 19, 20, 22, 30]

CLES = {
    "etabli": 1, "construire": 1, "chemins": 1, "peche": 1, "insectes": 1, "rochers": 1, "fouilles": 1, "relief": 1, "potager": 2, "boutique": 2, "maison2": 2, "garage": 2,
    "musee": 3, "couture": 3, "ponts": 3, "jardinerie": 4, "port": 4, "cuisine": 4, "atelier": 5, "cafe": 6, "voyages": 7, "mairie": 8, "salle_fetes": 9,
    "loisirs": 10, "poussiere": 10, "bibliotheque": 12, "gare": 13, "kiosque": 15,
}
OUTILS = {"hache": 1, "pelle": 1, "canne": 1, "filet": 1, "arrosoir": 1, "pioche": 1, "engrais": 2, "grand_sac": 4, "sac_infini": 9, "perle_reve": 7}
PRIX = {
    "boutique": (150, {"bois": 5, "caillou": 4}), "musee": (450, {"bois": 8, "caillou": 14}), "couture": (500, {"bois": 10, "fibre": 12}),
    "jardinerie": (350, {"bois": 8, "argile": 4}), "port": (600, {"bois": 14, "fibre": 8}), "atelier": (800, {"bois": 16, "caillou": 14}),
    "cafe": (1200, {"bois": 16, "argile": 10, "minerai": 2}), "mairie": (1800, {"caillou": 24, "bois": 18, "minerai": 4}),
    "salle_fetes": (2200, {"bois": 22, "fibre": 18, "argile": 10}), "loisirs": (2600, {"bois": 22, "minerai": 8, "fibre": 14}),
    "bibliotheque": (3000, {"bois": 28, "caillou": 18, "cristal": 1}), "gare": (3800, {"caillou": 28, "minerai": 12, "cristal": 2}),
    "kiosque": (4000, {"bois": 26, "cristal": 2, "poussiere_etoile": 2}),
}
NIVEAUX = [
    ("Rêveur du premier matin", []),
    ("Bricoleur du dimanche", [("grisou", "Grisou, un chat farceur, débarque avec ses cartons"), ("ventose", "Ventôse, une tortue pressée, vend tout ce qui roule"), ("maison", "Ta maison peut s'agrandir, à l'établi"), ("graine", "Le potager et ses premières graines"), ("style", "Le style scandinave")]),
    ("Sculpteur de collines", [("quasar", "Quasar, un hérisson curieux, veut un musée"), ("boreal", "Boréal, un pingouin élégant, rêve d'une maison de couture"), ("pont", "Les ponts : enjambe la rivière où tu veux"), ("style", "Le style tropical")]),
    ("Pêcheur patient", [("neree", "Nérée, une loutre joyeuse, accoste"), ("brume", "Brume, une lapine timide, plante sa tente"), ("manger", "La cuisine et ses recettes")]),
    ("Gardien des clés", [("kaki", "Kaki, une panda roux aventurière, arrive"), ("style", "Les styles méditerranéen et minimaliste")]),
    ("Voisin rêvé", [("honore", "Honoré, un ours gourmand, sent l'odeur du pain"), ("style", "Le style japonais")]),
    ("Grand voyageur", [("ancre", "Les îles rêvées : pars du port avec une perle de rêve")]),
    ("Premier citoyen", [("mairie", "Aubin rêve d'une mairie"), ("style", "Le style moderne"), ("fontaine", "La fontaine et le sac de voyage")]),
    ("Roi de la fête", [("clapotine", "Clapotine, une grenouille artiste, cherche une scène"), ("style", "Le style fantaisie")]),
    ("Champion du tour de l'île", [("samare", "Samare, une écureuil sportive, a un chronomètre"), ("perle", "Plus de poussière d'étoile, la nuit")]),
    ("Ami de tout le monde", [("coeur", "L'amitié peut atteindre six cœurs")]),
    ("Lecteur du soir", [("livre", "La bibliothèque"), ("style", "Le style de luxe")]),
    ("Passager des nuages", [("gare", "La gare des nuages")]),
    ("Vieux copain des vagues", [("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Jardinier du ciel", [("kiosque", "Le kiosque du jardin public")]),
    ("Chef d'orchestre des saisons", [("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Légende locale", [("ancre", "Une troisième île rêvée")]),
    ("Dompteur de comètes", [("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Oreille des coquillages", [("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Traceur de chemins", [("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Chasseur de papillons", [("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Collectionneur", [("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Élégant de l'île", [("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Bâtisseur de ponts", [("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Jardinier d'étoiles", [("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Phare de la nuit", [("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Conteur d'étoiles", [("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Cartographe du rêve", [("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Presque une étoile", [("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Étoile de l'île", [("etoile", "La statue d'or, et un titre rien qu'à toi")]),
]


def tot(n):
    return TOT[min(int(n), 30)]


def load(f):
    return json.load(open(os.path.join(D, f)))


def dump(f, d, **kw):
    json.dump(d, open(os.path.join(D, f), "w"), ensure_ascii=False, **kw)


if __name__ == "__main__":
    assert len(NIVEAUX) == 30
    dump("niveaux.json", dict(cles=CLES, liste=[dict(titre=t, gains=[dict(i=i, t=x) for i, x in g]) for t, g in NIVEAUX]), indent=1)
    b = load("batiments.json")
    for k, v in b.items():
        if k in PRIX:
            v["niv"] = CLES[k]; v["prix"], v["mat"] = PRIX[k]
    dump("batiments.json", b, indent=1)
    m = load("meubles.json")
    if not m.get("rythme"):
        m["rythme"] = 2
        for o in list(m["objets"].values()) + list(m["styles"].values()): o["niv"] = tot(o["niv"])
        dump("meubles.json", m, indent=1)
    r = load("recettes.json")
    if r["hache"]["niv"] == 2:                      # fiches encore a l'ancien rythme
        for k, v in r.items(): v["niv"] = OUTILS.get(k, tot(v["niv"]))
        dump("recettes.json", r, indent=1)
    p = load("papiers.json")
    if not p.get("rythme"):
        p["rythme"] = 2
        for o in p["papiers"] + p["sols"]: o["niv"] = tot(o["niv"])
        dump("papiers.json", p, indent=1)
    l = load("livres.json")
    if max(int(v["niv"]) for v in l.values()) == 20:
        for v in l.values(): v["niv"] = tot(v["niv"])
        dump("livres.json", l, indent=1)
    o = load("objectifs.json")
    for k in o:
        for x in o[k]:
            if x[0] in ("poissons", "insectes", "fossiles", "poses", "fabriques", "arrosages", "recoltes", "vendus", "demandes"): x[4] = {"recoltes": 3, "arrosages": 2, "vendus": 2, "demandes": 2}.get(x[0], 1)
            else: x[4] = min(x[4], tot(x[4]))
    dump("objectifs.json", o, indent=1)
    print("rythme applique")
