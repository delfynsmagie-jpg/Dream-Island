"""Ton garage (« remise » dans les fichiers, « garage » etant deja la boutique de Ventose) : fiche, plan de la salle, niveau. Et la place du
tandem chez Ventose. Se relance sans rien doubler.  python3 tools/contenu/remise.py"""
import json, os

D = os.path.join(os.path.dirname(__file__), "..", "..", "data")
lire = lambda n: json.load(open(os.path.join(D, n), encoding="utf-8"))
def ecrire(n, d): json.dump(d, open(os.path.join(D, n), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

B, I, N, V = lire("batiments.json"), lire("interieurs.json"), lire("niveaux.json"), lire("villageois.json")
B["remise"] = dict(nom="Garage", article="le", chapeau="casquette de mécanicien", tenancier="", niv=6, prix=3000, mat=dict(bois=26, caillou=22, minerai=6), temps=600, heures=[0, 24],
                   desc="Une grande porte, des outils au mur, et un plateau pour chaque véhicule. On y range tout ce qui roule, et l'on repart avec celui que l'on veut.")
# les places : vehicule, x, z, rayon du plateau, vers ou il regarde
I["remise"] = {
    "taille": "XL", "papier": 14, "sol": 4, "rideaux": "#5b9be0", "teintes": ["#d9584f", "#c79a6b", "#ffd35c"], "fenetres": [[118, 1], [242, 1]],
    "murs": [["neon_roue", 180, 2.72], ["mur_outils", 146, 1.15], ["ardoise", 214, 1.45]],
    "props": [["etabli_meca", 4.25, 2.55, -58], ["servante", 1.75, -3.95, -14], ["ratelier", -1.75, -4.0, 12]],
    "meubles": [["tapis_moderne", 0.0, 1.15, 0, 1]],
    "places": [["voiture", 0.0, -2.15, 1.42, 32], ["moto", -2.95, -2.25, 0.92, 48], ["tandem", 2.95, -2.25, 1.02, -50], ["velo", -4.95, -0.55, 0.82, 62], ["nuage", 4.95, -0.55, 0.82, -58],
               ["trottinette", -4.95, 1.45, 0.60, 70], ["roller", -3.75, 2.75, 0.50, 40], ["skateboard", 3.05, 0.55, 0.55, -40]],
    "tenancier": [0, 0, 0], "clients": [], "actions": []}
# le tandem, cinquieme sur les podiums de Ventose
g = V["interieurs"]["garage"]
g["props"] = [p for p in g["props"] if p[1:3] != [1.35, 0.35]] + [["podium", 1.35, 0.35, 0]]
g["clients"] = [[-0.95, 0.85, 160]]
# ce que chaque niveau annonce : les vehicules, a leur vrai niveau, et le garage
N["cles"]["remise"] = 6; N["cles"]["tandem"] = 11
L = N["liste"]
for l in L[:12]: l["gains"] = [x for x in l["gains"] if x["i"] not in ("trottinette", "velo", "skateboard", "roller", "tandem", "voiture")]
L[3]["gains"].append(dict(i="skateboard", t="Le skateboard, chez Ventôse"))
L[4]["gains"].append(dict(i="roller", t="Les rollers, chez Ventôse"))
L[5]["gains"] += [dict(i="trottinette", t="La trottinette, chez Ventôse"), dict(i="voiture", t="Ton garage : Aubin a les plans, à la mairie")]
L[7]["gains"].append(dict(i="velo", t="Le vélo, chez Ventôse"))
L[10]["gains"].append(dict(i="tandem", t="Le tandem, chez Ventôse : un vélo pour deux"))
# les quetes de niveau de tout ce qui est arrive depuis : [compteur, quantite au niveau 5, texte, niveau, image, ce qu'il faut avoir, maximum]
O = lire("objectifs.json")
NEUVES = [
    ["courses_voiture", 1, "Finir {n} courses de voitures", 5, "voiture", "voitures", 14], ["courses_moto", 1, "Finir {n} courses de motos", 5, "moto", "motos", 14],
    ["derapages", 4, "Réussir {n} dérapages en course", 5, "derapage", "voitures", 80], ["figures", 3, "Réussir {n} figures à moto", 5, "moto", "motos", 60],
    ["pepites", 1, "Trouver {n} pépites d'or dans les rochers", 6, "or", "pepite", 10], ["achats_marche", 3, "Acheter {n} articles au marché", 3, "etal", "etal", 40],
    ["a_deux", 1, "Emmener quelqu'un {n} fois sur ton engin", 11, "tandem", "deux", 12],
    ["abysse_prises", 4, "Remonter {n} trouvailles des abysses", 14, "bulles", "abysses", 90], ["bernards", 1, "Vaincre {n} fois le Roi Bernard", 15, "coffre", "temple", 5],
    ["combats_gagnes", 1, "Gagner {n} combats à l'arène", 15, "gant", "arene", 12], ["barons", 1, "Battre {n} fois le Baron du manoir", 15, "fantome", "manoir", 5], ["parcours", 1, "Finir {n} fois le Grand Parcours", 15, "sauter", "parcours", 8],
    ["vols", 1, "Décoller {n} fois", 20, "avion", "vols", 14], ["etoiles_vol", 2, "Gagner {n} étoiles dans les airs", 20, "etoile", "vols", 30], ["achats_cargo", 2, "Acheter {n} articles au bateau de marchandises", 25, "cargo", "cargo", 30],
]
O["niveau"] = [o for o in O["niveau"] if o[0] not in {x[0] for x in NEUVES}] + NEUVES
# les succes
S = lire("succes.json")
S["espece_i2"]["n"] = 40            # quarante especes d'insectes, maintenant
def succes(k, nom, desc, icone, mesure, n, songes, titre=""): S[k] = dict(nom=nom, desc=desc, icone=icone, mesure=mesure, n=n, songes=songes, titre=titre)
succes("garage_1", "Un toit pour tes roues", "Bâtir ton garage.", "voiture", "calc:garage", 1, 400)
succes("garage_2", "Tous les plateaux allumés", "Ranger les huit véhicules dans ton garage.", "voiture", "calc:vehicules", 8, 5000, "Collectionneur de roues")
succes("deux_1", "Accroche-toi !", "Emmener quelqu'un avec toi, ou te laisser emmener.", "tandem", "stat:a_deux", 1, 300)
succes("deux_2", "Taxi de l'île", "Faire quarante balades à deux.", "tandem", "stat:a_deux", 40, 2500, "Taxi de l'île")
for n, d in (("objectifs.json", O), ("succes.json", S), ("batiments.json", B), ("interieurs.json", I), ("niveaux.json", N), ("villageois.json", V)): ecrire(n, d)
print("remise")
