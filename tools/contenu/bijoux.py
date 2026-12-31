"""Lunettes, oreilles et tenues de course de la 0.24, ajoutees a data/wardrobe.json. Relancable sans doublon.

python3 tools/contenu/bijoux.py ; les formes viennent de tools/art/bijoux.py et tools/art/pilotes.py ; puis les petites images : tools/dev/vignettes.tscn -- tenue neuf
"""
import json
import os

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "wardrobe.json")
B, P, N = "Chez Boréal", "Maison Paillette, à Belle-Étoile", "Les Étoffes du Ciel, au Monde des Nuages"
KLAXON, BEQUILLE = "Chez Cambouis, au Circuit Étincelle", "Chez Pétarade, au Circuit Étincelle"


def C(a, b, c, d=None, p=None, pc=None):
    o = {"a": a, "b": b, "c": c}
    if d: o["d"] = d
    if p: o.update(p=p, pc=pc)
    return o


def L(id_, nom, mesh, pour, prix, ou, desc, colors, **k):
    return dict({"id": id_, "slot": "glasses", "name": nom, "cat": k.pop("cat", "Lunettes"), "mesh": mesh, "scale": 1.0, "colors": colors, "prix": prix, "verrou": ou, "desc": desc}, **({"pour": pour} if pour else {}), **k)


def O(id_, nom, mesh, pour, prix, ou, desc, colors, **k):
    return dict(L(id_, nom, mesh, pour, prix, ou, desc, colors, cat="Oreilles", **k), slot="jewel")


