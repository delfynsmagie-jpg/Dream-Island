"""Ce que la 0.25 ajoute aux listes communes : niveaux (cles et annonces), quetes de niveau, succes, recettes gravees. Se relance sans rien doubler.
python3 tools/contenu/v025.py"""
import json, os

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
lire = lambda n: json.load(open(os.path.join(D, n), encoding="utf-8"))
def ecrire(n, d): json.dump(d, open(os.path.join(D, n), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

N, O, S, R = lire("niveaux.json"), lire("objectifs.json"), lire("succes.json"), lire("recettes_secretes.json")

# cle -> [niveau, image, ce que l'on annonce]
CLES = {
    "telephone": [2, "telephone", "Ton téléphone : messages, photos, appels, codes secrets et toutes les nouveautés"],
    "maquillage": [3, "maquillage", "Les peintures de visage, chez Boréal"],
    "gestes": [4, "tape", "Les gestes à deux : se taper dans la main, danser, se faire un câlin"],
    "boutons": [5, "bouton", "Des boutons qui ouvrent les portes et allument les lumières, chez Kaki"],
    "atours": [6, "chapeau", "Des chapeaux et des capes pour tes compagnons, chez Brume"],
    "cabane": [7, "cabane", "La cabane dans les arbres : Aubin a les plans, à la mairie"],
    "skatepark": [8, "skateboard", "Le skatepark à bâtir sur ton île : des figures, et un score à battre"],
    "concours_iles": [8, "vote", "Le concours de la plus belle île, chaque semaine, dans ton téléphone"],
    "piscine": [9, "piscine", "La piscine et son grand toboggan : Aubin a les plans, à la mairie"],
    "arcade": [10, "borne", "La salle de jeux : une pièce de plus chez toi, avec trois bornes d'arcade"],
    "concours_betes": [11, "coupe", "Le concours des compagnons, chez Brume : trois épreuves"],
    "montgolfiere": [12, "ballon", "La montgolfière : on monte au-dessus de l'île, et on saute en parachute"],
    "ecurie": [13, "fer", "L'écurie : un poney à monter, et des bébés animaux"],
    "sous_marin": [13, "sousmarin", "La visite des abysses en sous-marin, avec Nérée"],
    "foot": [15, "foot", "Le foot géant à trois contre trois, à Belle-Étoile"],
    "colosse": [15, "couronne", "Le grand boss du dimanche, à cinq, à Belle-Étoile"],
    "volcan": [16, "braise", "L'île du Volcan, chez Nérée : un donjon, et un dragon de feu"],
    "restaurant": [17, "restaurant", "Ton restaurant : les habitants viennent y manger ce que tu cuisines"],
    "froid": [19, "neige", "L'île du Grand Froid, chez Nérée : un donjon dans la montagne, et un yéti"],
    "reserve": [21, "reserve", "La réserve : cerfs, renards, hérissons et panda roux, en liberté sur ton île"],
}
for l in N["liste"]: l["gains"] = [g for g in l["gains"] if g.get("cle") not in CLES and g["t"] not in {v[2] for v in CLES.values()}]
for k, (n, i, t) in CLES.items(): N["cles"][k] = n; N["liste"][n - 1]["gains"].insert(0, dict(i=i, t=t))

# [compteur, quantite au niveau 5, texte, niveau, image, ce qu'il faut avoir, maximum]
QUETES = [
    ["fournaises", 1, "Vaincre {n} fois Sire Fournaise", 16, "braise", "forge", 4], ["glaglaglas", 1, "Vaincre {n} fois le Roi Glaglagla", 19, "neige", "glacier", 4],
    ["bains_chauds", 1, "Tremper tes pieds {n} fois dans la source chaude", 16, "goutte", "volcan", 6],
]
O["niveau"] = [o for o in O["niveau"] if o[0] not in {x[0] for x in QUETES} | {"cles_cimes"}] + QUETES


def succes(k, nom, desc, icone, mesure, n, songes, titre=""): S[k] = dict(nom=nom, desc=desc, icone=icone, mesure=mesure, n=n, songes=songes, titre=titre)


succes("volcan_1", "Trois feux dans la cendre", "Ouvrir la porte du volcan.", "braise", "calc:porte_volcan", 1, 900)
succes("volcan_2", "Coup de froid sur la Forge", "Vaincre Sire Fournaise.", "braise", "stat:fournaises", 1, 3000, "Éteint les volcans")
succes("volcan_3", "Fournaise, encore !", "Vaincre dix fois Sire Fournaise.", "braise", "stat:fournaises", 10, 9000, "Dompte les flammes")
succes("froid_1", "Les cloches du Nord", "Ouvrir la porte de la grande montagne.", "neige", "calc:porte_froid", 1, 1200)
succes("froid_2", "Un peu de silence", "Vaincre le Roi Glaglagla.", "neige", "stat:glaglaglas", 1, 4000, "Ami du grand froid")
succes("froid_3", "Rappel ! Rappel !", "Vaincre dix fois le Roi Glaglagla.", "neige", "stat:glaglaglas", 10, 11000, "Chef d'orchestre des glaciers")
succes("ermite_1", "Quinze bonnes réponses", "Convaincre Escarbille ou Grésil de venir vivre sur ton île.", "tete", "calc:ermites", 1, 3000)
succes("ermite_2", "Trente bonnes réponses", "Convaincre Escarbille et Grésil.", "tete", "calc:ermites", 2, 8000, "Incollable")
R["cheminee_volcan"] = dict(r=3, s="ile:volcan", mot=""); R["igloo_jardin"] = dict(r=3, s="ile:froid", mot="")
for n, d in (("niveaux.json", N), ("objectifs.json", O), ("succes.json", S), ("recettes_secretes.json", R)): ecrire(n, d)
print("0.25 :", len(CLES), "niveaux,", len(O["niveau"]), "quetes de niveau,", len(S), "succes,", len(R), "recettes secretes")
