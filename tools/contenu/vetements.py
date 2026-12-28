"""Collection de Boréal : vêtements à acheter (motifs et coupes), ajoutés à data/wardrobe.json. Relançable sans doublon."""
import json
import os

P = os.path.join(os.path.dirname(__file__), "..", "..", "data", "wardrobe.json")
W = json.load(open(P))
GARDE = [i for i in W["items"] if i["id"] == "tee_motif"]        # le tee-shirt à dessiner vient de motifs.py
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

# --- plongée : toujours en vitrine
add("combinaison", "top", "Combinaison de plongée", "Sport", "top_combi", 600, "Avec elle, on nage, on traverse les rivières et on plonge là où l'eau fait des bulles. Elle s'enfile toute seule dès que l'eau devient profonde.",
    [c("#2F5E8C", "#FFD166", "#8CC4F4"), c("#C2504A", "#FFF6E8", "#FFD9CE"), c("#2F7F78", "#FFB25F", "#BFE8DC"), c("#51407F", "#F7C1D0", "#D9CEF5"), c("#3B3B4C", "#6CC9AD", "#C9C9D8")], covers_bottom=True, plongee=True)

# --- la grande collection (0.8.2) : quatre palettes par famille, un motif, une coupe
PAL = {
    "doux": [("#F7C1D0", "#FFFFFF", "#F2566B"), ("#BFE0F5", "#FFFFFF", "#4F86C6"), ("#CDE8C6", "#FFFFFF", "#4F9258"), ("#E3D3F7", "#FFFFFF", "#8F7EE6")],
    "vif": [("#F2566B", "#FFF6E8", "#FFD9DE"), ("#2F9FB8", "#FFF6E8", "#CDEFF5"), ("#F2A93B", "#FFF6E8", "#FFEBC2"), ("#4FA06A", "#FFF6E8", "#D3F0D8")],
    "nuit": [("#2F3460", "#FFD98A", "#FFD98A"), ("#51325E", "#F7C1D0", "#F7C1D0"), ("#25504F", "#BFE8DC", "#BFE8DC"), ("#3A3A46", "#FFFFFF", "#C9C9D8")],
    "terre": [("#B9724A", "#FFF1D6", "#FFE0B0"), ("#7A5A44", "#F2D9A0", "#F2D9A0"), ("#7F8F54", "#FFF6E0", "#E9EFC0"), ("#D9A95B", "#7A4B2A", "#FFF1CE")],
    "clair": [("#FFF6E8", "#F2566B", "#F2869A"), ("#FFFFFF", "#33507F", "#7FA6D9"), ("#F6EFE0", "#4FA08F", "#7CC4B4"), ("#FBF3FF", "#8F7EE6", "#B9A5EE")],
}


def lot(mesh, slot, prix, lignes):
    for id, name, cat, pal, motif, desc in lignes:
        add(id, slot, name, cat, mesh, prix, desc, [c(a, b, "#FFFFFF", motif, m) if motif else c(a, b, "#FFFFFF") for a, b, m in PAL[pal]])


lot("top_tee", "top", 210, [
    ("tee_coeurs", "T-shirt à cœurs", "Quotidien", "clair", "coeurs", "Il dit tout haut ce que tu penses tout bas."), ("tee_fraises", "T-shirt aux fraises", "Été", "doux", "fraises", "Attention, il donne faim vers seize heures."),
    ("tee_vagues", "T-shirt des vagues", "Été", "vif", "vagues", "Il monte et il descend, comme la marée."), ("tee_poissons", "T-shirt aux poissons", "Été", "clair", "poissons", "Grisou le regarde beaucoup trop."),
    ("tee_lune", "T-shirt de lune", "Fantaisie", "nuit", "lunes", "À porter pour regarder le plafond de la nuit."), ("tee_bulles", "T-shirt à bulles", "Sport", "vif", "bulles", "Il pétille quand on court."), ("tee_pois", "T-shirt à pois", "Quotidien", "terre", "pois", "Des pois. Tout simplement des pois.")])
lot("top_pull", "top", 430, [
    ("pull_coeurs", "Pull à cœurs", "Hiver", "vif", "coeurs", "Un câlin avec des manches."), ("pull_losanges", "Pull à losanges", "Élégant", "terre", "losanges", "Le préféré des bibliothécaires."),
    ("pull_zigzag", "Pull des montagnes", "Hiver", "clair", "zigzag", "Trois sommets sur le ventre, zéro effort."), ("pull_feuilles", "Pull d'octobre", "Hiver", "terre", "feuilles", "Il sent un peu le feu de bois."), ("pull_lune", "Pull du veilleur", "Hiver", "nuit", "lunes", "Pour attendre le matin sans avoir froid.")])
