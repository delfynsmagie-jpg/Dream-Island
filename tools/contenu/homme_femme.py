"""Homme et femme : a qui va chaque vetement, les nouveaux habits d'homme, les barbes, et la tenue proposee a chacun au debut du jeu.

python3 tools/contenu/homme_femme.py      (on peut le relancer : rien n'est ajoute deux fois)
Sorties : data/wardrobe.json (« pour » : « h » ou « f » ; sans « pour », l'habit va aux deux, chacun dans sa coupe), data/galerie.json (version homme de deux articles).
Ensuite : python3 tools/art/hommes.py (les coupes), puis les petites images : tools/dev/vignettes.tscn -- tenue neuf
"""
import json
import os

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")


def lire(n): return json.load(open(os.path.join(R, n), encoding="utf-8"))


B, P, N, G = "Chez Boréal", "Maison Paillette, à Belle-Étoile", "Les Étoffes du Ciel, au Monde des Nuages", "La Galerie des Merveilles"
R_ = "Chez Rustine, au Circuit Étincelle"

# --- a qui va quoi ---------------------------------------------------------------------------------------------------------------------------
FEMME_MAILLES = ["top_robe", "top_petales", "bottom_jupe", "bottom_collant", "shoes_ballerines", "hat_noeud"]
FEMME = ["paille_ruban", "bonnet_coeurs", "bob_fraises", "couronne_fete", "lunettes_coeur", "boucles_etoile", "sac_coeurs", "g_sac", "tee_fleuri", "tee_coeurs", "tee_fraises", "pull_coeurs", "sweat_coeurs",
         "sweat_fraises", "salopette_fleurs", "jean_coeurs", "short_fraises", "chaussons_coeurs", "bottes_fleurs", "ailes_fee"]
MIXTE = ["collant_eclair"]                       # un collant de sport
HOMME_MAILLES = ["top_chic", "hat_haut_de_forme"]
HOMME = ["pantalon_carreaux", "pantalon_gala", "pantalon_minuit"]


COIFFURES = {"f": ["carre", "queue", "chignons", "long", "tresses", "couettes", "vagues", "demi_queue", "couronne", "plongeant", "natte", "anglaises", "chignon_haut"], "h": ["epis", "ras", "degrade", "crete"]}      # pour le tirage au hasard ; toutes restent au choix


def C(a, b, c, d=None, p=None, pc=None):
    o = {"a": a, "b": b, "c": c}
    if d: o["d"] = d
    if p: o.update(p=p, pc=pc)
    return o


