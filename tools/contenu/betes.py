"""Compagnons et betes de la ferme : especes, couleurs, noms proposes, gouts et trouvailles. Ecrit data/compagnons.json."""
import json
import os

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")

# cle : cle de niveau qui ouvre l'espece ; aime : ce qui lui fait briller les yeux ; mange : genres d'objets acceptes ;
# trouve : [objet, chances, coeurs necessaires]
ESPECES = {
    "chiot": dict(nom="Chiot", genre="m", cle="compagnon", cri="jappe", desc="Un petit rêve de chiot. Il est persuadé que tout est une balle.", robe=[0, 1, 1],
                  aime=["carotte", "poisson_grille", "brochette"], mange=["plat", "poisson", "fruit"],
                  trouve=[["branche", 6, 0], ["caillou", 6, 0], ["bois", 5, 0], ["argile", 5, 1], ["minerai", 4, 2], ["pomme_de_pin", 3, 0], ["cristal", 2, 4], ["poussiere_etoile", 1, 5]]),
    "chaton": dict(nom="Chaton", genre="m", cle="compagnon", cri="miaou", desc="Il t'a choisi. Tu n'as pas vraiment eu ton mot à dire.", robe=[5, 0, 3],
                   aime=["poisson_grille", "glace", "creme"], mange=["poisson", "plat"],
                   trouve=[["fibre", 6, 0], ["coquillage_eventail", 5, 0], ["etoile_de_mer", 4, 0], ["bouteille", 2, 1], ["coquillage_nacre", 3, 2], ["poussiere_etoile", 2, 4], ["cristal", 1, 5]]),
    "lapin": dict(nom="Lapin", genre="m", cle="compagnon", cri="couine", desc="Rien à voir avec Brume : lui, c'est un petit rêve tout rond. Et très pressé.", robe=[2, 0, 4],
                  aime=["carotte", "salade", "radis"], mange=["legume", "fruit", "fleur"],
                  trouve=[["graine_carotte", 5, 0], ["graine_radis", 5, 0], ["champignon", 5, 0], ["graine_fraise", 3, 1], ["fraise", 4, 1], ["graine_pasteque", 2, 3], ["engrais", 3, 2], ["poussiere_etoile", 1, 5]]),
    "nuageon": dict(nom="Nuageon", genre="m", cle="compagnon2", cri="nuage", desc="Il est tombé du lit, un matin de grand vent. Le lit était un nuage.", robe=[11, 0, 2],
                    aime=["perle_reve", "glace", "limonade", "cerise"], mange=["fruit", "fleur", "plat"],
                    trouve=[["fibre", 5, 0], ["coton", 4, 0], ["jacinthe", 4, 0], ["marguerite", 4, 0], ["poussiere_etoile", 3, 2], ["flocon", 2, 1], ["perle_reve", 1, 5]]),
    # celui-la ne s'adopte pas chez Brume : il sort d'un oeuf, tout au fond de la grotte
    "dragonnet": dict(nom="Dragonnet", genre="m", cle="grotte", cadeau=True, cri="ronron", desc="Il a dormi cent ans dans son œuf. Ça fait cent ans de câlins à rattraper.", robe=[13, 1, 0],
                      aime=["champilune", "risotto_lune", "brochette_lune", "tomate"], mange=["plat", "plante", "legume"],
                      trouve=[["quartz", 5, 0], ["minerai", 4, 0], ["champilune", 4, 0], ["amethyste", 3, 1], ["poussiere_etoile", 3, 2], ["cristal", 2, 3], ["larme_lune", 1, 5]]),
    # ni celui-la : il joue a cache-cache, la nuit, sur l'ilot oublie du Monde des Nuages
    "baleineau": dict(nom="Baleineau", genre="m", cle="nuages", cadeau=True, cri="petite_baleine", desc="Il jouait à cache-cache avec sa mère. Il a gagné : personne ne l'avait trouvé avant toi.", robe=[10, 0, 2],
                      aime=["barbe_nuage", "sorbet_arc", "perle_reve", "coton_nuage"], mange=["plat", "poisson", "fruit"],
                      trouve=[["coton_nuage", 5, 0], ["etoile_de_mer", 4, 0], ["coquillage_nacre", 4, 0], ["eclat_soleil", 3, 1], ["plume_aurore", 3, 2], ["poussiere_etoile", 2, 3], ["fil_lumiere", 1, 4], ["goutte_arc", 1, 5]]),
}
PELAGES = [["Caramel", "#E0A060"], ["Chocolat", "#7A5138"], ["Crème", "#F3E3C8"], ["Neige", "#FBF7F0"], ["Nuit", "#4F4A66"], ["Cendre", "#A9A7B8"], ["Roux", "#E07B45"], ["Miel", "#F2C066"], ["Rose", "#F2A9BC"], ["Menthe", "#8FD6B4"],
           ["Ciel", "#8FC7E8"], ["Lavande", "#B9A5E8"], ["Corail", "#F0806E"], ["Mousse", "#8DAF6A"]]