lot("top_sweat", "top", 390, [
    ("sweat_etoiles", "Sweat étoilé", "Sport", "nuit", "etoiles", "La capuche sert de ciel de secours."), ("sweat_vagues", "Sweat du large", "Sport", "vif", "vagues", "Nérée en a trois. Tous mouillés."), ("sweat_coeurs", "Sweat tendre", "Quotidien", "doux", "coeurs", "Doux dehors, doux dedans."),
    ("sweat_zigzag", "Sweat éclair", "Sport", "terre", "zigzag", "Samare jure qu'il fait gagner deux secondes."), ("sweat_fraises", "Sweat aux fraises", "Fantaisie", "clair", "fraises", "Les poches sont vides. On a vérifié.")])
lot("top_chic", "top", 760, [
    ("costume_losanges", "Costume à losanges", "Élégant", "terre", "losanges", "Il marche déjà comme un monsieur important."), ("costume_fleurs", "Costume de jardin", "Élégant", "doux", "fleurs", "Pour demander quelque chose à une rose."), ("costume_rayures", "Costume rayé", "Élégant", "nuit", "rayures", "Il connaît le directeur. Il est le directeur.")])
lot("top_salopette", "top", 460, [
    ("salopette_carreaux", "Salopette à carreaux", "Nature", "terre", "carreaux", "Elle a une poche pour les graines et une pour les idées."), ("salopette_fraises", "Salopette du potager", "Nature", "vif", "fraises", "Les limaces la respectent."), ("salopette_etoiles", "Salopette étoilée", "Fantaisie", "nuit", "etoiles", "Pour jardiner après le coucher du soleil.")])
lot("top_cire", "top", 620, [
    ("cire_poissons", "Ciré aux poissons", "Nature", "clair", "poissons", "Eux, la pluie, ça leur va très bien."), ("cire_bulles", "Ciré à bulles", "Nature", "doux", "bulles", "Il attend l'averse avec impatience."), ("manteau_carreaux", "Manteau à carreaux", "Hiver", "terre", "carreaux", "Long, chaud, et un peu détective.")])
lot("top_robe", "top", 680, [
    ("robe_coeurs", "Robe à cœurs", "Fantaisie", "vif", "coeurs", "Elle salue avant toi."), ("robe_fraises", "Robe aux fraises", "Été", "clair", "fraises", "À porter loin des abeilles gourmandes."), ("robe_vagues", "Robe de marée", "Été", "doux", "vagues", "L'ourlet revient toutes les six heures."),
    ("robe_losanges", "Robe d'arlequin", "Fantaisie", "nuit", "losanges", "Elle a déjà un avis sur la fête de ce soir."), ("robe_bulles", "Robe pétillante", "Élégant", "nuit", "bulles", "Faite pour danser près du buffet."), ("robe_tournesol", "Robe des champs", "Nature", "terre", "fleurs", "Le vent la connaît par son prénom.")])
lot("top_pyjama", "top", 290, [
    ("pyjama_lunes", "Pyjama de lune", "Fantaisie", "nuit", "lunes", "Il s'endort avant toi."), ("pyjama_nuages", "Pyjama des nuages", "Fantaisie", "doux", "nuages", "Homologué pour les siestes de trois heures."), ("pyjama_poissons", "Pyjama aux poissons", "Fantaisie", "vif", "poissons", "On y compte les sardines au lieu des moutons.")])