NEUFS = [
    # --- lunettes d'homme
    L("lunettes_carrees", "Lunettes carrées", "acc_lunettes_carrees", "h", 320, B, "On a tout de suite l'air d'avoir lu le livre.", [C("#3A3148", "#E8C878", "#FFFFFF"), C("#8A5A3C", "#F2C879", "#FFFFFF"), C("#2F6FB0", "#FFFFFF", "#FFFFFF"), C("#C9483F", "#FFE3B0", "#FFFFFF")]),
    L("lunettes_aviateur", "Lunettes d'aviateur", "acc_lunettes_aviateur", "h", 650, B, "Pour regarder le ciel comme si on le connaissait.", [C("#E3B04B", "#4F7A5A", "#F4FFF2"), C("#C9D2E3", "#3F6FA8", "#EAF6FF"), C("#33304A", "#E08A3C", "#FFF3DC"), C("#E3B04B", "#7A4A8C", "#FBEAFF")]),
    L("lunettes_coureur", "Lunettes de coureur", "acc_lunettes_sport", "h", 780, B, "Elles coupent le vent. Le vent boude.", [C("#2E2B44", "#FF7A4D", "#FFE9C9"), C("#FFFFFF", "#3FA7E0", "#EAF9FF"), C("#3C7A4E", "#F2C53D", "#FFF9D8"), C("#D8433C", "#3B3858", "#FFFFFF")]),
    L("lunettes_noires", "Lunettes noires", "acc_lunettes_soleil", "h", 900, P, "Personne ne sait où tu regardes. Même pas toi.", [C("#2B2838", "#3A3654", "#C9C6E8"), C("#8C5A36", "#4A3326", "#FFE2B8"), C("#F4F1EA", "#3D4A66", "#FFFFFF"), C("#1F5F6B", "#23384A", "#CFF4F2")]),
    L("monocle", "Monocle", "acc_monocle", "h", 1400, P, "« Tiens donc. » On le dit mieux avec un monocle.", [C("#E3B04B", "#FFE7A8", "#FFFFFF"), C("#C9D2E3", "#FFFFFF", "#FFFFFF"), C("#B9705A", "#F6CDB0", "#FFFFFF")]),
    # --- lunettes de femme
    L("lunettes_papillon", "Lunettes papillon", "acc_lunettes_papillon", "f", 420, B, "Le coin des yeux s'envole un peu.", [C("#D8415E", "#FFFFFF", "#FFF2C8"), C("#2B2838", "#FFFFFF", "#FFD98A"), C("#3FA9A3", "#FFFFFF", "#FFFFFF"), C("#8F6FEA", "#FFFFFF", "#FFE0F2")]),
    L("lunettes_fleuries", "Lunettes fleuries", "acc_lunettes_fleurs", "f", 560, B, "Deux marguerites, et le monde sent bon.", [C("#FFFFFF", "#FFC64D", "#F2A53A"), C("#FF9CC0", "#FF6F9F", "#FFFFFF"), C("#B79CF2", "#7E5FD8", "#FFFFFF"), C("#7FD0F2", "#3F9FD8", "#FFFFFF")]),
    L("lunettes_perles", "Lunettes à perles", "acc_lunettes_perles", "f", 950, P, "La chaînette évite de les perdre. Les perles évitent de s'ennuyer.", [C("#E3B04B", "#E3B04B", "#FFF7EC"), C("#C9D2E3", "#C9D2E3", "#FFD9E6"), C("#D98A86", "#D98A86", "#FFF7EC")]),
    L("lunettes_star", "Lunettes de star", "acc_lunettes_star", "f", 1200, P, "Pas de photos, s'il vous plaît. Bon, une seule.", [C("#2B2838", "#4A3A5E", "#FFE9F4"), C("#FFFFFF", "#8A5A7E", "#FFF2C8"), C("#C93F56", "#5E2338", "#FFE3E8"), C("#B98A5C", "#6E4630", "#FFF0D8")]),
    L("lunettes_lune", "Lunettes de lune", "acc_lunettes_lunes", "f", 1600, N, "Un croissant sous chaque œil, et la nuit paraît plus courte.", [C("#FFD35C", "#FFE9A8", "#FFFFFF"), C("#DDE6FA", "#FFFFFF", "#FFE9A8"), C("#FF9CC0", "#FFD3E4", "#FFFFFF")]),
    # --- lunettes pour tous
    L("lunettes_lecture", "Lunettes de lecture", "acc_lunettes_lecture", "", 240, B, "Au bout du nez. On regarde les gens par-dessus, et ils avouent tout.", [C("#C98A3C", "#FFFFFF", "#FFFFFF"), C("#3A3148", "#FFFFFF", "#FFFFFF"), C("#4E9A6E", "#FFFFFF", "#FFFFFF"), C("#C9483F", "#FFFFFF", "#FFFFFF")]),
    L("lunettes_cinema", "Lunettes de cinéma", "acc_lunettes_cinema", "", 380, P, "Un œil rouge, un œil bleu. Attention, le film te regarde aussi.", [C("#FFFFFF", "#F2564E", "#3FA7F0"), C("#2B2838", "#F2564E", "#3FA7F0"), C("#FFD35C", "#F2564E", "#3FA7F0")]),
    # --- oreilles d'homme
    O("crayon_oreille", "Crayon à l'oreille", "acc_oreille_crayon", "h", 90, B, "On ne le retrouve jamais. Il est sur ton oreille.", [C("#F2B33D", "#F28A9A", "#F6DDB8", "#3A3148"), C("#D8433C", "#F28A9A", "#F6DDB8", "#D8433C"), C("#3F7FC9", "#F28A9A", "#F6DDB8", "#3F7FC9")]),
    O("anneau_oreille", "Anneau d'oreille", "acc_oreille_anneau", "h", 260, B, "Un seul. L'autre est resté sur un bateau.", [C("#E9B949", "#FFE7A8", "#FFFFFF"), C("#CBD4E6", "#FFFFFF", "#FFFFFF"), C("#4A4560", "#8E89A8", "#FFFFFF")]),
    O("clous_oreilles", "Clous d'oreilles", "acc_oreille_clous", "h", 320, B, "Tout petits. Ils font pourtant toute la différence.", [C("#CBD4E6", "#FFFFFF", "#BFEFFF"), C("#E9B949", "#FFE7A8", "#E8455A"), C("#33304A", "#6E6A8C", "#8F6FEA"), C("#E9B949", "#FFE7A8", "#3FA97A")]),
    O("boucles_ancre", "Boucles ancre", "acc_oreille_ancres", "h", 420, B, "Même par grand vent, tes oreilles restent au port.", [C("#CBD4E6", "#E9B949", "#FFFFFF"), C("#E9B949", "#FFE7A8", "#FFFFFF"), C("#33527E", "#E9B949", "#FFFFFF")]),
    O("boucle_croc", "Boucle croc", "acc_oreille_croc", "h", 480, B, "Une dent trouvée sur la plage. Son propriétaire ne l'a pas réclamée.", [C("#FFF3DE", "#CBD4E6", "#FFFFFF"), C("#FFF3DE", "#E9B949", "#FFFFFF"), C("#3A3650", "#CBD4E6", "#FFFFFF")]),
    O("chaine_oreille", "Chaîne d'oreille", "acc_oreille_chaine", "h", 900, P, "Elle tinte quand tu penses. Pense doucement.", [C("#E9B949", "#FFE7A8", "#FFFFFF"), C("#CBD4E6", "#FFFFFF", "#FFFFFF"), C("#33304A", "#8E89A8", "#FFFFFF")]),
    O("boucles_eclair", "Boucles éclair", "acc_oreille_eclairs", "h", 1700, N, "Ramassées après l'orage, encore tièdes.", [C("#FFD03A", "#FFF1B0", "#FFFFFF"), C("#6FE3F0", "#FFFFFF", "#FFFFFF"), C("#FF7FA8", "#FFFFFF", "#FFFFFF")]),
    # --- oreilles de femme
    O("fleur_oreille", "Fleur à l'oreille", "acc_fleur_oreille", "f", 280, B, "Cueillie ce matin. Elle tiendra jusqu'à demain, et même après.", [C("#FF8DB0", "#FFE08A", "#FFC94D", "#5FAE6B"), C("#FFFFFF", "#FFE08A", "#FFC94D", "#5FAE6B"), C("#F2564E", "#FFE08A", "#5A2E3A", "#4E9A5E"), C("#A58CF0", "#FFE08A", "#FFD35C", "#5FAE6B")]),
    O("boucles_fleuries", "Boucles fleuries", "acc_boucles_fleurs", "f", 340, B, "Deux fleurs, et une goutte de rosée chacune.", [C("#FF9CC0", "#BFEFFF", "#FFD35C"), C("#FFFFFF", "#FFC9DC", "#FFC94D"), C("#8FB8F2", "#FFFFFF", "#FFE08A")]),
    O("boucles_cerises", "Boucles cerises", "acc_boucles_cerises", "f", 360, B, "Cueillies par deux, comme il se doit.", [C("#E23B4E", "#FFFFFF", "#FFD9DE", "#4E9A5E"), C("#7A2A4E", "#FFFFFF", "#F2B8D0", "#4E9A5E"), C("#FFB13D", "#FFFFFF", "#FFF0C8", "#6FA65E")]),
    O("creoles", "Créoles", "acc_boucles_creoles", "f", 380, B, "Un colibri pourrait passer au travers. Il hésite.", [C("#E9B949", "#FFE7A8", "#FFFFFF"), C("#CBD4E6", "#FFFFFF", "#FF9CC0"), C("#E08A86", "#F9D0C4", "#FFFFFF")]),
    O("boucles_papillon", "Boucles papillon", "acc_boucles_papillons", "f", 460, B, "Ils ne s'envolent que quand tu dors.", [C("#7FC4F2", "#C9E9FF", "#FFE08A"), C("#FF9CC0", "#FFD3E4", "#FFFFFF"), C("#FFC24D", "#FFE9A8", "#5A3E2E")]),
    O("boucles_coeur", "Boucles cœur", "acc_boucles_coeurs", "f", 620, P, "Elles battent un peu plus vite les jours de fête.", [C("#E8455A", "#E9B949", "#FFE3E8"), C("#FF9CC0", "#CBD4E6", "#FFFFFF"), C("#8F6FEA", "#E9B949", "#F0E6FF")]),
    O("boucles_perle", "Boucles de perle", "acc_boucles_perles", "f", 1100, P, "Deux huîtres y ont mis tout leur cœur.", [C("#FFF6EC", "#E9B949", "#FFFFFF"), C("#FFD6E4", "#CBD4E6", "#FFFFFF"), C("#4A4866", "#CBD4E6", "#C9C6E8")]),
    O("boucles_lune", "Boucles de lune", "acc_boucles_lunes", "f", 1800, N, "Un quartier de lune de chaque côté : ça fait une demi-lune de sourire.", [C("#FFD35C", "#FFE9A8", "#FFFFFF"), C("#DDE6FA", "#FFFFFF", "#FFE9A8"), C("#B79CF2", "#E9B949", "#FFF1C2")]),
    # --- oreilles pour tous
    O("cache_oreilles", "Cache-oreilles", "acc_cache_oreilles", "", 300, B, "On n'entend plus rien, mais on a chaud à tout ce qu'on n'entend pas.", [C("#FFFFFF", "#F28A9A", "#FFD35C"), C("#F7A5C4", "#8F6FEA", "#FFFFFF"), C("#7FB8E8", "#3E4C78", "#FFFFFF"), C("#E8564E", "#FFF3DE", "#FFFFFF")]),
    O("ecouteurs", "Écouteurs", "acc_ecouteurs", "", 540, P, "Ils jouent toujours la chanson que tu avais dans la tête.", [C("#FFFFFF", "#D8DEEC", "#BFEFFF"), C("#33304A", "#6E6A8C", "#FF7FA8"), C("#6FD8C4", "#FFFFFF", "#FFE08A")]),
    O("oreilles_elfe", "Oreilles d'elfe", "acc_oreilles_elfe", "", 2200, N, "On entend pousser l'herbe. Surtout le mardi.", [C("#FFD0B0", "#E9B949", "#FFFFFF"), C("#FFD0B0", "#CBD4E6", "#FFFFFF"), C("#FFD0B0", "#6FD8C4", "#FFFFFF")], peau=True),
    # --- le vestiaire des bolides
    dict({"id": "foulard_pilote", "slot": "neck", "name": "Foulard de pilote", "cat": "Sport", "mesh": "acc_echarpe", "scale": 9.0, "colors": [C("#FFFFFF", "#F2564E", "#FFD35C"), C("#F2564E", "#FFFFFF", "#FFD35C"), C("#3F8FE0", "#FFFFFF", "#FFD35C")], "prix": 0, "verrou": KLAXON, "desc": "Il flotte derrière toi, même à l'arrêt, par habitude.", "points": 90, "course": "voiture"}),
    dict({"id": "chaussons_pilote", "slot": "shoes", "name": "Chaussures de pilote", "cat": "Sport", "mesh": "shoes_baskets", "scale": 7.0, "colors": [C("#F2564E", "#FFFFFF", "#33304A"), C("#33304A", "#F2C24E", "#FFFFFF"), C("#3F8FE0", "#FFFFFF", "#33304A")], "prix": 0, "verrou": KLAXON, "desc": "Le pied droit est un peu plus lourd que le gauche.", "points": 140, "course": "voiture"}),
    L("lunettes_pilote", "Lunettes de vieux pilote", "acc_lunettes_pilote", "", 0, KLAXON, "Cuir, laiton, et trois moucherons d'époque.", [C("#8A5A3C", "#D9A441", "#CFEFF7"), C("#3A3148", "#CBD4E6", "#FFE3B0"), C("#A8443C", "#D9A441", "#DDF3E6")], points=160, course="voiture", cat="Sport"),
    dict({"id": "casque_bolide", "slot": "hat", "name": "Casque de pilote", "cat": "Sport", "mesh": "hat_casque_bolide", "scale": 7.0, "colors": [C("#F2564E", "#FFFFFF", "#FFD35C", "#3B4A78"), C("#3F8FE0", "#FFFFFF", "#FFB35C", "#3A2E52"), C("#FFFFFF", "#F2564E", "#33304A", "#3B4A78"), C("#33304A", "#F2C24E", "#F2564E", "#7A5A2E")], "prix": 0, "verrou": KLAXON, "desc": "La visière est relevée : on veut te voir sourire en passant.", "points": 300, "course": "voiture", "plane": [0, 1, 0, 0.19]}),
    dict({"id": "combi_bolide", "slot": "top", "name": "Combinaison de pilote", "cat": "Sport", "mesh": "top_pilote", "scale": 7.0, "colors": [C("#F2564E", "#FFFFFF", "#FFD35C", "#33304A"), C("#3F8FE0", "#FFFFFF", "#FFB35C", "#33304A"), C("#FFFFFF", "#F2564E", "#33304A", "#F2564E"), C("#33304A", "#F2C24E", "#F2564E", "#1F1D30")], "prix": 0, "verrou": KLAXON, "desc": "Des écussons partout. Celui du coude ne veut rien dire, mais il est beau.", "points": 450, "course": "voiture", "covers_bottom": True}),
    # --- le vestiaire des motards
    dict({"id": "bandana_canyon", "slot": "neck", "name": "Foulard du canyon", "cat": "Sport", "mesh": "acc_echarpe", "scale": 9.0, "colors": [C("#D8433C", "#FFFFFF", "#FFFFFF", None, "pois", "#FFFFFF"), C("#33304A", "#FFFFFF", "#FFFFFF", None, "pois", "#F2C24E"), C("#3FA9A3", "#FFFFFF", "#FFFFFF", None, "pois", "#FFFFFF")], "prix": 0, "verrou": BEQUILLE, "desc": "Contre la poussière. La poussière a trouvé ça très joli.", "points": 90, "course": "moto"}),
    L("masque_canyon", "Masque du canyon", "acc_lunettes_piste", "", 0, BEQUILLE, "On y voit tout en orange, donc tout en vacances.", [C("#FF9A3D", "#33304A", "#FFE08A"), C("#6FE3F0", "#FFFFFF", "#F2564E"), C("#F2C24E", "#D8433C", "#FFFFFF")], points=150, course="moto", cat="Sport"),
    dict({"id": "bottes_moto", "slot": "shoes", "name": "Bottes de motard", "cat": "Sport", "mesh": "shoes_bottes", "scale": 7.0, "colors": [C("#33304A", "#CBD4E6", "#FF9A3D"), C("#8A5A3C", "#F2C879", "#33304A"), C("#FFFFFF", "#D8433C", "#33304A")], "prix": 0, "verrou": BEQUILLE, "desc": "Elles couinent sur le parquet. Dehors, elles se taisent.", "points": 160, "course": "moto"}),
    dict({"id": "casque_moto", "slot": "hat", "name": "Casque de motard", "cat": "Sport", "mesh": "hat_casque_moto", "scale": 7.0, "colors": [C("#FF9A3D", "#33304A", "#FFFFFF", "#33304A"), C("#FFFFFF", "#D8433C", "#F2C24E", "#33304A"), C("#33304A", "#6FE3F0", "#FF7FA8", "#17152A"), C("#4DB98A", "#FFF6E6", "#F2C24E", "#2B4A3C")], "prix": 0, "verrou": BEQUILLE, "desc": "La casquette arrête le soleil. La mentonnière arrête les moustiques.", "points": 320, "course": "moto", "plane": [0, 1, 0, 0.19]}),
    dict({"id": "combi_moto", "slot": "top", "name": "Combinaison de motard", "cat": "Sport", "mesh": "top_motard", "scale": 7.0, "colors": [C("#FF9A3D", "#33304A", "#FFFFFF", "#33304A"), C("#FFFFFF", "#D8433C", "#F2C24E", "#33304A"), C("#33304A", "#6FE3F0", "#FF7FA8", "#17152A"), C("#4DB98A", "#FFF6E6", "#F2C24E", "#2B4A3C")], "prix": 0, "verrou": BEQUILLE, "desc": "Des coques aux épaules, aux coudes, aux genoux. Et un trou pour rire.", "points": 480, "course": "moto", "covers_bottom": True}),
]


