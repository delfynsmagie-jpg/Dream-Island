"""Collection de Boréal : vêtements à acheter (motifs et coupes), ajoutés à data/wardrobe.json. Relançable sans doublon."""
import json
import os

P = os.path.join(os.path.dirname(__file__), "..", "..", "data", "wardrobe.json")
W = json.load(open(P))
W["items"] = [i for i in W["items"] if "prix" not in i]


def c(a, b, t, p=None, pc=None):
    d = dict(a=a, b=b, c=t)
    if p:
        d.update(p=p, pc=pc)
    return d


def add(id, slot, name, cat, mesh, prix, desc, colors, **k):
    base = next((i for i in W["items"] if i["mesh"] == mesh), {})
    it = dict(id=id, slot=slot, name=name, cat=cat, mesh=mesh, scale=k.pop("scale", base.get("scale", 7.0)), colors=colors, prix=prix, verrou="Chez Boréal", desc=desc)
    for q in ("pair", "covers_bottom", "plane"):
        if q in base:
            it[q] = base[q]
    it.update(k)
    W["items"].append(it)


# --- hauts et robes
add("tee_fleuri", "top", "T-shirt fleuri", "Été", "top_tee", 220, "Il a poussé tout seul, une nuit de juin.", [c("#FFF6E8", "#F29BB0", "#FFFFFF", "fleurs", "#F29BB0"), c("#8FD0C4", "#FFF3D6", "#FFFFFF", "fleurs", "#FFFFFF"), c("#F7C86B", "#FF8D78", "#FFFFFF", "fleurs", "#FFF6E0"), c("#5B6BB5", "#FFD166", "#FFFFFF", "fleurs", "#C9D4FF")])
add("tee_raye", "top", "T-shirt rayé", "Sport", "top_tee", 180, "Les rayures vont dans le sens de la course.", [c("#FF8D78", "#FFFFFF", "#FFFFFF", "rayures", "#FFE3DC"), c("#4FA08F", "#FFF3D6", "#FFFFFF", "rayures", "#BFE8DC"), c("#8F7EE6", "#FFD166", "#FFFFFF", "rayures", "#D9D0FF")], scale=9.0)
add("pull_nordique", "top", "Pull nordique", "Hiver", "top_pull", 420, "Tricoté par quelqu'un qui aime beaucoup quelqu'un.", [c("#B8434A", "#FFF6E8", "#FFFFFF", "tricot", "#FFE9DC"), c("#33507F", "#FFF6E8", "#FFFFFF", "tricot", "#DCE8FF"), c("#4B7A5C", "#FFE9C4", "#FFFFFF", "tricot", "#DDEFD8")], scale=9.0, saison="hiver")
add("sweat_nuages", "top", "Sweat des nuages", "Fantaisie", "top_sweat", 460, "On y range les mains et les pensées.", [c("#A9C8F2", "#FFFFFF", "#FFFFFF", "nuages", "#FFFFFF"), c("#F3B6C8", "#FFFFFF", "#FFFFFF", "nuages", "#FFF1F5"), c("#55529E", "#FFD166", "#FFFFFF", "nuages", "#8C87D8")])
add("sweat_carreaux", "top", "Sweat à carreaux", "Quotidien", "top_sweat", 380, "Pour ranger du bois, ou faire semblant.", [c("#C2504A", "#3B3560", "#FFF6E8", "carreaux", "#7D2F3A"), c("#3F7F6B", "#FFF3D6", "#FFFFFF", "carreaux", "#2B5B50"), c("#E0A04A", "#5A3A2E", "#FFF6E8", "carreaux", "#B87A2C")], scale=8.0)
add("costume_nuit", "top", "Costume de minuit", "Élégant", "top_chic", 900, "Chaque bouton est une étoile qui a mal tourné.", [c("#2E2B55", "#FFD98A", "#FFF6E8", "etoiles", "#5B57A0"), c("#5A2E4E", "#F7C1D0", "#FFF6E8", "etoiles", "#8E4F7C"), c("#1F4A52", "#CFEFE6", "#FFFFFF", "etoiles", "#3C7C84")])
add("costume_pois", "top", "Gilet à pois", "Élégant", "top_chic", 640, "Sérieux, mais pas trop.", [c("#F2B33D", "#7A4B2A", "#FFFFFF", "pois", "#FFF1C9"), c("#7FB3E0", "#33507F", "#FFFFFF", "pois", "#FFFFFF"), c("#D88BB0", "#6B3558", "#FFFFFF", "pois", "#FFE6F1")])
add("salopette_fleurs", "top", "Salopette fleurie", "Nature", "top_salopette", 480, "Brume a failli la garder pour elle.", [c("#7CB58A", "#FFF3D6", "#FFF6E8", "fleurs", "#FFFFFF"), c("#E89AA8", "#FFFFFF", "#FFF6E8", "fleurs", "#FFF1E0"), c("#6E7FC4", "#FFD166", "#FFF6E8", "fleurs", "#C9D4FF")], scale=8.0)
add("cire_marin", "top", "Ciré de tempête", "Nature", "top_cire", 520, "La pluie glisse dessus en s'excusant.", [c("#33507F", "#FFD166", "#FFFFFF"), c("#C2504A", "#FFF6E8", "#FFFFFF"), c("#4FA08F", "#FFF3D6", "#FFFFFF", "pois", "#BFE8DC")])
add("manteau_neige", "top", "Manteau des neiges", "Hiver", "top_cire", 980, "Doublé de silence et de flocons.", [c("#EAF2FB", "#9FB8D8", "#FFFFFF", "etoiles", "#C4D8EE"), c("#C9B6EE", "#FFFFFF", "#FFFFFF", "etoiles", "#F1EAFF"), c("#B9545A", "#FFFFFF", "#FFFFFF", "etoiles", "#E9A6A8")], saison="hiver")
add("robe_lune", "top", "Robe de lune", "Élégant", "top_robe", 1100, "Elle se porte mieux quand on se tait un peu.", [c("#3A3A78", "#FFE9A8", "#FFFFFF", "etoiles", "#FFE9A8"), c("#6E5AA8", "#F7C1D0", "#FFFFFF", "etoiles", "#E6D9FF"), c("#23504F", "#CFEFE6", "#FFFFFF", "etoiles", "#9FE0D2")])
add("robe_feuilles", "top", "Robe d'automne", "Nature", "top_robe", 720, "Elle craque un peu, comme un tapis de feuilles.", [c("#D9803A", "#7A3B2A", "#FFF6E8", "feuilles", "#F7C86B"), c("#9A4A3E", "#F2B33D", "#FFF6E8", "feuilles", "#E8A05A"), c("#6B7F3E", "#F7E3A8", "#FFF6E8", "feuilles", "#C9D27A")], saison="automne")
add("robe_pois", "top", "Robe à pois", "Été", "top_robe", 560, "Un, deux, trois, tournez.", [c("#F2566B", "#FFFFFF", "#FFFFFF", "pois", "#FFFFFF"), c("#4FB3C8", "#FFFFFF", "#FFFFFF", "pois", "#FFFFFF"), c("#FFD166", "#FF8D78", "#FFFFFF", "pois", "#FF8D78")])
add("pyjama_carreaux", "top", "Pyjama douillet", "Fantaisie", "top_pyjama", 300, "Accepté dans tous les lits et dans un café sur deux.", [c("#C2504A", "#FFF6E8", "#FFFFFF", "carreaux", "#8E3138"), c("#5B8FC9", "#FFF6E8", "#FFFFFF", "carreaux", "#3E6CA3"), c("#7CB58A", "#FFF6E8", "#FFFFFF", "carreaux", "#568A66")], scale=8.0)
# --- bas
add("jean_etoile", "bottom", "Jean étoilé", "Quotidien", "bottom_jean", 360, "Il connaît toutes les constellations.", [c("#3E5E92", "#FFD98A", "#FFFFFF", "etoiles", "#8FB0E8"), c("#2F2F48", "#FFFFFF", "#FFFFFF", "etoiles", "#8885B8"), c("#8C5A6E", "#FFE3EC", "#FFFFFF", "etoiles", "#E0A8BE")])
add("short_fleurs", "bottom", "Short des îles", "Été", "bottom_short", 240, "Il a déjà vu la mer deux fois.", [c("#FF8D78", "#FFFFFF", "#FFFFFF", "fleurs", "#FFF1E0"), c("#4FB3C8", "#FFFFFF", "#FFFFFF", "fleurs", "#FFFFFF"), c("#F2B33D", "#4FA08F", "#FFFFFF", "feuilles", "#4FA08F")])
add("jupe_carreaux", "bottom", "Jupe à carreaux", "Élégant", "bottom_jupe", 380, "Parfaite pour traverser un pont en chantant.", [c("#B8434A", "#33507F", "#FFFFFF", "carreaux", "#6E2230"), c("#4B7A5C", "#F2B33D", "#FFFFFF", "carreaux", "#2C5040"), c("#5B6BB5", "#FFFFFF", "#FFFFFF", "carreaux", "#39478A")])
add("collant_raye", "bottom", "Collants rayés", "Fantaisie", "bottom_collant", 200, "Un clin d'œil à chaque pas.", [c("#8F7EE6", "#FFFFFF", "#FFFFFF", "rayures", "#FFD166"), c("#3B3560", "#FFFFFF", "#FFFFFF", "rayures", "#FF8D78"), c("#F29BB0", "#FFFFFF", "#FFFFFF", "rayures", "#FFFFFF")], scale=9.0)
# --- chaussures
add("bottes_fleurs", "shoes", "Bottes fleuries", "Nature", "shoes_bottes", 340, "Les flaques leur disent bonjour.", [c("#F7C86B", "#FFFFFF", "#FFFFFF", "fleurs", "#FFFFFF"), c("#6FB7E0", "#FFFFFF", "#FFFFFF", "fleurs", "#FFF1C9"), c("#E58AA6", "#FFFFFF", "#FFFFFF", "fleurs", "#FFFFFF")])
add("baskets_comete", "shoes", "Baskets comète", "Sport", "shoes_baskets", 420, "Samare jure qu'elles courent toutes seules.", [c("#33315C", "#FFD166", "#FFFFFF", "etoiles", "#FFD166"), c("#FFFFFF", "#FF8D78", "#FFFFFF", "etoiles", "#FF8D78"), c("#4FA08F", "#FFFFFF", "#FFF3D6", "etoiles", "#FFFFFF")])
add("ballerines_bal", "shoes", "Souliers de bal", "Élégant", "shoes_ballerines", 460, "Ils n'ont peur ni de minuit ni des escaliers.", [c("#F2D9A0", "#FFFFFF", "#FFFFFF", "etoiles", "#FFFFFF"), c("#C9B6EE", "#FFFFFF", "#FFFFFF", "etoiles", "#FFFFFF"), c("#B8434A", "#FFD98A", "#FFFFFF")])
# --- chapeaux et accessoires (nouveaux modèles)
add("haut_de_forme", "hat", "Haut-de-forme", "Élégant", "hat_haut_de_forme", 850, "On y a trouvé un lapin. Brume n'a pas ri.", [c("#2F2B4A", "#B8434A", "#FFD98A"), c("#6B4A7E", "#F2D9A0", "#FFFFFF"), c("#F6EFE0", "#33507F", "#FFD166")], plane=[0, 1, 0, 0.330])
add("beret", "hat", "Béret", "Quotidien", "hat_beret", 320, "À pencher selon l'humeur.", [c("#C2504A", "#8E3138", "#FFFFFF"), c("#33507F", "#22365A", "#FFFFFF"), c("#4FA08F", "#33705F", "#FFFFFF"), c("#F2B33D", "#B87A2C", "#FFFFFF")], plane=[0, 0.995, 0.02, 0.335])
add("sorcier", "hat", "Chapeau de sorcier", "Fantaisie", "hat_sorcier", 900, "Il a des idées. Les tiennes, en plus pointues.", [c("#4A3B86", "#FFD166", "#FFE9A8", "etoiles", "#FFD98A"), c("#2F5E5A", "#F2B33D", "#FFF1C9", "etoiles", "#9FE0D2"), c("#6B2E4E", "#F7C1D0", "#FFFFFF", "etoiles", "#F7C1D0")], plane=[0, 1, 0, 0.325])
add("couronne_or", "hat", "Couronne de roi pour rire", "Fantaisie", "hat_couronne_or", 1500, "Elle donne raison, mais seulement le dimanche.", [c("#F2C14E", "#C2504A", "#FFF1C9"), c("#D9DEEA", "#33507F", "#FFFFFF"), c("#F0A9B8", "#8E3E63", "#FFFFFF")])
add("casque_audio", "hat", "Casque à musique", "Sport", "hat_casque", 620, "On entend la mer, même sans coquillage.", [c("#FF8D78", "#3B3560", "#FFFFFF"), c("#8F7EE6", "#FFFFFF", "#FFD166"), c("#4FB3C8", "#FFFFFF", "#FFD166")])
add("oreilles_chat", "hat", "Oreilles de chat", "Fantaisie", "hat_oreilles_chat", 480, "Grisou trouve l'hommage discutable.", [c("#6E7390", "#F2B6C2", "#FFFFFF"), c("#F6EFE0", "#F2B6C2", "#FFFFFF"), c("#3B3560", "#F29BB0", "#FFFFFF"), c("#E0914A", "#FFE3C4", "#FFFFFF")])
add("bob", "hat", "Bob", "Été", "hat_bob", 260, "L'ombre idéale, format de poche.", [c("#F6E3B8", "#FF8D78", "#FFFFFF"), c("#7FB3E0", "#FFFFFF", "#FFFFFF", "nuages", "#FFFFFF"), c("#F29BB0", "#FFFFFF", "#FFFFFF", "fleurs", "#FFFFFF"), c("#7CB58A", "#FFF3D6", "#FFFFFF", "feuilles", "#DDEFD8")], plane=[0, 1, 0, 0.320])
add("lunettes_coeur", "glasses", "Lunettes cœur", "Fantaisie", "acc_lunettes_coeur", 300, "Tout devient un peu plus tendre.", [c("#F2566B", "#FFFFFF", "#FFFFFF"), c("#F2C14E", "#FFFFFF", "#FFFFFF"), c("#8F7EE6", "#FFFFFF", "#FFFFFF")], scale=1.0)
add("ailes_fee", "bag", "Ailes de libellule", "Fantaisie", "dos_ailes", 1800, "Elles ne volent pas, mais elles y pensent.", [c("#BFE8F2", "#8F7EE6", "#FFFFFF", "etoiles", "#FFFFFF"), c("#FBD3E0", "#F2566B", "#FFFFFF", "etoiles", "#FFFFFF"), c("#FFF1B8", "#F2A03D", "#FFFFFF", "etoiles", "#FFFFFF")])

json.dump(W, open(P, "w"), ensure_ascii=False, indent=None, separators=(",", ":"))
print(len(W["items"]), "vêtements, dont", sum("prix" in i for i in W["items"]), "en boutique")