VENTRES = [["Blanc", "#FFFFFF"], ["Vanille", "#FFF3E0"], ["Sable", "#F0D9B0"], ["Rose pâle", "#FFDCE4"], ["Bleu pâle", "#DCEFFB"], ["Gris perle", "#D5D2DE"], ["Cacao", "#B98A66"], ["Nuit", "#5B5470"]]
COLLIERS = [["Sans collier", ""], ["Rouge", "#E05A4E"], ["Soleil", "#F7C948"], ["Turquoise", "#3FA7A0"], ["Bleu", "#5B7FE0"], ["Violet", "#8F7EE6"], ["Rose", "#F58FB0"], ["Vert", "#6DAF5C"], ["Blanc", "#FFFFFF"], ["Nuit", "#3E3A52"]]
NOMS = ["Biscuit", "Pépin", "Moka", "Noisette", "Flocon", "Réglisse", "Praline", "Ziggy", "Nougat", "Plume", "Gribouille", "Pistache", "Mousse", "Tornade", "Bulle", "Cannelle", "Luciole", "Guimauve", "Zéphyr", "Cookie", "Olive", "Pompon", "Filou", "Coquelicot"]
# coeurs : points a partir desquels chaque coeur est plein ; places : cle de niveau et don demande par Brume pour chaque compagnon
COEURS = [12, 32, 64, 110, 170]
PLACES = [["compagnon", 0], ["compagnon2", 1200], ["compagnon3", 3000], ["compagnon4", 6000], ["compagnon5", 10000]]

FERME = {
    "poule": dict(nom="Poule", genre="f", cle="ferme", prix=450, cri="cot", donne="oeuf", mange=["ble", "mais", "graine"], repas="du blé, du maïs ou n'importe quelles graines",
                  robes=[["Blanche", "#FFFFFF", "#FFF0D8", "#E05A4E"], ["Rousse", "#B5673F", "#E8B27A", "#E05A4E"], ["Noire", "#4A4457", "#6E6680", "#E0475A"], ["Cendrée", "#A9A7B8", "#E9E5F0", "#E86A5C"], ["Dorée", "#EDB24A", "#FFE3A0", "#E05A4E"], ["Bleue", "#8FB8E0", "#E3F1FC", "#F58FB0"]],
                  noms=["Cocotte", "Plumette", "Georgette", "Mirabelle", "Poupoule", "Ginette", "Paillette", "Roussette", "Caquette", "Suzon", "Huguette", "Pâquerette"]),
    "mouton": dict(nom="Mouton", genre="m", cle="moutons", prix=1200, cri="bele", donne="laine", mange=["fibre", "salade", "chou"], repas="des fibres, de la salade ou du chou",
                   robes=[["Blanc", "#FFF8EC", "#6B5560", ""], ["Crème", "#FFEFD2", "#EBC9A0", ""], ["Brun", "#A47C62", "#4F3E40", ""], ["Rose", "#FBD0DA", "#8A5A6B", ""], ["Bleu nuit", "#93A6DA", "#3E3A52", ""]],
                   noms=["Nuage", "Bouclette", "Pelote", "Moustique", "Tricot", "Bélinda", "Chaussette", "Édredon", "Frisette", "Barnabé", "Duvet", "Câlin"]),
    "abeille": dict(nom="Abeilles", genre="f", cle="ruches", prix=0, cri="bourdonne", donne="miel", mange=[], repas="", robes=[["Dorées", "", "", ""]], noms=["Les abeilles"]),
}

if __name__ == "__main__":
    items = json.load(open(os.path.join(D, "objets.json"))); faune = json.load(open(os.path.join(D, "faune.json")))
    for k, e in ESPECES.items():
        e["aime"] = ["biscuit_os"] + [x for x in e["aime"] if x in items or x in faune]; manque = [t[0] for t in e["trouve"] if t[0] not in items]; assert not manque, (k, manque)
    json.dump(dict(especes=ESPECES, pelages=PELAGES, ventres=VENTRES, colliers=COLLIERS, noms=NOMS, coeurs=COEURS, places=PLACES, ferme=FERME), open(os.path.join(D, "compagnons.json"), "w"), ensure_ascii=False, indent=1)
    print(len(ESPECES), "compagnons,", len(FERME), "betes de ferme")