# --- la Galerie des Merveilles : les trois tenues refaites, en femme et en homme, et la parure Comete ------------------------------------------------
G = "La Galerie des Merveilles"
LEGENDES = {
    "galaxie": (("Robe de la galaxie", "Trois volants taillés en étoile, une étoile à chaque pointe. La nébuleuse a accepté d'être repassée."), ("Manteau de la galaxie", "Un manteau d'officier des étoiles : revers d'or, épaulettes à franges, et la nuit entière dans le dos."),
                ("Diadème de la lune", "Un croissant sur le front, une roue d'étoiles derrière la tête. On ne passe plus les portes de profil."), ("Cape des planètes", "Ta cape, et quatre planètes qui tournent derrière tes épaules. Elles connaissent le chemin."),
                "Robe à volants, diadème de lune, cape aux planètes, bottines. Elle a son propre geste.", "Manteau d'officier des étoiles, couronne, cape aux planètes, bottes. Elle a son propre geste."),
    "phenix": (("Robe du phénix", "Quatre rangs de plumes de feu, cousues une par une. La couturière portait des gants."), ("Armure du phénix", "Un plastron d'or, trois rangs de plumes aux épaules, une traîne de flammes. Il fait toujours beau autour."),
               ("Diadème du phénix", "Deux ailes de feu ouvertes sur les tempes. Quand tu as une idée, elles battent."), ("Ailes du phénix", "Quatre rangs de flammes et cinq longues plumes. Elles brûlent, mais elles ne brûlent rien."),
               "Robe de plumes de feu, diadème ailé, grandes ailes, bottines. Elle a son propre geste.", "Plastron d'or, épaules de plumes, grandes ailes, crête, bottes. Elle a son propre geste."),
    "cristal": (("Robe de cristal", "Deux jupes à facettes, douze glaçons, un flocon sur le cœur. Elle tinte quand tu danses."), ("Armure de cristal", "Des épaules en éclats, un plastron taillé comme un diamant. Le froid te salue en passant."),
                ("Diadème de givre", "Treize aiguilles de glace, un grand flocon, et des pendants qui ne fondent pas."), ("Ailes de cristal", "Deux rangs d'éclats et une rosace de givre. Elles flottent dans ton dos, sans jamais se toucher."),
                "Robe taillée dans la glace, couronne de givre, ailes, bottines. Elle a son propre geste.", "Armure à facettes, épaules en éclats, ailes, couronne, bottes. Elle a son propre geste."),
}
SOMBRES = {"galaxie": ((None, "#17143A"), (None, "#2A0F38"), (None, "#0A2338")), "phenix": ((None, "#5A1210"), (None, "#33104E"), (None, "#0A3550")), "cristal": (("#4A94CE", "#2F6CA8"), ("#8F62D8", "#5E3EA0"), ("#4FC090", "#2F8A66"))}      # le dessous de l'habit d'homme
COMETE_C = [dict(C("#2A2F78", "#FFD98A", "#FFFFFF"), m=["#5f7bff", "#57e0ff"]), dict(C("#6B2C86", "#FFC4E8", "#FFFFFF"), m=["#ff5fc0", "#ffb46b"]), dict(C("#0F5560", "#C9FFF0", "#FFFFFF"), m=["#1fd8a8", "#7fd0ff"])]