lot("bottom_jogging", "bottom", 220, [("jogging_vagues", "Jogging des vagues", "Sport", "vif", "vagues", "Il court mieux dans le sens du vent."), ("jogging_etoiles", "Jogging étoilé", "Sport", "nuit", "etoiles", "Pour les tours d'île au clair de lune.")])
lot("bottom_jean", "bottom", 340, [("jean_coeurs", "Jean à cœurs", "Quotidien", "nuit", "coeurs", "Il a été recousu avec affection."), ("pantalon_carreaux", "Pantalon à carreaux", "Élégant", "terre", "carreaux", "Il va avec tout, sauf avec les autres carreaux.")])
lot("bottom_short", "bottom", 230, [("short_poissons", "Short aux poissons", "Été", "vif", "poissons", "Il sait nager, lui."), ("short_fraises", "Short aux fraises", "Été", "clair", "fraises", "Assis dans l'herbe, il se camoufle."), ("short_zigzag", "Short zigzag", "Sport", "doux", "zigzag", "Il ne marche jamais droit.")])
lot("bottom_jupe", "bottom", 360, [("jupe_fleurs", "Jupe fleurie", "Été", "doux", "fleurs", "Trois tours, et c'est le printemps."), ("jupe_lunes", "Jupe de minuit", "Élégant", "nuit", "lunes", "Elle brille un tout petit peu. Surtout si on y croit."), ("jupe_losanges", "Jupe à losanges", "Élégant", "vif", "losanges", "Elle a gagné un concours. Elle ne dit pas lequel.")])
lot("bottom_collant", "bottom", 190, [("collant_coeurs", "Collants à cœurs", "Fantaisie", "vif", "coeurs", "Quarante-deux cœurs par jambe."), ("collant_losanges", "Collants d'arlequin", "Fantaisie", "nuit", "losanges", "Ils dansent même quand tu t'assois."), ("collant_flocons", "Collants tricotés", "Hiver", "clair", "tricot", "Tes genoux t'envoient une carte de remerciement.")])
lot("shoes_chaussons", "shoes", 170, [("chaussons_coeurs", "Chaussons tendres", "Quotidien", "doux", "coeurs", "Ils connaissent le chemin du canapé.")])
lot("shoes_baskets", "shoes", 390, [("baskets_vagues", "Baskets des vagues", "Sport", "vif", "vagues", "Elles laissent des traces de sel."), ("baskets_zigzag", "Baskets éclair", "Sport", "nuit", "zigzag", "On les entend arriver après toi.")])
lot("shoes_bottes", "shoes", 330, [("bottes_poissons", "Bottes aux poissons", "Nature", "vif", "poissons", "Garanties sans fuite, sauf de poissons."), ("bottes_terre", "Bottes de jardin", "Nature", "terre", None, "Elles ont vu plus de boue que de tapis.")])
lot("shoes_ballerines", "shoes", 360, [("ballerines_fleurs", "Ballerines fleuries", "Élégant", "clair", "fleurs", "Elles marchent sur la pointe des pétales.")])
lot("hat_bonnet", "hat", 250, [("bonnet_zigzag", "Bonnet des cimes", "Hiver", "vif", "zigzag", "Il garde les idées au chaud."), ("bonnet_coeurs", "Bonnet à cœurs", "Hiver", "doux", "coeurs", "Tricoté pendant une très longue conversation.")])
lot("hat_casquette", "hat", 240, [("casquette_vagues", "Casquette du large", "Sport", "vif", "vagues", "La visière pointe toujours vers la mer."), ("casquette_etoiles", "Casquette étoilée", "Sport", "nuit", "etoiles", "À l'endroit le jour, à l'envers la nuit.")])
lot("hat_paille", "hat", 280, [("paille_ruban", "Grand chapeau de paille", "Été", "terre", None, "Son ruban a déjà fait le tour de l'île.")])
lot("hat_bob", "hat", 260, [("bob_poissons", "Bob aux poissons", "Été", "clair", "poissons", "Le chapeau officiel des bredouilles."), ("bob_fraises", "Bob aux fraises", "Été", "doux", "fraises", "Une guêpe le suit depuis mardi.")])
lot("hat_beret", "hat", 320, [("beret_pois", "Béret à pois", "Quotidien", "vif", "pois", "Grisou veut le même. Il ne le dira pas.")])
lot("hat_noeud", "hat", 180, [("noeud_pois", "Nœud à pois", "Fantaisie", "vif", "pois", "Un paquet cadeau, c'est toi.")])
lot("acc_echarpe", "neck", 260, [("echarpe_zigzag", "Écharpe zigzag", "Hiver", "vif", "zigzag", "Trois tours de cou, zéro courant d'air."), ("echarpe_tricot", "Écharpe de mamie", "Hiver", "terre", "tricot", "Trop longue exprès.")])
lot("acc_sac_dos", "bag", 420, [("sac_etoiles", "Sac des étoiles", "Quotidien", "nuit", "etoiles", "Il pèse exactement une nuit."), ("sac_coeurs", "Sac à cœurs", "Quotidien", "doux", "coeurs", "Il reste toujours une place pour un goûter.")])

# --- la collection de Garance, à la Maison Paillette : on ne la trouve qu'en ville
def ville(id, slot, name, cat, mesh, prix, desc, colors, **k):
    add(id, slot, name, cat, mesh, prix, desc, colors, ville=True, **k)
    W["items"][-1]["verrou"] = "Maison Paillette, à Belle-Étoile"