# --- les nouveaux habits d'homme ----------------------------------------------------------------------------------------------------------------
# id : (emplacement, nom, categorie, forme, echelle du motif, prix, ou, texte, couleurs, champs en plus)
NEUFS = {
    # au depart
    "chemise": ("top", "Chemisette", "Quotidien", "top_chemise", 7.0, 0, None, None, [C("#F6F1E4", "#C9D8E8", "#5B6B86"), C("#7FA9D6", "#F6F1E4", "#FFFFFF"), C("#8FB48A", "#F3EAD2", "#FFFFFF"), C("#3B4A6B", "#7F93BE", "#FFFFFF")], {}),
    "bermuda": ("bottom", "Bermuda", "Été", "bottom_bermuda", 7.0, 0, None, None, [C("#C9A877", "#8E6E45", "#FFFFFF"), C("#4F6E8E", "#2F4660", "#FFFFFF"), C("#6E7F5A", "#47553A", "#FFFFFF"), C("#8A5648", "#5B352C", "#FFFFFF")], {}),
    "souliers": ("shoes", "Souliers", "Élégant", "shoes_souliers", 7.0, 0, None, None, [C("#7A4A30", "#4A2A1C", "#2B1D18"), C("#2F2B33", "#5C5666", "#17151B"), C("#B98A55", "#7A5530", "#3A2A1E"), C("#5B2F36", "#8E5A60", "#241417")], {}),
    "gavroche": ("hat", "Casquette de gavroche", "Quotidien", "hat_gavroche", 7.0, 0, None, None, [C("#7D6B5A", "#5A4A3C", "#FFFFFF", p="carreaux", pc="#695848"), C("#4A5468", "#333B4C", "#FFFFFF", p="rayures", pc="#5B667C"), C("#8E7A4E", "#64532F", "#FFFFFF"), C("#3C3A44", "#26242C", "#FFFFFF")], {"plane": [0, 0.995, -0.095, 0.325]}),
    "papillon": ("neck", "Nœud papillon", "Élégant", "acc_papillon", 16.0, 0, None, None, [C("#B8323F", "#8A202B", "#FFFFFF"), C("#2B2F45", "#444A68", "#FFFFFF"), C("#2F7F6B", "#1F5A4B", "#FFFFFF"), C("#E0A83A", "#B27F22", "#FFFFFF")], {}),
    # chez Boreal
    "chemise_iles": ("top", "Chemise des îles", "Été", "top_chemise", 6.0, 290, B, "Elle sent la noix de coco. Personne ne sait pourquoi.", [C("#2F7FA8", "#F6F1E4", "#FFFFFF", p="fleurs", pc="#FFE08A"), C("#E4644F", "#FFF1DC", "#FFFFFF", p="fleurs", pc="#FFE9C9"), C("#2F8F6F", "#F6F1E4", "#FFFFFF", p="feuilles", pc="#8FD3A8"), C("#3A3F6B", "#F2C14E", "#FFFFFF", p="fleurs", pc="#8E9BE0")], {}),
    "chemise_bucheron": ("top", "Chemise de bûcheron", "Quotidien", "top_chemise", 8.0, 290, B, "Les arbres la saluent. De loin.", [C("#B23A3A", "#7D2530", "#F6F1E4", p="carreaux", pc="#6F1F2A"), C("#3F6E8E", "#28475E", "#F6F1E4", p="carreaux", pc="#274A63"), C("#4E7A4A", "#2F4F2E", "#F6F1E4", p="carreaux", pc="#30522F"), C("#C98A3A", "#7D5320", "#F6F1E4", p="carreaux", pc="#8E5C22")], {}),
    "chemise_marin": ("top", "Chemise de marin", "Été", "top_chemise", 7.0, 260, B, "Repassée par le vent du large.", [C("#F8F6EE", "#2F4F7E", "#FFFFFF", p="rayures", pc="#3F68A3"), C("#2F4F7E", "#F8F6EE", "#FFFFFF", p="rayures", pc="#5B80B8"), C("#F8F6EE", "#B23A3A", "#FFFFFF", p="rayures", pc="#D0605A")], {}),
    "chemise_poissons": ("top", "Chemise du pêcheur", "Été", "top_chemise", 8.0, 290, B, "Ça ne mord pas plus, mais ça se voit de loin.", [C("#5AA9C8", "#F6F1E4", "#FFFFFF", p="poissons", pc="#E9F7FF"), C("#F0B24A", "#7D5320", "#FFFFFF", p="poissons", pc="#FFF1DC"), C("#3A4A6E", "#F2C14E", "#FFFFFF", p="poissons", pc="#8FB2E3")], {}),
    "chemise_vagues": ("top", "Chemise de la baie", "Été", "top_chemise", 7.0, 290, B, "À marée haute, elle se boutonne toute seule.", [C("#7FC3D9", "#FFFFFF", "#FFFFFF", p="vagues", pc="#CDEBF4"), C("#4B5FA8", "#FFFFFF", "#FFFFFF", p="vagues", pc="#7F93D6"), C("#F0D9A8", "#B07A3A", "#FFFFFF", p="vagues", pc="#D9B878")], {}),
    "chemise_noctambule": ("top", "Chemise du noctambule", "Fantaisie", "top_chemise", 7.0, 320, B, "Elle ne se couche jamais avant la lune.", [C("#2A2C5A", "#F2C14E", "#FFFFFF", p="lunes", pc="#FFE08A"), C("#3F2F5E", "#C9B2F2", "#FFFFFF", p="etoiles", pc="#E3DAFA"), C("#1F3F4E", "#7FD0C0", "#FFFFFF", p="lunes", pc="#BFEFE4")], {}),
    "blouson_aviateur": ("top", "Blouson d'aviateur", "Quotidien", "top_blouson", 7.0, 680, B, "Le Commandant Altaïr a presque le même. Presque.", [C("#7A4A2E", "#4E2D1B", "#E8D9A8"), C("#2F2B33", "#17151B", "#C9C6D2"), C("#5E6B45", "#3B452A", "#F2C14E"), C("#8A5A3E", "#EADBC0", "#FFFFFF")], {}),
    "blouson_equipe_rayures": ("top", "Blouson du champion", "Sport", "top_blouson", 7.0, 560, B, "Champion de quoi ? On ne lui a jamais demandé.", [C("#B8323F", "#F6F1E4", "#FFFFFF"), C("#2F4F8E", "#F2C14E", "#FFFFFF"), C("#2F6F5B", "#F6F1E4", "#FFFFFF"), C("#33303F", "#E4574F", "#FFFFFF")], {}),
    "blouson_eclair": ("top", "Blouson éclair", "Sport", "top_blouson", 7.0, 590, B, "Il arrive toujours avant toi.", [C("#3A3F6B", "#FFD45E", "#FFFFFF", p="zigzag", pc="#5B63A3"), C("#E4574F", "#FFF1DC", "#FFFFFF", p="zigzag", pc="#F08A7E"), C("#2F7F8E", "#BFEFE4", "#FFFFFF", p="zigzag", pc="#4FA8B8")], {}),
    "veste_marine": ("top", "Veste marine", "Élégant", "top_veste", 6.0, 780, B, "Les boutons sont dorés. Le capitaine, un peu moins.", [C("#2B3A5E", "#D9A83A", "#F8F6EE", "#B8323F"), C("#3E3A44", "#8E8A98", "#F8F6EE", "#4F7FBF"), C("#5A3F2E", "#A8834E", "#F8F1DC", "#2F6F5B")], {}),
    "veste_tweed": ("top", "Veste de tweed", "Élégant", "top_veste", 9.0, 820, B, "Idéale pour marcher les mains dans le dos en réfléchissant.", [C("#8E7A5A", "#5E4C34", "#F8F1DC", "#6B2F36", "carreaux", "#75633F"), C("#5F6E6A", "#3A4542", "#F8F6EE", "#C98A3A", "carreaux", "#4B5955"), C("#7A5A66", "#4E3540", "#F8F1DC", "#2F4F6E", "carreaux", "#644753")], {}),
    "veste_velours": ("top", "Veste de velours", "Fantaisie", "top_veste", 7.0, 860, B, "Les coudes connaissent toutes les tables du café.", [C("#6E2F45", "#3F1B28", "#F8F1DC", "#E0A83A"), C("#2F5E4E", "#1B382E", "#F8F1DC", "#D9704A"), C("#3F3A7E", "#25224E", "#F8F6EE", "#8FD0E0")], {}),
    "bermuda_carreaux": ("bottom", "Bermuda à carreaux", "Été", "bottom_bermuda", 8.0, 250, B, "Il a une poche pour la crème solaire et une pour l'oublier.", [C("#C9A877", "#8E6E45", "#FFFFFF", p="carreaux", pc="#A98654"), C("#5B80B8", "#2F4F7E", "#FFFFFF", p="carreaux", pc="#3F68A3"), C("#7F9A6A", "#4E6440", "#FFFFFF", p="carreaux", pc="#607A4E")], {}),
    "bermuda_vagues": ("bottom", "Bermuda de surf", "Été", "bottom_bermuda", 7.0, 260, B, "Sec en cinq minutes. Mouillé en deux secondes.", [C("#2F8FA8", "#F6F1E4", "#FFFFFF", p="vagues", pc="#8FD8E8"), C("#E4644F", "#FFF1DC", "#FFFFFF", p="vagues", pc="#FFB49E"), C("#3A3F6B", "#F2C14E", "#FFFFFF", p="vagues", pc="#7F88D0")], {}),
    "bermuda_poissons": ("bottom", "Bermuda aux poissons", "Été", "bottom_bermuda", 8.0, 250, B, "Ils nagent dans le sens de la marche.", [C("#F0D9A8", "#B07A3A", "#FFFFFF", p="poissons", pc="#5AA9C8"), C("#4F6E8E", "#2F4660", "#FFFFFF", p="poissons", pc="#A8D0EC"), C("#E9A06A", "#A85F30", "#FFFFFF", p="poissons", pc="#FFF1DC")], {}),
    "cargo": ("bottom", "Pantalon à poches", "Quotidien", "bottom_cargo", 7.0, 340, B, "Six poches. On cherche encore ce qu'il y a dans la cinquième.", [C("#7F7A55", "#56522F", "#FFFFFF"), C("#4A4E5E", "#2F323E", "#FFFFFF"), C("#A8875A", "#75592F", "#FFFFFF"), C("#33303F", "#5E5A70", "#FFFFFF")], {}),
    "cargo_feuilles": ("bottom", "Pantalon d'explorateur", "Nature", "bottom_cargo", 7.0, 380, B, "Accroupi dans un buisson, on ne voit plus que toi au-dessus.", [C("#6E7F4E", "#47552F", "#FFFFFF", p="feuilles", pc="#566638"), C("#8A7A5A", "#5E5236", "#FFFFFF", p="feuilles", pc="#6F6042"), C("#4E6A78", "#30444E", "#FFFFFF", p="feuilles", pc="#3C545F")], {}),
    "jean_garage": ("bottom", "Jean de garagiste", "Quotidien", "bottom_jean", 7.0, 320, B, "Fait pour se glisser sous une voiture. Ou sous une table.", [C("#3F6288", "#27405C", "#FFFFFF", p="rayures", pc="#56799F"), C("#4A4E5E", "#2F323E", "#FFFFFF", p="rayures", pc="#626779"), C("#7A5A3E", "#523A26", "#FFFFFF", p="rayures", pc="#946F4F")], {}),
    "pantalon_golf": ("bottom", "Pantalon de golfeur", "Élégant", "bottom_jean", 9.0, 420, B, "Trois trous dans la journée, et aucun dans le pantalon.", [C("#F0E3C4", "#B07A3A", "#FFFFFF", p="losanges", pc="#C98A5A"), C("#3E5E57", "#253A36", "#FFFFFF", p="losanges", pc="#D9B24A"), C("#5B6BA8", "#38437A", "#FFFFFF", p="losanges", pc="#A9C4F0")], {}),
    "cargo_montagne": ("bottom", "Pantalon de montagne", "Nature", "bottom_cargo", 7.0, 380, B, "Il connaît tous les raccourcis. Ils montent.", [C("#4F6E8E", "#2F4660", "#FFFFFF", p="zigzag", pc="#6C8DAF"), C("#8E5A3E", "#5E3826", "#FFFFFF", p="zigzag", pc="#AA7352"), C("#565A48", "#383B2E", "#FFFFFF", p="zigzag", pc="#72775F")], {}),
    "bermuda_matelot": ("bottom", "Bermuda de matelot", "Été", "bottom_bermuda", 7.0, 260, B, "Une rayure par vague rencontrée. Il lui en manque quelques-unes.", [C("#F8F6EE", "#2F4F7E", "#FFFFFF", p="rayures", pc="#3F68A3"), C("#2F4F7E", "#F8F6EE", "#FFFFFF", p="rayures", pc="#6E93C8"), C("#F8F6EE", "#B23A3A", "#FFFFFF", p="rayures", pc="#D0605A")], {}),
    "bermuda_jungle": ("bottom", "Bermuda de la jungle", "Nature", "bottom_bermuda", 7.0, 260, B, "Les perroquets te prennent pour un buisson bien élevé.", [C("#2F7F5E", "#1E5A41", "#FFFFFF", p="feuilles", pc="#7FCB9A"), C("#E0A83A", "#A8761F", "#FFFFFF", p="feuilles", pc="#3F7F55"), C("#25405E", "#172A40", "#FFFFFF", p="feuilles", pc="#4FA8A0")], {}),
    "sac_expedition": ("bag", "Sac d'expédition", "Nature", "acc_sac_dos", 8.0, 420, B, "Douze poches. La clé est toujours dans la treizième.", [C("#5E6B45", "#3B452A", "#FFE08A", p="zigzag", pc="#79885C"), C("#8A5A3E", "#5B3826", "#FFE08A", p="zigzag", pc="#A87452"), C("#34507A", "#213557", "#FFE08A", p="zigzag", pc="#4F6F9E")], {}),
    "souliers_bicolores": ("shoes", "Souliers bicolores", "Fantaisie", "shoes_souliers", 7.0, 380, B, "Le pied gauche danse le jazz. Le droit suit.", [C("#F6F1E4", "#7A4A30", "#3A241A"), C("#F6F1E4", "#2B2F45", "#17192A"), C("#E9C98E", "#B8323F", "#5B1F28")], {}),
    "souliers_ville": ("shoes", "Souliers cirés", "Élégant", "shoes_souliers", 7.0, 360, B, "On les entend penser sur le parquet.", [C("#4A2A1C", "#8E5E3A", "#1F1310"), C("#2B2B38", "#7F7F9A", "#121218"), C("#6B2F36", "#A8606A", "#2A1216")], {}),
    "feutre": ("hat", "Chapeau de feutre", "Élégant", "hat_feutre", 7.0, 480, B, "Incliné, il pose des questions. Droit, il y répond.", [C("#6B5648", "#3A2A22", "#FFFFFF"), C("#3E4456", "#1F2330", "#FFFFFF"), C("#A08A6A", "#6B2F36", "#FFFFFF"), C("#3F5248", "#C9A24B", "#FFFFFF")], {"plane": [0, 1, 0, 0.325]}),
    "gavroche_tweed": ("hat", "Gavroche de tweed", "Quotidien", "hat_gavroche", 9.0, 300, B, "Elle connaît un raccourci pour chaque rue.", [C("#8E7A5A", "#5E4C34", "#FFFFFF", p="carreaux", pc="#75633F"), C("#5F6E6A", "#3A4542", "#FFFFFF", p="carreaux", pc="#4B5955"), C("#7A3F45", "#4E252A", "#FFFFFF", p="carreaux", pc="#5F2E34")], {"plane": [0, 0.995, -0.095, 0.325]}),
    "cravate": ("neck", "Cravate", "Élégant", "acc_cravate", 12.0, 160, B, "Trois tours, un passage, et on respire encore. Bravo.", [C("#B8323F", "#8A202B", "#FFFFFF"), C("#2F4F8E", "#1F3663", "#FFFFFF"), C("#2F6F5B", "#1E4C3E", "#FFFFFF"), C("#33303F", "#55506A", "#FFFFFF")], {}),
    "cravate_rayures": ("neck", "Cravate du collège", "Quotidien", "acc_cravate", 14.0, 190, B, "Les rayures montent vers la tête. C'est bon signe.", [C("#7D2530", "#5B1822", "#FFFFFF", p="zigzag", pc="#E0A83A"), C("#2B3A5E", "#1B2740", "#FFFFFF", p="zigzag", pc="#A8C4EC"), C("#2F5E4E", "#1B382E", "#FFFFFF", p="zigzag", pc="#D9E6B0")], {}),
    "cravate_poissons": ("neck", "Cravate aux poissons", "Fantaisie", "acc_cravate", 14.0, 190, B, "Nérée la met pour les grandes marées.", [C("#5AA9C8", "#2F7FA8", "#FFFFFF", p="poissons", pc="#FFFFFF"), C("#F0A24A", "#B8701F", "#FFFFFF", p="poissons", pc="#FFF1DC"), C("#3A3F6B", "#25294A", "#FFFFFF", p="poissons", pc="#FFE08A")], {}),
    "papillon_pois": ("neck", "Papillon à pois", "Fantaisie", "acc_papillon", 18.0, 170, B, "Il ne vole pas. Il réfléchit.", [C("#B8323F", "#7D1F2A", "#FFFFFF", p="pois", pc="#FFF1DC"), C("#2B3A5E", "#1B2740", "#FFFFFF", p="pois", pc="#FFFFFF"), C("#E0A83A", "#A8761F", "#FFFFFF", p="pois", pc="#FFFFFF")], {}),
    # Maison Paillette
    "smoking_blanc": ("top", "Smoking blanc", "Élégant", "top_veste", 6.0, 1500, P, "Attention à la sauce. Vraiment.", [C("#FBF7EE", "#2A2733", "#FFFFFF", "#2A2733"), C("#26242F", "#4A4660", "#FFFFFF", "#26242F"), C("#5E1F33", "#26141B", "#FFFFFF", "#26141B")], {"ville": True}),
    "blouson_neon": ("top", "Blouson de minuit", "Fantaisie", "top_blouson", 7.0, 1250, P, "Les réverbères se retournent sur son passage.", [C("#26243F", "#4FE0E8", "#FF7FD0"), C("#3A1F4E", "#FF8FC0", "#FFE08A"), C("#1F3A3F", "#A8F06A", "#FFFFFF")], {"ville": True}),
    "souliers_laques": ("shoes", "Souliers laqués", "Élégant", "shoes_souliers", 7.0, 560, P, "Ils claquent. Le trottoir applaudit.", [C("#1F1D26", "#8E8AA8", "#0F0E14"), C("#5B1F2E", "#C98A9A", "#240C12"), C("#F6F1E4", "#C9A24B", "#8E7A4E")], {"ville": True}),
    "feutre_jazz": ("hat", "Feutre du trompettiste", "Élégant", "hat_feutre", 7.0, 980, P, "Il reste une note coincée sous le ruban.", [C("#2B2838", "#E0A83A", "#FFFFFF"), C("#F6F1E4", "#2B2838", "#FFFFFF"), C("#4E2333", "#E9C9A8", "#FFFFFF")], {"ville": True, "plane": [0, 1, 0, 0.325]}),
    # la piste de rollers
    "blouson_piste": ("top", "Blouson de pilote", "Sport", "top_blouson", 7.0, 0, R_, "Il penche tout seul dans les virages.", [C("#FF7FA8", "#FFFFFF", "#FFE08A", p="etoiles", pc="#FFFFFF"), C("#4FC3F0", "#FFFFFF", "#FFE08A", p="etoiles", pc="#FFFFFF"), C("#5B4BB5", "#FFE08A", "#FFFFFF", p="etoiles", pc="#FFE08A")], {"points": 220}),
    # le Monde des Nuages
    "souliers_aube": ("shoes", "Souliers d'aube", "Élégant", "shoes_souliers", 7.0, 2600, N, "La rosée glisse dessus en s'excusant.", [C("#FFD9C4", "#F58FA8", "#FFFFFF"), C("#C9DDFF", "#7F93E0", "#FFFFFF"), C("#FFF1C9", "#E0A83A", "#FFFFFF")], {"nuee": True}),
    "chemise_ciel": ("top", "Chemise de plein ciel", "Fantaisie", "top_chemise", 7.0, 2900, N, "Une moitié de matin, une moitié de soir.", [C("#A9D0FF", "#FFFFFF", "#FFD36B", p="nuages", pc="#FFFFFF"), C("#FFC4DA", "#FFFFFF", "#FFD36B", p="nuages", pc="#FFFFFF"), C("#2A2C66", "#FFD36B", "#FFFFFF", p="nuages", pc="#6E78C8")], {"nuee": True}),
    # la Galerie des Merveilles : la version homme de deux articles
    "g_veste_petales": ("top", "Veste en pétales", "Nature", "top_veste", 7.0, 0, G, "Vingt-cinq pétales, cousus un par un sur les revers. Il en tombe, mais il n'en manque jamais.", [C("#7E2F4E", "#F58FB4", "#FFF4EC", "#FFC0D4", "fleurs", "#A84A6E"), C("#3A3468", "#8F7EE6", "#FFFFFF", "#C3B4F7", "fleurs", "#5B52A0"), C("#7A4A1E", "#F7A24B", "#FFF4E0", "#FFCB7A", "fleurs", "#A86A2E"), C("#1F4E7A", "#6FB4EE", "#FFFFFF", "#B4DAF7", "fleurs", "#3A74A8")], {"galerie": True, "fx": "petales"}),
    "g_sac_aventure": ("bag", "Sac d'aventurier", "Fantaisie", "acc_sac_dos", 8.0, 0, G, "On y range tout ce qui pourrait servir. Il est donc toujours trop petit.", [C("#7A4A2E", "#E0A83A", "#FFE08A"), C("#2F4F6E", "#C9DDEE", "#FFE08A"), C("#4E5E3A", "#D9C48A", "#FFE08A"), C("#33303F", "#E4574F", "#FFE08A")], {"galerie": True}),
}