def comete(id_, slot, nom, mesh, pour, desc, **k):
    return dict({"id": id_, "slot": slot, "name": nom, "cat": "Parure Comète", "mesh": mesh, "scale": 9.0, "colors": [dict(c) for c in COMETE_C], "desc": desc, "verrou": G, "galerie": True, "magie": [1, "", "", 1.0], "pour": pour}, **k)


COMETES = [
    comete("g_comete_yeux_f", "glasses", "Lunettes Comète", "acc_comete_yeux_f", "f", "Des ailes de lumière au coin des yeux. On te voit cligner depuis la lune."),
    comete("g_comete_oreilles_f", "jewel", "Boucles Comète", "acc_comete_oreilles_f", "f", "Une étoile, et trois rubans de lumière qui n'ont jamais touché terre."),
    comete("g_comete_cheveux_f", "coiffe", "Coiffure Traîne de comète", "", "f", "De très longues ondes, et quatre mèches qui flottent, une étoile au bout. Elle garde ta couleur de cheveux.", coiffure="comete_f"),
    comete("g_comete_sac_f", "bag", "Sac à dos Étoile filante", "dos_comete_f", "f", "Une étoile matelassée, fermée par un croissant. On y range les vœux."),
    comete("g_comete_yeux_h", "glasses", "Visière Comète", "acc_comete_yeux_h", "h", "Un écran de nuit, et un seul trait de lumière. Il va plus vite que toi."),
    comete("g_comete_oreilles_h", "jewel", "Boucles Orbite", "acc_comete_oreilles_h", "h", "Une petite planète à chaque oreille. Le mardi, elles s'alignent."),
    comete("g_comete_cheveux_h", "coiffe", "Coiffure Sillage de comète", "", "h", "Tout file vers l'arrière, comme derrière une étoile. Elle garde ta couleur de cheveux.", coiffure="comete_h"),
    comete("g_comete_sac_h", "bag", "Sac à dos Propulseur", "dos_comete_h", "h", "Deux tubes de lumière et un cœur d'étoile. Il ne vole pas : il en a très envie."),
]
COIFFES = [{"id": "comete_f", "name": "Traîne de comète", "pour": "f", "galerie": "g_comete_cheveux_f", "salon": True, "eclat": 1.0, "pointe": "#9fe4ff"}, {"id": "comete_h", "name": "Sillage de comète", "pour": "h", "galerie": "g_comete_cheveux_h", "salon": True, "eclat": 1.0, "pointe": "#9fe4ff"}]