ville("costume_gala", "top", "Costume de gala", "Élégant", "top_chic", 1400, "Il se tient droit tout seul. Il n'y a plus qu'à suivre.", [c("#2A2350", "#F2C14E", "#FFF6E8", "losanges", "#4A3F86"), c("#7A1F3D", "#F2C14E", "#FFF6E8", "losanges", "#A8375A"), c("#F6EFE0", "#C9A24B", "#FFFFFF", "losanges", "#E6D9B8")])
ville("veste_paillettes", "top", "Veste à paillettes", "Fantaisie", "top_sweat", 1250, "On te voit arriver. Et repartir. Et être assis.", [c("#7A4FB0", "#F2C14E", "#FFFFFF", "etoiles", "#FFE58A"), c("#1F8A8A", "#FFD0E8", "#FFFFFF", "etoiles", "#BFF5E6"), c("#E8517A", "#FFFFFF", "#FFFFFF", "etoiles", "#FFD9E6")])
ville("robe_bal", "top", "Robe de bal", "Élégant", "top_robe", 1600, "Elle fait un tour de plus que toi.", [c("#5A3FA0", "#FFD98A", "#FFFFFF", "lunes", "#FFD98A"), c("#C2407A", "#FFE3EC", "#FFFFFF", "etoiles", "#FFC2DA"), c("#1F5F7A", "#CFF0F5", "#FFFFFF", "bulles", "#8FD6E0")])
ville("robe_paon", "top", "Robe couleur de paon", "Élégant", "top_robe", 1350, "Garance l'a cousue les yeux fermés. Elle les a rouverts, et elle a pleuré.", [c("#1F8A8A", "#F2C14E", "#FFFFFF", "feuilles", "#3FBF9B"), c("#2F6FB0", "#F2C14E", "#FFFFFF", "feuilles", "#5FA8E0"), c("#7A4FB0", "#3FBF9B", "#FFFFFF", "feuilles", "#A98AE0")])
ville("robe_boulevard", "top", "Robe du boulevard", "Quotidien", "top_robe", 780, "Parfaite pour traverser en dehors des clous. Non : dans les clous.", [c("#33507F", "#FFFFFF", "#FFFFFF", "rayures", "#FFFFFF"), c("#D94F4F", "#FFFFFF", "#FFFFFF", "rayures", "#FFE3DC"), c("#3F7F6B", "#FFF3D6", "#FFFFFF", "rayures", "#CFEFDF")])
ville("pull_toits", "top", "Pull des toits", "Quotidien", "top_pull", 560, "On y lit la ligne des cheminées, si on penche la tête.", [c("#4E4A78", "#F2B33D", "#FFFFFF", "zigzag", "#F08A6A"), c("#F6E3C4", "#8A4B2A", "#FFFFFF", "zigzag", "#D98A52"), c("#5F7FA8", "#FFFFFF", "#FFFFFF", "zigzag", "#CFE0F2")])
ville("tee_ville", "top", "T-shirt Belle-Étoile", "Quotidien", "top_tee", 300, "Le souvenir officiel. Il en existe deux millions, mais celui-ci est à toi.", [c("#FFF6E8", "#5A4FA8", "#FFFFFF", "etoiles", "#F2C14E"), c("#5A4FA8", "#FFD166", "#FFFFFF", "etoiles", "#FFD166"), c("#FF8D78", "#FFFFFF", "#FFFFFF", "etoiles", "#FFFFFF")])
ville("trench_soir", "top", "Trench du soir", "Élégant", "top_cire", 980, "Col relevé, tu sais des choses. Col baissé aussi.", [c("#CDB08A", "#7A5638", "#FFFFFF"), c("#3A3A58", "#C27AE0", "#FFFFFF"), c("#8A2F3F", "#F6D28A", "#FFFFFF")])
ville("pantalon_gala", "bottom", "Pantalon de gala", "Élégant", "bottom_jean", 620, "Le pli est réel. On a vérifié avec une règle.", [c("#2A2350", "#F2C14E", "#FFFFFF"), c("#4A4A58", "#D9DEEA", "#FFFFFF"), c("#7A1F3D", "#F2C14E", "#FFFFFF")])
ville("jupe_tourbillon", "bottom", "Jupe tourbillon", "Fantaisie", "bottom_jupe", 640, "À la troisième valse, elle continue sans toi.", [c("#E8517A", "#FFD166", "#FFFFFF", "bulles", "#FFD0E0"), c("#7A4FB0", "#FFD0E8", "#FFFFFF", "bulles", "#C9A8F0"), c("#2F9A8A", "#FFF1C9", "#FFFFFF", "bulles", "#A8EBD8")])
ville("souliers_vernis", "shoes", "Souliers vernis", "Élégant", "shoes_ballerines", 520, "On peut s'y regarder. Ils préfèrent quand on sourit.", [c("#26223A", "#F2C14E", "#FFFFFF"), c("#A82F4A", "#FFFFFF", "#FFFFFF"), c("#F6EFE0", "#C9A24B", "#FFFFFF")])
ville("baskets_neon", "shoes", "Baskets néon", "Sport", "shoes_baskets", 640, "Elles s'éteignent pour dormir. En théorie.", [c("#3BF0C0", "#26223A", "#FFFFFF", "zigzag", "#FFFFFF"), c("#FF5FA8", "#26223A", "#FFFFFF", "zigzag", "#FFE58A"), c("#FFE14A", "#5A3FA0", "#FFFFFF", "zigzag", "#FFFFFF")])
ville("haut_de_forme_etoile", "hat", "Haut-de-forme étoilé", "Élégant", "hat_haut_de_forme", 1200, "Le même que la grande tour, en plus portable.", [c("#2F3F8A", "#F2C14E", "#FFE58A", "etoiles", "#FFE58A"), c("#5A1F4A", "#F2C14E", "#FFD0E8", "etoiles", "#FFD0E8"), c("#F6EFE0", "#5A3FA0", "#C27AE0", "etoiles", "#C27AE0")])
ville("beret_peintre", "hat", "Béret de peintre", "Fantaisie", "hat_beret", 420, "Zéphyr l'a déjà taché. C'est ce qui fait son prix.", [c("#2C3148", "#FFD43B", "#FFFFFF", "bulles", "#F06595"), c("#F6F1FF", "#7A66F2", "#FFFFFF", "bulles", "#3BC9DB"), c("#7A66F2", "#FFD43B", "#FFFFFF", "bulles", "#FFD43B")])
ville("casque_dj", "hat", "Casque de Bergamote", "Fantaisie", "hat_casque", 880, "Il reste dedans un peu de musique de quatre heures du matin.", [c("#2A2350", "#C27AE0", "#FFD0E8"), c("#C27AE0", "#2A2350", "#FFFFFF"), c("#F2C14E", "#2A2350", "#FFFFFF")])
ville("couronne_fete", "hat", "Couronne de la nuit", "Fantaisie", "hat_couronne", 940, "À rendre à minuit. Personne ne l'a jamais rendue.", [c("#C27AE0", "#FFE58A", "#FFFFFF"), c("#7FD6E0", "#FFFFFF", "#FFE58A"), c("#FF9FBE", "#FFE58A", "#FFFFFF")])
ville("echarpe_soie", "neck", "Écharpe de soie", "Élégant", "acc_echarpe", 460, "Si légère qu'elle demande où tu vas.", [c("#D9486E", "#F2C14E", "#FFFFFF", "lunes", "#FFD9A0"), c("#2F6FB0", "#FFFFFF", "#FFFFFF", "lunes", "#CFE6FF"), c("#F2D9A0", "#7A4FB0", "#FFFFFF", "lunes", "#B99AE0")])
ville("besace_facteur", "bag", "Besace du facteur", "Quotidien", "acc_besace", 540, "Nougat y a oublié un biscuit. Il est à toi, maintenant.", [c("#8A5A3A", "#F2C14E", "#FFFFFF"), c("#33507F", "#FFD166", "#FFFFFF"), c("#A83F3F", "#F6E3C4", "#FFFFFF")])


