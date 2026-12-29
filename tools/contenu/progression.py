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
    "musee": 3, "couture": 3, "ponts": 3, "jardinerie": 4, "port": 4, "cuisine": 4, "atelier": 5, "cafe": 6, "voyages": 10, "mairie": 2, "salle_fetes": 9,
    "loisirs": 10, "poussiere": 10, "bateau": 14, "ville": 15, "bibliotheque": 12, "gare": 13, "kiosque": 15,
    "recre": 15, "scene": 16, "metiers": 17,
    "compagnon": 3, "compagnon2": 9, "compagnon3": 13, "compagnon4": 19, "compagnon5": 24, "ferme": 6, "moutons": 8, "ruches": 11, "grotte": 12, "motifs": 7, "nuages": 18,
}
OUTILS = {"hache": 1, "pelle": 1, "canne": 1, "filet": 1, "arrosoir": 1, "pioche": 1, "engrais": 2, "grand_sac": 4, "sac_infini": 9, "perle_reve": 7, "lampe": 12}
PRIX = {
    "boutique": (150, {"bois": 5, "caillou": 4}), "musee": (450, {"bois": 8, "caillou": 14}), "couture": (500, {"bois": 10, "fibre": 12}),
    "jardinerie": (350, {"bois": 8, "argile": 4}), "port": (600, {"bois": 14, "fibre": 8}), "atelier": (800, {"bois": 16, "caillou": 14}),
    "cafe": (1200, {"bois": 16, "argile": 10, "minerai": 2}), "mairie": (250, {"bois": 8, "caillou": 8}),
    "salle_fetes": (2200, {"bois": 22, "fibre": 18, "argile": 10}), "loisirs": (2600, {"bois": 22, "minerai": 8, "fibre": 14}),
    "bibliotheque": (3000, {"bois": 28, "caillou": 18, "cristal": 1}), "gare": (3800, {"caillou": 28, "minerai": 12, "cristal": 2}),
    "kiosque": (4000, {"bois": 26, "cristal": 2, "poussiere_etoile": 2}),
}
NIVEAUX = [
    ("Rêveur du premier matin", []),
    ("Bricoleur du dimanche", [("maison", "Ta maison peut s'agrandir : va voir Aubin à la mairie"), ("champ", "Une parcelle de terre et tes premières graines"), ("trottinette", "Trottinette, rollers et skateboard, chez Ventôse"), ("style", "Le style scandinave")]),
    ("Sculpteur de collines", [("pont", "Les ponts : enjambe la rivière où tu veux"), ("velo", "Le vélo, chez Ventôse"), ("style", "Le style tropical"), ("patte", "Un compagnon à adopter, chez Brume")]),
    ("Pêcheur patient", [("manger", "La cuisine et ses recettes"), ("sac_dos", "Un plus grand sac, à l'établi")]),
    ("Gardien des clés", [("recherche", "La chasse au trésor de Kaki"), ("style", "Les styles méditerranéen et minimaliste")]),
    ("Voisin rêvé", [("style", "Le style japonais"), ("poule", "Les poules et leurs œufs : le poulailler est chez Brume")]),
    ("Grand voyageur", [("perle", "Les perles de rêve, à l'établi : gardes-en une pour les îles du petit port, au niveau 10"), ("palette", "Le carnet à dessin : peins tes motifs, puis mets-les sur un tee-shirt, un tapis, un mur ou un drapeau")]),
    ("Premier citoyen", [("style", "Le style moderne"), ("fontaine", "La fontaine et le sac de voyage"), ("mouton", "Les moutons, la laine et la bergerie")]),
    ("Roi de la fête", [("style", "Le style fantaisie"), ("patte", "Une place pour un deuxième compagnon, et le Nuageon")]),
    ("Champion du tour de l'île", [("ancre", "Les trois îles à ressources : Nérée t'y emmène depuis le petit port, avec une perle de rêve"), ("perle", "Plus de poussière d'étoile, la nuit"), ("palette", "Deux pages de plus dans le carnet à dessin, et la palette Forêt")]),
    ("Ami de tout le monde", [("coeur", "L'amitié peut atteindre six cœurs"), ("abeille", "Les abeilles et le miel")]),
    ("Lecteur du soir", [("grotte", "La Grotte des échos, au pied de la falaise : prends ta pioche"), ("style", "Le style de luxe")]),
    ("Passager des nuages", [("cadeau", "Une surprise dans la boîte aux lettres"), ("patte", "Une place pour un troisième compagnon"), ("palette", "La palette Bord de mer, pour tes dessins")]),
    ("Vieux copain des vagues", [("ancre", "Ton petit bateau, au bout du ponton : le tour de l'île, la pêche au large et cinq îlots à découvrir"), ("cadeau", "Une surprise dans la boîte aux lettres"), ("palette", "Huit pages dans le carnet à dessin")]),
    ("Jardinier du ciel", [("ancre", "Le paquebot pour Belle-Étoile, la grande ville : il t'attend au bout de la plage"), ("jeu", "La récré, au bord de la grande place : cache-cache, bataille des couleurs et fanions")]),
    ("Chef d'orchestre des saisons", [("note", "La Scène des Étoiles, à Belle-Étoile : prends un instrument et joue avec le groupe"), ("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Légende locale", [("manger", "Trois petits métiers à Belle-Étoile : le service, les bouquets et la tournée du courrier"), ("cadeau", "Une surprise dans la boîte aux lettres")]),
    ("Dompteur de comètes", [("nuage", "Le Monde des Nuages : prends le train, à la gare"), ("cadeau", "Une surprise dans la boîte aux lettres"), ("palette", "La palette Bonbons, pour tes dessins")]),
    ("Oreille des coquillages", [("cadeau", "Une surprise dans la boîte aux lettres"), ("patte", "Une place pour un quatrième compagnon")]),
    ("Traceur de chemins", [("cadeau", "Une surprise dans la boîte aux lettres"), ("palette", "Douze pages dans le carnet à dessin, et la palette Automne")]),
    ("Chasseur de papillons", [("cadeau", "Une surprise dans la boîte aux lettres"), ("palette", "La palette Nuit étoilée, et le modèle de la lune")]),
    ("Collectionneur", [("cadeau", "Une surprise dans la boîte aux lettres"), ("palette", "La palette Volcan, pour tes dessins")]),
    ("Élégant de l'île", [("cadeau", "Une surprise dans la boîte aux lettres"), ("palette", "La palette Glacier, pour tes dessins")]),
    ("Bâtisseur de ponts", [("cadeau", "Une surprise dans la boîte aux lettres"), ("patte", "Une place pour un cinquième compagnon"), ("palette", "Seize pages dans le carnet à dessin")]),
    ("Jardinier d'étoiles", [("cadeau", "Une surprise dans la boîte aux lettres"), ("palette", "La palette Épices, pour tes dessins")]),
    ("Phare de la nuit", [("cadeau", "Une surprise dans la boîte aux lettres"), ("palette", "La palette Jardin, pour tes dessins")]),
    ("Conteur d'étoiles", [("cadeau", "Une surprise dans la boîte aux lettres"), ("palette", "La palette Crépuscule, pour tes dessins")]),
    ("Cartographe du rêve", [("cadeau", "Une surprise dans la boîte aux lettres"), ("palette", "La palette Minéral, pour tes dessins")]),
    ("Presque une étoile", [("cadeau", "Une surprise dans la boîte aux lettres"), ("palette", "La palette Or et ombre, la dernière")]),
    ("Étoile de l'île", [("etoile", "La statue d'or, et un titre rien qu'à toi")]),
]
# apres le niveau 30, tout est debloque et l'aventure continue : un titre par niveau, et un cadeau par la poste (Progres.gift_of)
SOMMETS = [
    "Rêveur au long cours", "Ami des marées", "Gardien du grand quai", "Habitué de Belle-Étoile", "Danseur de minuit", "Facteur des nuages", "Horloger du temps qui passe", "Gourmet des quatre saisons", "Architecte des petits riens", "Comète tranquille",
    "Souffleur de lanternes", "Collectionneur de silences", "Capitaine en pantoufles", "Tailleur d'arcs-en-ciel", "Veilleur de la grande tour", "Passeur de rivières", "Apprivoiseur d'escargots", "Botaniste des étoiles", "Voisin de la lune", "Constellation",
    "Compositeur de pluies", "Dresseur de vagues", "Semeur d'aurores", "Confident des hiboux", "Ordonnateur des confettis", "Pilote de nuage", "Cartographe de l'horizon", "Berger de galaxies", "Premier levé, dernier couché", "Voie lactée",
]
# quetes de niveau : [compteur, quantite au niveau 5, texte, niveau, image, ce qu'il faut avoir, maximum]
QUETES = [
    ["picked", 25, "Ramasser {n} trouvailles", 1, "main", "", 400], ["poissons", 5, "Pêcher {n} poissons", 2, "poisson", "outil:canne", 80], ["insectes", 4, "Attraper {n} insectes", 2, "insecte", "outil:filet", 60],
    ["fossiles", 2, "Déterrer {n} fossiles", 2, "fossile", "outil:pelle", 24], ["fouilles", 3, "Creuser {n} fois la terre grattée", 2, "pelle", "outil:pelle", 30], ["bois", 10, "Couper {n} bûches", 1, "bois", "outil:hache", 150],
    ["roches", 7, "Frapper {n} fois les rochers", 1, "caillou", "outil:pioche", 120], ["fabriques", 3, "Fabriquer {n} objets à l'établi", 1, "marteau", "", 40], ["recoltes", 9, "Récolter {n} légumes", 3, "panier", "potager", 200],
    ["semis", 7, "Semer {n} graines", 3, "graine", "potager", 120], ["arrosages", 10, "Arroser {n} plants", 3, "arrosoir", "potager", 150], ["talks", 8, "Discuter {n} fois avec les habitants", 1, "parler", "", 100],
    ["gifts", 3, "Offrir {n} cadeaux", 1, "cadeau", "", 40], ["demandes", 2, "Rendre {n} services", 2, "quete", "", 20], ["vendus", 18, "Vendre {n} objets", 1, "vendre", "", 300],
    ["songes_gagnes", 900, "Gagner {n} piécettes", 1, "songe", "", 40000], ["achats", 4, "Acheter {n} articles en boutique", 1, "boutique", "", 40], ["roule", 600, "Rouler {n} mètres", 2, "velo", "vehicule", 12000],
    ["nage", 160, "Nager {n} mètres", 3, "nager", "combinaison", 3000], ["plongees", 3, "Plonger {n} fois", 3, "goutte", "combinaison", 40], ["plats", 2, "Cuisiner {n} plats", 4, "manger", "cuisine", 30],
    ["transformes", 3, "Transformer {n} récoltes", 4, "table_jardinier", "table", 60], ["parties", 2, "Jouer {n} parties", 6, "jeu", "", 20], ["fleurs_plantees", 5, "Planter {n} fleurs", 2, "fleur", "", 60],
    ["photos", 2, "Prendre {n} photos", 2, "camera", "", 12], ["voyages", 1, "Partir {n} fois vers une île rêvée", 10, "ancre", "voyage", 5],
    ["villes", 1, "Prendre {n} fois le paquebot pour Belle-Étoile", 15, "ancre", "ville", 6], ["etoiles_or", 3, "Trouver {n} étoiles d'or cachées en ville", 15, "etoile", "ville", 24],
    ["annonces", 1, "Répondre à {n} petites annonces de la ville", 15, "lettre", "ville", 12], ["arcade", 3, "Jouer {n} parties au Palais des Jeux", 15, "jeu", "ville", 30],
    ["caresses", 3, "Câliner tes compagnons {n} fois", 3, "patte", "compagnon", 40], ["balles", 2, "Lancer {n} fois la balle", 3, "balle", "compagnon", 25],
    ["flair", 1, "Suivre {n} fois le flair de ton compagnon", 4, "patte", "compagnon", 12], ["repas", 3, "Nourrir {n} fois tes bêtes", 6, "epi", "ferme", 50],
    ["oeufs", 4, "Ramasser {n} œufs", 6, "oeuf", "poules", 80], ["laines", 2, "Tondre {n} fois un mouton", 8, "laine", "moutons", 24], ["miels", 1, "Récolter {n} pots de miel", 11, "miel", "ruche", 24],
    ["cristaux", 5, "Extraire {n} cristaux dans la grotte", 12, "quartz", "grotte", 90], ["champilunes", 4, "Cueillir {n} champilunes", 12, "champilune", "grotte", 70],
    ["dessins", 1, "Peindre {n} dessins", 7, "palette", "", 6], ["dessins_poses", 1, "Mettre {n} dessins sur des objets", 8, "pinceau", "dessin", 10],
    ["chansons", 1, "Apprendre {n} chansons de l'écho", 13, "note", "echo", 5], ["larmes", 1, "Trouver {n} larmes de lune", 13, "larme_lune", "lac", 5],
    ["bouchees", 5, "Manger {n} fois", 2, "manger", "faim", 40], ["courses", 2, "Finir {n} courses de rollers", 2, "roller", "piste", 16], ["etoiles_piste", 12, "Ramasser {n} étoiles sur la piste de rollers", 2, "etoile", "piste", 160],
    ["ombres", 45, "Faire éclater {n} ombres dans la grande cage", 2, "eclat", "minuit", 900],
    ["nuages", 1, "Monter {n} fois au Monde des Nuages", 18, "gare", "nuages", 6], ["coton_ciel", 4, "Récolter {n} cotons de nuage", 18, "coton_nuage", "nuages", 60], ["eclats_ciel", 3, "Récolter {n} éclats de soleil", 18, "eclat_soleil", "nuages", 40],
    ["plumes_ciel", 2, "Ramasser {n} plumes d'aurore", 18, "plume_aurore", "nuages", 30], ["fils_ciel", 1, "Attraper {n} fils de lumière", 18, "fil_lumiere", "nuages", 16], ["fabriques_ciel", 1, "Fabriquer {n} objets des nuages", 18, "lanterne_nuage", "nuages", 8],
    ["mer", 500, "Naviguer {n} mètres", 14, "ancre", "bateau", 9000], ["peche_large", 2, "Pêcher {n} poissons au large", 14, "canne", "bateau", 30],
    ["accostages", 1, "Accoster {n} fois sur un îlot", 14, "ile", "bateau", 14], ["bouteilles", 1, "Repêcher {n} bouteilles à la mer", 14, "lettre", "bateau", 10],
    ["recres_gagnees", 1, "Gagner {n} parties à la récré", 15, "jeu", "recre", 9],
    ["concerts", 1, "Jouer {n} concerts sur la Scène des Étoiles", 16, "note", "scene", 8],
    ["metiers", 1, "Faire {n} services dans les petits métiers", 17, "sac_dos", "metiers", 10],
]


def tot(n):
    return TOT[min(int(n), 30)]


def load(f):
    return json.load(open(os.path.join(D, f)))


def dump(f, d, **kw):
    json.dump(d, open(os.path.join(D, f), "w"), ensure_ascii=False, **kw)


if __name__ == "__main__":
    assert len(NIVEAUX) == 30
    assert len(SOMMETS) == 30 and len(set(SOMMETS)) == 30 and len({q[0] for q in QUETES}) == len(QUETES)
    dump("niveaux.json", dict(cles=CLES, liste=[dict(titre=t, gains=[dict(i=i, t=x) for i, x in g]) for t, g in NIVEAUX], sommets=SOMMETS), indent=1)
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
    o["niveau"] = QUETES
    for k in ("jour", "semaine"):
        for x in o[k]:
            if x[0] in ("poissons", "insectes", "fossiles", "poses", "fabriques", "arrosages", "recoltes", "vendus", "demandes"): x[4] = {"recoltes": 3, "arrosages": 2, "vendus": 2, "demandes": 2}.get(x[0], 1)
            else: x[4] = min(x[4], tot(x[4]))
    dump("objectifs.json", o, indent=1)
    print("rythme applique")