def galerie(w):
    """Les tenues de legende en deux dessins, la parure Comete, et leurs articles."""
    ids = {x["id"] for x in COMETES} | {"g_%s_%s" % (k, s) for k in LEGENDES for s in ("habit", "diademe")}; w["items"] = [x for x in w["items"] if x["id"] not in ids]; par = {x["id"]: x for x in w["items"]}
    for k, (rf, rh, di, do, tf, th) in LEGENDES.items():
        f = par["g_%s_haut" % k]; f.update(name=rf[0], desc=rf[1], mesh="top_%s_f" % k, pour="f"); h = json.loads(json.dumps(f)); h.update(id="g_%s_habit" % k, name=rh[0], desc=rh[1], mesh="top_%s_h" % k, pour="h")
        for c, (a, d) in zip(h["colors"], SOMBRES[k]): c.update({"d": d}, **({"a": a} if a else {}))
        w["items"].insert(w["items"].index(f) + 1, h)
        t = par["g_%s_tete" % k]; t["pour"] = "h"; d = json.loads(json.dumps(t)); d.update(id="g_%s_diademe" % k, name=di[0], desc=di[1], mesh="hat_diademe_%s" % k, pour="f"); d.pop("plane", None); w["items"].insert(w["items"].index(t), d); par["g_%s_dos" % k].update(name=do[0], desc=do[1], mesh="dos_%s" % k)
    i = max(k for k, x in enumerate(w["items"]) if x["id"].startswith("g_cristal")) + 1; w["items"][i:i] = COMETES
    w["hair"] = [h for h in w["hair"] if h["id"] not in ("comete_f", "comete_h")] + COIFFES
    p = R.replace("wardrobe.json", "galerie.json"); g = json.load(open(p, encoding="utf-8")); g["articles"] = [a for a in g["articles"] if a["id"] != "parure_comete"]
    for a in g["articles"]:
        k = a["id"].removeprefix("tenue_") if a["id"].startswith("tenue_") else ""      # « phenix » tout court, c'est l'oiseau
        if k in LEGENDES: a["desc"] = LEGENDES[k][4]; a["tenue"] = ["g_%s_%s" % (k, s) for s in ("haut", "diademe", "dos", "pieds")]; a["homme"] = {"nom": a["nom"], "desc": LEGENDES[k][5], "genre": a["genre"], "tenue": ["g_%s_%s" % (k, s) for s in ("habit", "tete", "dos", "pieds")], "image": "tenue_%s_h" % k}
    i = next(k for k, a in enumerate(g["articles"]) if a["id"] == "tenue_galaxie")
    g["articles"].insert(i, {"id": "parure_comete", "rayon": "vetements", "genre": "Parure complète", "nom": "Parure Comète", "cents": 500, "rarete": "legendaire", "desc": "Lunettes, boucles, coiffure et sac à dos : quatre pièces de lumière, ensemble ou une par une.", "tenue": [x["id"] for x in COMETES[:4]],
                             "homme": {"nom": "Parure Comète", "desc": "Visière, boucles, coiffure et sac à dos : quatre pièces de lumière, ensemble ou une par une.", "genre": "Parure complète", "tenue": [x["id"] for x in COMETES[4:]], "image": "parure_comete_h"}})
    json.dump(g, open(p, "w", encoding="utf-8"), ensure_ascii=False, **FORME)
    # la caisse vend exactement la meme chose
    json.dump({a["id"]: a.get("piecettes", 0) for a in g["articles"]}, open(R.replace(os.path.join("data", "wardrobe.json"), os.path.join("serveur", "src", "articles.json")), "w", encoding="utf-8"), indent="\t")