# --- la boutique de Rustine, à la Piste Étincelle : tout s'y paie en points de course, jamais en piécettes
def piste(id, slot, name, cat, mesh, points, desc, colors, **k):
    add(id, slot, name, cat, mesh, 0, desc, colors, points=points, **k)
    W["items"][-1]["verrou"] = "Chez Rustine, à la Piste Étincelle"


PLAN = [0, 1, 0, 0.335]
piste("bandeau_piste", "hat", "Bandeau de course", "Sport", "hat_bandeau", 40, "Il retient la sueur, les mèches et les excuses.", [c("#FF7FA8", "#FFFFFF", "#FFE08A"), c("#4FC3F0", "#FFFFFF", "#FFE08A"), c("#FFC45E", "#5B4BB5", "#FFFFFF"), c("#3B3560", "#6FE3F0", "#FFFFFF")])
piste("tee_piste", "top", "Maillot de la Piste", "Sport", "top_tee", 60, "Le numéro est dans le dos. Il change selon l'humeur.", [c("#FF7FA8", "#FFFFFF", "#FFFFFF", "zigzag", "#FFD0E0"), c("#4FC3F0", "#FFFFFF", "#FFFFFF", "zigzag", "#C8F0FF"), c("#5B4BB5", "#FFE08A", "#FFFFFF", "zigzag", "#8F7EE6")])
piste("short_piste", "bottom", "Short à bandes", "Sport", "bottom_short", 60, "Coupé court, pour ne rien laisser traîner derrière soi.", [c("#5B4BB5", "#FFE08A", "#FFFFFF", "rayures", "#7A6AD0"), c("#FF7FA8", "#FFFFFF", "#FFFFFF", "rayures", "#FFC2D6"), c("#2FA58C", "#FFFFFF", "#FFFFFF", "rayures", "#8FE0C8")])
piste("casque_bol", "hat", "Casque bol", "Sport", "hat_casque_bol", 80, "Rond, solide, et un peu fier de sa bosse.", [c("#FF8D78", "#FFFFFF", "#FFE08A"), c("#6CC9AD", "#FFFFFF", "#FFE08A"), c("#8F7EE6", "#FFD166", "#FFFFFF"), c("#3B3560", "#FF7FA8", "#FFFFFF")], plane=PLAN)
piste("genouilleres", "jewel", "Genouillères et coudières", "Sport", "pads_genou", 90, "Elles ont tout vu. Surtout le sol.", [c("#4FC3F0", "#FFFFFF", "#FFE08A"), c("#FF7FA8", "#FFFFFF", "#FFE08A"), c("#3B3560", "#FFC45E", "#FFFFFF"), c("#6CC9AD", "#FFFFFF", "#FF8D78")])
piste("collant_eclair", "bottom", "Collant éclair", "Sport", "bottom_collant", 100, "Le tonnerre arrive juste après toi.", [c("#3B3560", "#FFE08A", "#FFFFFF", "zigzag", "#FFE08A"), c("#4FC3F0", "#FFFFFF", "#FFFFFF", "zigzag", "#FFFFFF"), c("#E8517A", "#FFE08A", "#FFFFFF", "zigzag", "#FFE08A")])
piste("lunettes_piste", "glasses", "Visière de vitesse", "Sport", "acc_lunettes_piste", 120, "Tout est rose, même les bordures.", [c("#FF7FA8", "#FFFFFF", "#3B3560"), c("#6FE3F0", "#3B3560", "#FFFFFF"), c("#FFC45E", "#5B4BB5", "#FFFFFF"), c("#8F7EE6", "#FFE08A", "#FFFFFF")])
piste("baskets_eclair", "shoes", "Baskets de paddock", "Sport", "shoes_baskets", 120, "Pour marcher entre deux courses, l'air de rien.", [c("#FFE08A", "#5B4BB5", "#FFFFFF", "zigzag", "#FF8D78"), c("#FF7FA8", "#FFFFFF", "#FFFFFF", "zigzag", "#FFFFFF"), c("#4FC3F0", "#FFFFFF", "#FFFFFF", "zigzag", "#FFFFFF")])
piste("casque_oreilles", "hat", "Casque à oreilles", "Fantaisie", "hat_casque_oreilles", 160, "Les oreilles entendent venir ceux de derrière.", [c("#FF9EC0", "#FFFFFF", "#FFE08A"), c("#3B3560", "#FF7FA8", "#FFE08A"), c("#FFFFFF", "#8CC4F4", "#FFE08A"), c("#FFC45E", "#FFFFFF", "#FF8D78")], plane=PLAN)
piste("blouson_equipe", "top", "Blouson de l'équipe", "Sport", "top_sweat", 200, "Pirouette a brodé l'étoile elle-même. En roulant.", [c("#5B4BB5", "#FFE08A", "#FFFFFF", "etoiles", "#FFE08A"), c("#E8517A", "#FFFFFF", "#FFFFFF", "etoiles", "#FFD0E0"), c("#2FA58C", "#FFE08A", "#FFFFFF", "etoiles", "#C8F7E0"), c("#2A2350", "#6FE3F0", "#FFFFFF", "etoiles", "#6FE3F0")])
piste("robe_patineuse", "top", "Robe de patineuse", "Fantaisie", "top_robe", 220, "Elle tourne encore quand on s'est arrêté.", [c("#FF9EC0", "#FFFFFF", "#FFFFFF", "etoiles", "#FFFFFF"), c("#6FC7F0", "#FFFFFF", "#FFFFFF", "etoiles", "#FFFFFF"), c("#8F7EE6", "#FFE08A", "#FFFFFF", "etoiles", "#FFE08A")])
piste("jogging_piste", "bottom", "Bas de l'équipe", "Sport", "bottom_jogging", 150, "Deux bandes de chaque côté : une pour aller, une pour revenir.", [c("#5B4BB5", "#FFE08A", "#FFFFFF", "rayures", "#7A6AD0"), c("#E8517A", "#FFFFFF", "#FFFFFF", "rayures", "#F58AAA"), c("#2A2350", "#6FE3F0", "#FFFFFF", "rayures", "#4A3F86")])
piste("casque_comete", "hat", "Casque comète", "Sport", "hat_casque_comete", 300, "Le vent s'y prend les pieds, et s'excuse.", [c("#5B4BB5", "#FFE08A", "#FFFFFF"), c("#FF5F8F", "#FFFFFF", "#FFE08A"), c("#FFFFFF", "#FF8D78", "#4FC3F0"), c("#2A2350", "#6FE3F0", "#FF7FA8")], plane=[0, 1, 0, 0.300])
piste("tenue_etincelle", "top", "Combinaison Étincelle", "Fantaisie", "top_salopette", 340, "Cousue dans un bout de coucher de soleil.", [c("#FF8D78", "#FFE08A", "#FFFFFF", "etoiles", "#FFE08A"), c("#8F7EE6", "#FF9EC0", "#FFFFFF", "etoiles", "#FFD0E8"), c("#3BA8C8", "#FFE08A", "#FFFFFF", "etoiles", "#C8F4FF")])
piste("ailes_piste", "bag", "Ailes d'étincelle", "Fantaisie", "dos_ailes", 420, "Celles du patin de l'enseigne. Il en a repoussé deux autres.", [c("#FFF3C4", "#FF8D78", "#FFFFFF", "etoiles", "#FFD166"), c("#FFD0E8", "#5B4BB5", "#FFFFFF", "etoiles", "#FFFFFF"), c("#C8F4FF", "#4FC3F0", "#FFFFFF", "etoiles", "#FFFFFF")])
piste("fusee_dorsale", "bag", "Fusée dorsale", "Fantaisie", "dos_fusee", 600, "Elle ne pousse pas. Elle encourage.", [c("#FF8D78", "#FFFFFF", "#FFE08A"), c("#4FC3F0", "#FFFFFF", "#FFC45E"), c("#FFFFFF", "#E8517A", "#FFC45E"), c("#2A2350", "#6FE3F0", "#FF7FA8")])


