"""Belle-Étoile, la grande ville : lieux, intérieurs, habitants, paroles, histoires et boutiques. Écrit data/ville.json.

python3 tools/contenu/ville.py
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import villageois as V  # noqa: E402
from ville_gens import F, H, P  # noqa: E402

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")
B, I = {}, {}


def lieu(id_, nom, article, chapeau, desc, tenancier="", heures=(8, 24), icone="maison"):
    B[id_] = dict(nom=nom, article=article, chapeau=chapeau, tenancier=tenancier, niv=15, prix=0, mat={}, desc=desc, heures=list(heures), ville=True, icone=icone)


lieu("mille_tiroirs", "Aux Mille Tiroirs", "", "melon de verre", "Un grand magasin rangé dans une commode. Il y a forcément un tiroir pour toi.", "cannelle", (8, 23), "meuble")
lieu("paillette", "Maison Paillette", "la", "bibi à plume", "La haute couture, très haute : il faut parfois monter sur un tabouret.", "garance", (9, 23), "cintre")
lieu("coiffeur", "Les Mèches Folles", "", "perruque", "On y entre décoiffé. On en sort décoiffé aussi, mais exprès.", "basile", (9, 22), "cheveux")
lieu("casserole", "La Casserole d'Étoiles", "", "casserole", "La soupe du soir y mijote depuis l'ouverture. Personne ne sait quand c'était.", "cumin", (7, 25), "manger")
lieu("octave", "Chez Octave", "", "tambour", "Instruments, jouets, et tout ce qui fait du bruit gentiment.", "octave", (9, 22), "note")
lieu("verriere", "La Verrière", "", "canotier", "Des plantes sous verre et des fleurs que l'on ne croise nulle part ailleurs.", "eglantine", (8, 21), "fleur")
lieu("palais_jeux", "Le Palais des Jeux", "le", "bonnet de fou", "Trois jeux, zéro perdant, et beaucoup de grelots.", "pistache", (10, 26), "jeu")
lieu("voisins", "La Maison des Voisins", "la", "bonnet à pompon", "C'est ici que l'on se trouve une île, un voisin, ou les deux.", "tamaris", (8, 22), "tete")
for k, n in (("melon", "melon"), ("canotier", "canotier"), ("pointu", "chapeau pointu"), ("haut", "haut-de-forme"), ("beret", "béret")): lieu("imm_" + k, "Immeuble", "l'", n, "Des fenêtres, des balcons, et des voisins derrière.")
lieu("arene", "L'Arène Boum", "", "casque de mousse", "Des gants gros comme des oreillers, un rond de cordes, et zéro bobo. On y boxe en riant.", "", (0, 24), "gant")
lieu("stade", "Le Stade", "le", "ballon", "Une pelouse, des buts, et un ballon plus grand que le gardien. Le dimanche, il y a quelqu'un de plus grand encore.", "", (0, 24), "foot")
lieu("manoir", "Le Manoir des Ombres", "le", "chapeau de sorcier", "Cinq salles, beaucoup d'ombres, et quelqu'un qui n'aime pas qu'on sonne chez lui.", "", (0, 24), "fantome")
lieu("parcours", "Le Grand Parcours", "le", "casquette à hélice", "Des blocs de mousse, des gouffres de mousse, et une cloche tout au bout. Pas en mousse.", "", (0, 24), "sauter")
# les quatorze maisons de jeux (voir scripts/systemes/maisons.gd)
lieu("bowling", "Le Bowling", "le", "quille géante", "Six pistes bien cirées. Ici, on a le droit de tout renverser.", "", (0, 24), "quille")
lieu("hauts_forme", "Les Hauts-de-Forme", "", "haut-de-forme et clé", "Des appartements avec vue sur toute la ville. L'un d'eux attend son nom sur la sonnette.", "", (0, 24), "cle")
lieu("boule_neige", "La Boule à Neige", "la", "globe de neige", "Il y neige toute l'année, mais seulement dedans. Deux équipes, beaucoup de boules.", "", (0, 24), "globe_neige")
lieu("piste_danse", "La Piste de danse", "la", "boule à facettes", "Plus on est nombreux, plus le sol s'allume.", "", (0, 24), "danse")
lieu("cuisine_folle", "La Cuisine en Folie", "la", "toque", "Deux équipes, deux marmites, et un chef qui crie gentiment.", "", (0, 24), "toque")
lieu("patinoire", "La Patinoire", "la", "bonnet à pompon", "De la glace, des patins, et un palet à pousser dans le but d'en face.", "", (0, 24), "patin_glace")
lieu("cafe_jeux", "Le Café des Jeux", "le", "tasse fumante", "Un chocolat, une table, et quelqu'un en face qui réfléchit trop longtemps.", "", (0, 24), "tasse")
lieu("studio_photo", "Le Studio Photo", "le", "appareil à l'ancienne", "On choisit son décor, on prend la pose, et l'on garde la photo.", "", (0, 24), "camera")
lieu("minigolf", "Le Mini-Golf Fou", "le", "colline et moulin", "Neuf trous. Aucun n'est droit.", "", (0, 24), "golf")
lieu("podium_mode", "Le Podium", "le", "capeline à nœud", "Un thème, deux minutes pour s'habiller, et toute la salle qui regarde.", "", (0, 24), "podium")
lieu("chaises", "Les Chaises Musicales", "", "chaise dorée", "Il y a toujours une chaise de moins. C'est fait exprès.", "", (0, 24), "chaise")
lieu("mystere", "La Salle Mystère", "la", "chapeau cadenassé", "La porte se referme toute seule. Pour l'ouvrir, il faut réfléchir à plusieurs.", "", (0, 24), "cadenas")
lieu("chapeau_vole", "Qui a volé le chapeau ?", "", "melon et loupe", "L'un de vous est le voleur. Il fait semblant de rien. Comme tout le monde.", "", (0, 24), "melon")
lieu("grand_chantier", "Le Grand Chantier", "le", "casque jaune", "Toute la ville apporte son bois et ses pierres, et un monument pousse.", "", (0, 24), "casque")
lieu("grande_tour", "La Tour du Chapeau", "la", "trois hauts-de-forme", "Trois chapeaux l'un sur l'autre. De là-haut, on voit presque demain.", "", (0, 24), "monter")
lieu("scene", "La Scène des Étoiles", "la", "conque", "Chaque soir à 20 h, la ville entière vient danser devant.", "", (0, 24), "joie")
lieu("grande_roue", "La Grande Roue", "la", "ombrelles", "Dix nacelles en forme de chapeau. On monte, on redescend, on recommence.", "", (0, 24), "etoile")
lieu("fontaine_etoile", "La Fontaine de l'Étoile", "la", "étoile", "On s'y donne rendez-vous. On s'y perd aussi, mais moins longtemps.", "", (0, 24), "fontaine")
lieu("grand_port", "Le Grand Port", "le", "casquette de capitaine", "Le paquebot pour Belle-Étoile part d'ici, aussi souvent que tu veux.", "", (0, 24), "paquebot")


# ------------------------------------------------------------------------------------------------ interieurs
I["mille_tiroirs"] = dict(taille="XL", papier=13, sol=8, rideaux="#a8437a", teintes=["#a8437a", "#c79a6b", "#f6d28a"], fenetres=[[150, 2], [210, 2]],
                          props=[["comptoir_long", -3.55, -2.35, 24], ["presentoir1", -0.75, -4.15, 0], ["presentoir2", 0.95, -4.15, 0], ["presentoir3", 5.15, -1.75, -62]] + [["podium", x, z, 0] for x, z in ((-1.55, -1.30), (0.55, -1.55), (2.65, -1.30), (-3.95, 0.55), (-1.75, 1.35), (0.55, 1.10), (2.85, 1.35), (4.75, 0.45))],
                          meubles=[["tapis_luxe", 0.55, 2.55, 0, 1], ["tapis_luxe", -0.50, -0.05, 0, 1], ["lampe_luxe", -5.35, -0.75, 0], ["miroir_pied", 3.55, -3.30, -28], ["monstera", -5.05, 1.75, 0], ["monstera", 5.25, 1.95, 0]],
                          vitrines=[[-1.55, -1.30, 12], [0.55, -1.55, 0], [2.65, -1.30, -14], [-3.95, 0.55, 40], [-1.75, 1.35, 20], [0.55, 1.10, 0], [2.85, 1.35, -20], [4.75, 0.45, -46]], tenancier=[-3.85, -3.20, 24], clients=[[-0.45, 0.25, 160], [1.70, 0.05, 200], [3.75, -0.35, 230], [-2.85, -0.55, 60]], actions=[], marche=0.3)
I["paillette"] = dict(taille="L", papier=13, sol=13, rideaux="#7a4fb0", teintes=["#7a4fb0", "#d9b98a", "#f2c14e"], fenetres=[[182, 2]],
                      props=[["comptoir", -1.85, -1.45, 16], ["rouleaux", 1.35, -2.95, -10], ["machine_coudre", 3.10, -1.95, -40], ["cabine", 3.55, 0.45, -70], ["mannequin", 0.15, -1.15, 16], ["mannequin2", 1.35, -0.95, -8], ["mannequin", 0.75, 0.55, 0], ["mannequin2", -3.45, 0.10, 62], ["mannequin", -3.10, 1.35, 40]],
                      meubles=[["miroir_pied", -3.75, -1.25, 66], ["tapis_luxe", 0.70, -0.10, 0, 2], ["lampe_luxe", -2.95, -2.45, 30, 2], ["pouf", 2.35, 1.55, 0, 2], ["bouquet", -2.45, -1.35, 0, 0, 0.855], ["canape_luxe", -0.85, 1.75, 180, 2]], tenancier=[-2.15, -2.20, 16], clients=[[2.05, 0.25, 220], [-0.45, 0.15, 30]], actions=[["cabine", 3.45, 0.65, 1.35, "Essayer des tenues", "cintre"]], marche=0.3)
I["coiffeur"] = dict(taille="L", papier=4, sol=3, rideaux="#e85a7a", teintes=["#e85a7a", "#c79a6b", "#ffb84a"], fenetres=[[180, 2]], props=[["comptoir", -1.85, -1.45, 16]],
                     meubles=[["coiffeuse", 0.95, -2.75, -6], ["chaise_moderne", 0.90, -1.95, 180, 1], ["coiffeuse", 2.60, -2.25, -34], ["chaise_moderne", 2.15, -1.55, 146, 1], ["coiffeuse", 3.65, -0.45, -78], ["chaise_moderne", 2.80, -0.30, 102, 1], ["miroir_soleil", -0.45, -3.55, 8, 0, 1.55], ["canape_moderne", -3.45, 0.55, 78, 1], ["table_basse", -2.35, 0.95, 78], ["bouquet", -2.35, 0.95, 0, 0, 0.40], ["lampe_moderne", -3.35, -1.95, 40, 1], ["tapis_moderne", 0.95, 0.45, 0, 1], ["plante_reve", 3.55, 1.35, 0]],
                     tenancier=[-2.15, -2.20, 16], clients=[[2.15, -1.55, 146], [-0.35, 0.45, 200]], actions=[["coiffer", 0.95, -1.55, 1.7, "Changer de coiffure", "cheveux"]], marche=0.3)
_table = lambda x, z, st="mediterraneen", v=1: [["table_" + st, x, z, 0, v], ["chaise_" + st, x - 0.72, z, 90, v], ["chaise_" + st, x + 0.72, z, -90, v]]
I["casserole"] = dict(taille="XL", papier=2, sol=16, rideaux="#e85a4f", teintes=["#e85a4f", "#b98a5e", "#ffe3a0"], fenetres=[[150, 2], [210, 1]], murs=[["ardoise", 128, 1.35]],
                      props=[["bar", -3.35, -2.05, 18], ["fourneau", -3.95, -3.35, 18], ["fourneau", -2.15, -4.05, 6], ["tabouret_bar", -4.05, -1.10, 0], ["tabouret_bar", -3.20, -1.30, 0], ["tabouret_bar", -2.35, -1.55, 0]],
                      meubles=_table(0.75, -2.55) + _table(3.55, -2.15) + _table(1.95, -0.15) + _table(4.75, 0.15) + _table(0.05, 1.75) + _table(3.25, 1.95) + [["cheminee", 0.0, -4.35, 0, 1], ["lampe_reve", -5.35, 0.75, 40], ["monstera", 5.35, -1.65, 0], ["gramophone", -4.85, 1.55, 60], ["tapis_rustique", -2.35, 0.85, 0], ["tonneau", -5.25, -1.35, 0]],
                      tenancier=[-3.65, -2.80, 18], clients=[[0.03, -2.55, 90], [4.27, -2.15, -90], [2.67, -0.15, -90], [0.77, 1.75, -90], [2.53, 1.95, 90]], actions=[["menu", -1.45, -2.15, 1.15, "Voir la carte du soir", "manger"]], marche=0.3)
I["octave"] = dict(taille="L", papier=12, sol=2, rideaux="#5a4fa8", teintes=["#5a4fa8", "#c79a6b", "#f2c14e"], fenetres=[[180, 1]], props=[["comptoir", -1.85, -1.45, 16], ["podium", 1.55, 0.95, 0], ["podium", 3.10, 0.65, 0], ["podium", -2.95, 0.95, 0], ["presentoir2", -3.75, -0.95, 72]],
                   meubles=[["piano_queue", 1.75, -2.35, -24, 0], ["harpe", 3.55, -1.35, -50], ["batterie", 0.05, -2.85, 8], ["guitare", 3.95, 1.55, -78], ["tapis_luxe", 0.35, 0.55, 0, 1], ["lampe_luxe", -3.05, -2.35, 30], ["petit_train", 0.15, 1.15, 0]], vitrines=[[1.55, 0.95, -10], [3.10, 0.65, -36], [-2.95, 0.95, 36]], tenancier=[-2.15, -2.20, 16], clients=[[0.45, -0.75, 170], [2.25, -0.20, 200]],
                   actions=[["ecouter", 1.45, -1.55, 1.5, "Écouter un air", "note"]], marche=0.3)
I["verriere"] = dict(taille="L", papier=8, sol=10, rideaux="#8cc46a", teintes=["#e9806e", "#b98a5e", "#8dcfb0"], fenetres=[[150, 2], [210, 2]], props=[["comptoir", -1.85, -1.35, 18], ["seaux", 1.35, -2.75, -8], ["seaux", 2.95, -1.75, -46], ["podium", 0.35, -0.15, 0], ["podium", 1.85, 0.15, 0], ["podium", 3.20, 1.05, 0], ["podium", -3.15, 0.85, 0]],
                     meubles=[["monstera", -0.55, -3.05, 0], ["monstera", 3.95, 0.10, 40], ["bonsai", 0.55, -3.25, 0], ["jardiniere", 0.35, 1.65, 0], ["pot_fleurs", -3.25, -1.85, 0], ["pot_soleil", 2.15, 1.85, 0], ["plante_suspendue", -2.1, -3.0, 30, 0, 1.85], ["buis_lapin", -3.85, -0.35, 60], ["bain_oiseaux", -1.25, 1.75, 0]], vitrines=[[0.35, -0.15, 0], [1.85, 0.15, 0], [3.20, 1.05, 0], [-3.15, 0.85, 0]], tenancier=[-2.15, -2.10, 18], clients=[[0.55, -1.55, 180], [1.35, 1.15, 330]], actions=[], marche=0.3)
I["palais_jeux"] = dict(taille="XL", papier=7, sol=12, rideaux="#7a55c8", teintes=["#7a55c8", "#c79a6b", "#f7d95a"], fenetres=[[180, 1]], murs=[["tableau_quetes", 128, 1.05]],
                        props=[["comptoir_long", -3.55, -2.35, 24], ["trophees", -5.35, -0.55, 70], ["borne_jeu", 0.20, -4.05, 0], ["borne_jeu", 1.20, -4.05, 0], ["borne_jeu", 2.20, -3.95, -8], ["borne_jeu", 3.20, -3.75, -16], ["tapis_course", 5.15, -1.35, -66]],
                        meubles=[["borne_arcade", 4.35, -3.05, -34], ["flipper", 5.25, 0.75, -86], ["baby_foot", 1.75, -0.95, 0], ["billard", -1.55, 1.35, 90], ["distributeur_bonbons", -1.05, -4.15, 0], ["tapis_fantaisie", 1.75, 1.45, 0, 2], ["pouf", 1.15, 1.45, 0, 1], ["pouf", 2.35, 1.45, 0, 3], ["boule_facettes", 1.75, -0.95, 0], ["neon_etoile", 2.4, -4.4, -6, 0, 1.75], ["lampe_bulles", -4.55, 1.55, 40]],
                        tenancier=[-3.85, -3.20, 24], clients=[[0.20, -3.25, 180], [2.20, -3.15, 172], [1.75, -2.00, 0], [-2.55, 0.35, 40]], actions=[["palais", 1.70, -3.20, 2.2, "Choisir un jeu", "jeu"], ["lots", -4.70, -0.35, 1.3, "Échanger ses étoiles d'or", "cadeau"]], marche=0.3)
I["voisins"] = dict(taille="L", papier=3, sol=1, rideaux="#8a78cf", teintes=["#8a78cf", "#c79a6b", "#ffe38a"], fenetres=[[180, 2]], murs=[["tableau_quetes", 146, 1.05]],
                    props=[["bureau_mairie", -1.75, -1.55, 14], ["rayonnage1", 1.55, -3.15, -12], ["rayonnage2", 3.45, -1.75, -54], ["banc_long", 2.35, 1.25, 180]], meubles=[["canape_scandinave", 0.95, -1.35, 0, 1], ["table_basse", 0.95, -0.35, 0], ["service_the", 0.95, -0.35, 0, 0, 0.40], ["tapis_scandinave", 0.95, -0.45, 0, 1], ["monstera", 3.75, 0.35, 0], ["machine_ecrire", -2.25, -1.45, 14, 0, 0.78], ["globe", -3.65, -0.35, 60], ["lampe_scandinave", -3.25, -2.15, 30, 1], ["cadres_photos", -0.6, -3.55, 8, 0, 1.5]],
                    tenancier=[-2.05, -2.40, 14], clients=[[0.95, -1.35, 0], [2.35, 1.25, 180]], actions=[["annonces", -0.35, -2.75, 1.6, "Lire les petites annonces", "lettre"]], marche=0.3)


# ------------------------------------------------------------------------------------------------ maisons des futurs voisins, sur l'ile du joueur
def maisons(meubles):
    """Les six maisons a emporter : meme atelier que celles des premiers villageois."""
    V.F, V.BAT, V.INT = {k: f for k, f in F.items() if f.get("voisin")}, {}, {}
    V.FRENCH = {k: ("d'" if f["nom"][0] in "AEIOUÉÈ" else "de ") + f["nom"] for k, f in V.F.items()}
    V.TOITS = {"zephyr": "béret de peintre", "pepin": "casquette de détective", "ondine": "coquille et perle", "safran": "casque de planche", "bergamote": "bonnet à grandes oreilles", "braise": "toque de flammes"}
    V.PLUS = {"zephyr": ("etagere", "tabouret_reve"), "pepin": ("globe", "chaise"), "ondine": ("plante_reve", "pouf"), "safran": ("cactus", "pouf"), "bergamote": ("plante_reve", "fauteuil_nuage"), "braise": ("horloge_pied", "chaise")}
    V.plans(meubles)
    for k in V.F: B["chez_" + k] = V.BAT["chez_" + k]; I["chez_" + k] = V.INT["chez_" + k]


def ecrire():
    lire = lambda f: json.load(open(os.path.join(D, f)))
    m = lire("meubles.json")["objets"]; maisons(m); props = lire("props.json")["objets"]
    ico = os.path.join(D, "..", "assets", "icons"); manque = [b["icone"] for b in B.values() if b.get("icone") and not os.path.exists(os.path.join(ico, b["icone"] + ".png"))] + [a[5] for i in I.values() for a in i.get("actions", []) if not os.path.exists(os.path.join(ico, a[5] + ".png"))]
    manque += [x[0] for i in I.values() for x in i.get("meubles", []) if x[0] not in m] + [x[0] for i in I.values() for x in i.get("props", []) + i.get("murs", []) if x[0] not in props]
    print("manque :", sorted(set(manque)))
    json.dump(dict(batiments=B, interieurs=I, fiches=F, paroles=P, histoires=H), open(os.path.join(D, "ville.json"), "w"), ensure_ascii=False, indent=1)
    print(len(B), "lieux,", len(I), "interieurs,", len(F), "habitants,", len(H), "histoires")


if __name__ == "__main__":
    ecrire()