BARBES = [("sans", "Sans barbe"), ("moustache", "Moustache"), ("guidon", "Moustache à guidon"), ("bouc", "Bouc"), ("courte", "Barbe courte"), ("longue", "Grande barbe")]

DEPART = {
    "h": {"hair": 25, "eyes": 1, "brows": 2, "mouth": 0, "cheeks": 0, "top": ["pyjama", 0], "bottom": ["jogging", 0], "shoes": ["chaussons", 0], "hat": ["bonnet_nuit", 0]},
    "f": {"hair": 4, "eyes": 3, "brows": 1, "mouth": 3, "cheeks": 0, "top": ["pyjama", 1], "bottom": ["jogging", 1], "shoes": ["chaussons", 1], "hat": ["bonnet_nuit", 1]},
}


def main():
    p = os.path.join(R, "wardrobe.json"); w = json.load(open(p, encoding="utf-8"))
    par = {i["id"]: i for i in w["items"]}
    for k, (slot, nom, cat, forme, ech, prix, ou, texte, cols, plus) in NEUFS.items():
        o = {"id": k, "slot": slot, "name": nom, "cat": cat, "mesh": forme, "scale": ech, "colors": cols}
        if ou and ou != G: o["prix"] = prix
        if ou: o["verrou"] = ou
        if texte: o["desc"] = texte
        o.update(plus)
        if k in par: par[k].clear(); par[k].update(o)
        else: w["items"].append(o); par[k] = o
    for i in w["items"]:
        avant = i.pop("pour", None)
        if i["id"] in MIXTE: continue
        if i["mesh"] in FEMME_MAILLES or i["id"] in FEMME: i["pour"] = "f"
        elif i["mesh"] in HOMME_MAILLES or i["id"] in HOMME or i["id"] in NEUFS: i["pour"] = "h"
        elif avant: i["pour"] = avant                # range par un autre outil (tools/contenu/bijoux.py)
    for k in FEMME + MIXTE + HOMME:
        assert k in par, k
    for h in w["hair"]:
        avant = h.pop("pour", None)
        for c, l in COIFFURES.items():
            if h["id"] in l: h["pour"] = c
        if avant and "pour" not in h: h["pour"] = avant      # celles de tools/contenu/bijoux.py
    w["beards"] = [{"id": a, "name": b} for a, b in BARBES]
    w["depart"] = DEPART
    json.dump(w, open(p, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
    p = os.path.join(R, "galerie.json"); g = json.load(open(p, encoding="utf-8"))
    for a in g["articles"]:
        for ident, neuf, genre in (("robe_petales", "g_veste_petales", "Haut"), ("sac", "g_sac_aventure", "Dans le dos")):
            if a["id"] == ident:
                a["homme"] = {"nom": NEUFS[neuf][1], "desc": NEUFS[neuf][7], "genre": genre, "tenue": [neuf], "image": ident + "_h"}
    json.dump(g, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    n = {"h": 0, "f": 0, "": 0}
    for i in w["items"]: n[i.get("pour", "")] += 1
    print("homme %(h)d, femme %(f)d, les deux %()d" % n)
    for ou, test in (("depart", lambda i: "verrou" not in i), ("Boreal", lambda i: i.get("verrou") == B), ("Paillette", lambda i: "ville" in i), ("Rustine", lambda i: "points" in i), ("Nuages", lambda i: "nuee" in i), ("Galerie", lambda i: "galerie" in i)):
        l = [i for i in w["items"] if test(i)]
        print("%-10s homme %d, femme %d, les deux %d" % (ou, sum(i.get("pour") == "h" for i in l), sum(i.get("pour") == "f" for i in l), sum("pour" not in i for i in l)))


if __name__ == "__main__":
    main()