# --- les Étoffes du Ciel, chez Célestine : rare et très cher, on ne les trouve qu'au Monde des Nuages
def ciel(id, slot, name, cat, mesh, prix, desc, colors, **k):
    add(id, slot, name, cat, mesh, prix, desc, colors, nuee=True, **k)
    W["items"][-1]["verrou"] = "Les Étoffes du Ciel, au Monde des Nuages"


ciel("echarpe_arc", "neck", "Écharpe arc-en-ciel", "Fantaisie", "acc_echarpe", 2400, "Elle commence au rouge et finit quand on a chaud.", [c("#FF8FA8", "#8FD8F5", "#FFE08A", "rayures", "#FFE08A"), c("#A9B2FF", "#FFB27A", "#FFFFFF", "rayures", "#A8EBB0"), c("#DDA6F5", "#FFE08A", "#FFFFFF", "rayures", "#8FD8F5")])
ciel("lunettes_levant", "glasses", "Lunettes du levant", "Fantaisie", "acc_lunettes_etoiles", 2600, "On y voit toujours six heures du matin. Prévois une montre.", [c("#FFD36B", "#FFFFFF", "#FF9A7A"), c("#CBB6F5", "#FFFFFF", "#8E7BFF"), c("#FFB7D9", "#FFFFFF", "#FF7FB0")])
ciel("ballerines_rosee", "shoes", "Ballerines de rosée", "Élégant", "shoes_ballerines", 2600, "Elles ne laissent pas de traces, seulement des soupçons.", [c("#FFFFFF", "#FFC4DA", "#FFD36B"), c("#D9C6FA", "#FFFFFF", "#FFD36B"), c("#BFEFFF", "#FFFFFF", "#FFC4DA")])
ciel("jupe_brume", "bottom", "Jupe de brume", "Fantaisie", "bottom_jupe", 2900, "Elle se lève tard, comme la brume. Mais quelle entrée.", [c("#F1E6FF", "#C9B6F7", "#FFFFFF", "bulles", "#FFFFFF"), c("#FFE3EE", "#FF9EC0", "#FFFFFF", "bulles", "#FFFFFF"), c("#DDF3FF", "#8FB8F5", "#FFFFFF", "bulles", "#FFFFFF")])
ciel("pantalon_minuit", "bottom", "Pantalon de minuit", "Élégant", "bottom_jean", 2900, "Il est minuit dans les poches, quelle que soit l'heure.", [c("#2A2C66", "#FFD36B", "#FFFFFF", "etoiles", "#FFE9A8"), c("#4B3F88", "#FFC4DA", "#FFFFFF", "etoiles", "#FFD0E8"), c("#1F4A6E", "#BFEFFF", "#FFFFFF", "etoiles", "#D8F4FF")])
ciel("pull_coton", "top", "Pull en vrai nuage", "Quotidien", "top_pull", 3200, "Par temps gris, il se sent chez lui.", [c("#FFFFFF", "#D9C6FA", "#FFD36B", "bulles", "#F1E6FF"), c("#FFE3EE", "#FFFFFF", "#FFD36B", "bulles", "#FFFFFF"), c("#DDEEFF", "#FFFFFF", "#FFC4DA", "bulles", "#FFFFFF")])
ciel("bottes_nuage", "shoes", "Bottes de sept nuages", "Fantaisie", "shoes_bottes", 3400, "Sept nuages. Pas un de plus, on a mesuré.", [c("#FFFFFF", "#C9B6F7", "#FFD36B", "bulles", "#EFE6FF"), c("#FFC4DA", "#FFFFFF", "#FFD36B", "bulles", "#FFE3EE"), c("#A9C8FF", "#FFFFFF", "#FFD36B", "bulles", "#DDEEFF")])
ciel("chapeau_nuage", "hat", "Chapeau nuage", "Fantaisie", "hat_nuage", 4400, "Il pleut un peu dessous, mais seulement de bonnes idées.", [c("#FFFFFF", "#FFC4DA", "#FFD36B"), c("#E6DAFF", "#FFFFFF", "#FFD36B"), c("#FFE0C8", "#FFFFFF", "#FF9A7A"), c("#8E94C8", "#BFEFFF", "#FFF3C0")])
ciel("manteau_nuees", "top", "Manteau des nuées", "Élégant", "top_cire", 4900, "Coupé dans un ciel de traîne. La traîne est comprise.", [c("#A9C8FF", "#FFFFFF", "#FFD36B"), c("#F2A8CC", "#FFFFFF", "#FFD36B"), c("#5A4F9E", "#FFD36B", "#FFFFFF")])
ciel("robe_aurore", "top", "Robe d'aurore", "Élégant", "top_robe", 5600, "Célestine l'a cousue en une minute. La première du jour.", [c("#FFB7D9", "#FFD36B", "#FFFFFF", "etoiles", "#FFE9A8"), c("#B9B2FF", "#FFFFFF", "#FFD36B", "etoiles", "#FFFFFF"), c("#FFCFA0", "#FF8FB1", "#FFFFFF", "etoiles", "#FFFFFF"), c("#A8EBD8", "#FFFFFF", "#FFD36B", "etoiles", "#FFFFFF")])
ciel("costume_comete", "top", "Costume de comète", "Élégant", "top_chic", 6400, "Il passe une fois tous les soixante-seize ans. Ou tous les jours, si on l'achète.", [c("#2A2C66", "#FFD36B", "#FFFFFF", "etoiles", "#FFE9A8"), c("#FFFFFF", "#FFD36B", "#A9C8FF", "etoiles", "#FFE9A8"), c("#6E2F5E", "#FFC4DA", "#FFFFFF", "etoiles", "#FFD0E8")])
ciel("corne_doree", "hat", "Corne d'or", "Fantaisie", "hat_corne", 6900, "Aurore a dit : « oh ». C'est son plus grand compliment.", [c("#FFFFFF", "#FFF1BE", "#FFD36B"), c("#FFC4DA", "#FFFFFF", "#FFD36B"), c("#CBB6F5", "#FFFFFF", "#BFEFFF"), c("#3E4478", "#FFE9A8", "#FFD36B")])
ciel("aureole", "hat", "Auréole", "Fantaisie", "hat_aureole", 7800, "Elle ne prouve rien. Mais elle éclaire bien pour lire.", [c("#FFD36B", "#FFFFFF", "#FFF3C0"), c("#FFB7D9", "#FFFFFF", "#FFE3EE"), c("#9AD8FF", "#FFFFFF", "#DDF3FF"), c("#C9B6F7", "#FFE08A", "#FFFFFF")])
ciel("couronne_lune", "hat", "Couronne de lune", "Élégant", "hat_couronne_lune", 8600, "La lune en prête une moitié. L'autre, elle la garde pour sortir.", [c("#FFD36B", "#FFFFFF", "#FFF3C0"), c("#D8DCF0", "#9AD8FF", "#FFFFFF"), c("#F2A8CC", "#FFD36B", "#FFF6FA")])
ciel("cape_nuit", "bag", "Cape de nuit claire", "Élégant", "dos_cape", 9800, "Trois mille étoiles, une agrafe. L'agrafe est la plus dure à trouver.", [c("#2A2C66", "#8E7BFF", "#FFD36B", "etoiles", "#FFE9A8"), c("#FFFFFF", "#FFC4DA", "#FFD36B", "etoiles", "#FFE3B0"), c("#7A2F5E", "#FFB23E", "#FFE08A", "lunes", "#FFD0A0"), c("#2F6F8F", "#BFEFFF", "#FFFFFF", "bulles", "#8FD8F5")])
ciel("ailes_nuage", "bag", "Grandes ailes d'en haut", "Fantaisie", "dos_ailes_nuage", 14000, "Elles ne font pas voler. Elles font se tenir droit, et c'est presque pareil.", [c("#FFFFFF", "#FFE3EE", "#FFD36B"), c("#FFC9DE", "#FFFFFF", "#FFE08A"), c("#B9D4FF", "#FFFFFF", "#D9C6FA"), c("#3E4478", "#8E7BFF", "#FFE9A8")])

W["items"] += [i for i in GARDE if not any(j["id"] == i["id"] for j in W["items"])]
json.dump(W, open(P, "w"), ensure_ascii=False, indent=None, separators=(",", ":"))
print(len(W["items"]), "vêtements, dont", sum("prix" in i for i in W["items"]), "en boutique")