# la couronne qu'Aubin tresse a sa version pour un homme : qui a l'une a l'autre (« jumelle », voir Jeu.owns et Jeu.twin)
LAURIER = {"id": "laurier", "slot": "hat", "name": "Couronne de laurier", "cat": "Nature", "mesh": "hat_laurier", "scale": 7.0, "verrou": "Cadeau d'Aubin", "jumelle": "couronne", "pour": "h",
           "colors": [C("#5E9A5A", "#8CC07A", "#F2C14E", "#6B4A2E"), C("#E0A83A", "#F6D77A", "#FFF1C9", "#A8761F"), C("#C9683A", "#E8A04E", "#8E2F3A", "#6B4A2E"), C("#7F9FBE", "#CFE0EA", "#5E86C6", "#5A6672")]}

# ce qui a un motif de fille n'est plus propose a un homme
FEMME = ["short_fleurs", "salopette_fraises", "corne_doree", "couronne", "couronne_lune"]
_g = open(R.replace("wardrobe.json", "galerie.json"), encoding="utf-8").read()
FORME = {"separators": (",", ":")} if "\n" not in _g.strip() else {"indent": len(_g.split("\n")[1]) - len(_g.split("\n")[1].lstrip())}


def main():
    w = json.load(open(R, encoding="utf-8")); ids = {x["id"] for x in NEUFS + [LAURIER]}; w["items"] = [x for x in w["items"] if x["id"] not in ids]
    for x in w["items"]:
        if x["id"] in FEMME: x["pour"] = "f"
    w["items"].insert(next(k for k, x in enumerate(w["items"]) if x["id"] == "couronne") + 1, LAURIER)
    for x in NEUFS:
        x["colors"] = [{k: v for k, v in c.items() if v is not None} for c in x["colors"]]
    for x in NEUFS:
        if x["verrou"] == P: x["ville"] = True
        if x["verrou"] == N: x["nuee"] = True
    # les nouveaux articles se rangent avant ceux de la Galerie, comme les autres
    i = next((k for k, x in enumerate(w["items"]) if x.get("galerie")), len(w["items"])); w["items"][i:i] = NEUFS
    galerie(w)
    json.dump(w, open(R, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":")); print(len(NEUFS), "articles ;", len(w["items"]), "en tout")


if __name__ == "__main__":
    main()
