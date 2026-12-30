"""Le catalogue de la Galerie des Merveilles : habits, compagnons, meubles, objets speciaux et packs de piecettes.

python3 tools/contenu/galerie.py
Sorties : data/galerie.json (catalogue), data/wardrobe.json (habits et effets), data/compagnons.json (huit especes), data/batiments.json, data/niveaux.json.
Prix en centimes d'euro : ce sont des prix indicatifs. Le vrai prix, dans la monnaie du joueur, vient du magasin de son telephone.
"""
import json
import os

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data")


def lire(n): return json.load(open(os.path.join(R, n), encoding="utf-8"))


def V(*l, p=None): return [dict(a=a, b=b, c=c, **({"p": q[0], "pc": q[1]} if q else {})) for a, b, c, q in [(x + (None,))[:4] for x in l]]


# --- habits ---------------------------------------------------------------------------------------------------------------------------------
# id : (emplacement, nom, categorie, forme, echelle du motif, couleurs, texte, champs en plus)
HABITS = {
    "g_tee": ("top", "T-shirt Merveille", "Quotidien", "top_tee", 7.0, V(("#FFF4EC", "#C73E6B", "#FFE08A", ("losanges", "#F7C6D4")), ("#5B4A9A", "#FFE08A", "#FFFFFF", ("etoiles", "#FFE08A")), ("#BFE6F2", "#2F7F7A", "#FFFFFF", ("vagues", "#8FCFE0")), ("#FFE9B8", "#F0805E", "#FFFFFF", ("coeurs", "#F7A98A"))), "Celui que tout le monde regarde en premier. Et il est doux.", {}),
    "g_pantalon": ("bottom", "Pantalon à galons", "Élégant", "bottom_jean", 7.0, V(("#3A3468", "#FFD36B", "#FFFFFF"), ("#7E2F4E", "#FFD9A0", "#FFFFFF"), ("#2F6A5E", "#FFE08A", "#FFFFFF"), ("#F3E3D0", "#C73E6B", "#FFFFFF")), "Un galon d'or sur chaque jambe. On marche plus droit, c'est prouvé.", {}),
    "g_baskets": ("shoes", "Baskets éclair", "Sport", "shoes_baskets", 7.0, V(("#FFFFFF", "#F0567A", "#FFE08A"), ("#2A2C66", "#4FC3E8", "#FFFFFF"), ("#FFD45E", "#5B4A9A", "#FFFFFF"), ("#6CC9AD", "#FFFFFF", "#F0805E")), "Elles ne courent pas plus vite. Elles en ont juste l'air.", {}),
    "g_canotier": ("hat", "Canotier à ruban", "Élégant", "hat_canotier_ruban", 7.0, V(("#F6E3B8", "#C73E6B", "#FFFFFF"), ("#FFF4E4", "#5B7BE0", "#FFE08A"), ("#E9C98E", "#2F7F7A", "#FFFFFF"), ("#5B4A6E", "#FFB0C4", "#FFFFFF")), "Celui d'Opaline, à ta taille. Le nœud se porte du côté du cœur.", {"plane": "hat_paille"}),
    "g_sac": ("bag", "Sac cœur", "Fantaisie", "dos_sac_coeur", 7.0, V(("#F0567A", "#FFD0DC", "#FFE08A"), ("#8F7EE6", "#E3DAFA", "#FFE08A"), ("#FFFFFF", "#F0567A", "#FFE08A"), ("#3A3448", "#F58FD0", "#FFFFFF")), "On y range ce que l'on aime. Il est donc toujours trop petit.", {}),
    "g_sweat": ("top", "Sweat d'aurore", "Quotidien", "top_sweat", 7.0, V(("#8F7EE6", "#F7A8C4", "#FFE08A", ("nuages", "#B9A5F2")), ("#F58FB0", "#FFD98A", "#FFFFFF", ("nuages", "#FFB4CA")), ("#4FA8C8", "#C9F5E0", "#FFFFFF", ("nuages", "#86CBE0"))), "La couleur du ciel cinq minutes avant le petit déjeuner.", {}),
    "g_echarpe": ("neck", "Écharpe de nacre", "Élégant", "acc_echarpe", 10.0, V(("#F7E6F2", "#C9B2F2", "#FFE08A"), ("#DDF2F7", "#8FC8E8", "#FFE08A"), ("#FFF0DC", "#F7B08A", "#FFFFFF")), "Elle change de couleur quand on tourne la tête. Alors on tourne la tête.", {"magie": [4, "#ffffff", "#ffffff", 0.9]}),
    "g_veste": ("top", "Veste royale", "Élégant", "top_royal", 9.0, V(("#7E2F4E", "#FFD36B", "#FFF4E4"), ("#2F3A7E", "#FFD36B", "#FFFFFF"), ("#2F6A5E", "#F6E3B0", "#FFFFFF"), ("#FFF4EC", "#C73E6B", "#FFD36B")), "Des épaulettes, un plastron, une étoile à la ceinture. Le trône n'est pas compris.", {"covers_bottom": False}),
    "g_bottines": ("shoes", "Bottines ailées", "Élégant", "shoes_etoile", 7.0, V(("#8A5B3E", "#FFE0B0", "#FFFFFF"), ("#3A3468", "#C9B2F2", "#FFE08A"), ("#F7E6DA", "#F58FA8", "#FFE08A")), "Une petite aile sur chaque cheville. Elles servent surtout à être regardées.", {}),
    "g_robe_petales": ("top", "Robe en pétales", "Nature", "top_petales", 8.0, V(("#F58FB4", "#FFC0D4", "#FFE9F0"), ("#8F7EE6", "#C3B4F7", "#F0EAFF"), ("#F7A24B", "#FFCB7A", "#FFF0C8"), ("#6FB4EE", "#B4DAF7", "#EAF6FF")), "Vingt-cinq pétales, cousus un par un. Il en tombe, mais il n'en manque jamais.", {"covers_bottom": True, "fx": "petales"}),
    "g_chapeau_bocal": ("hat", "Chapeau-bocal", "Fantaisie", "hat_bocal", 7.0, V(("#F7954B", "#FFFFFF", "#F0DDB4", ), ("#F0567A", "#8FD8F5", "#F0DDB4"), ("#5B7BE0", "#FFE08A", "#F7E6DA")), "Le poisson voit du pays. Il dit que tu te balances un peu.", {"plane": "hat_paille", "fx": "bocal", "verre": [0.545, 0.150]}),
    "g_bottes_etoile": ("shoes", "Bottes des étoiles", "Fantaisie", "shoes_etoile", 7.0, V(("#3B3C86", "#FFE08A", "#FFFFFF"), ("#7E2F6E", "#FFD0F0", "#FFFFFF"), ("#1F5F6E", "#BFF5E8", "#FFFFFF")), "Chaque pas laisse une étoile. Personne ne se perd derrière toi.", {"magie": [5, "#8f7ee6", "#4fc3e8", 0.9], "fx": "bottes"}),
    "g_ailes_papillon": ("bag", "Ailes de papillon", "Fantaisie", "dos_ailes_papillon", 7.0, V(("#F7A24B", "#4A2E4E", "#FFE9A8"), ("#6FB4EE", "#2A2C66", "#E8F6FF"), ("#F58FD0", "#5B2A5E", "#FFE6F5"), ("#8FE0A8", "#1F4E46", "#F6FFD8")), "Elles battent toutes seules. Elles attendent juste le bon vent.", {"magie": [4, "#ffffff", "#ffffff", 1.0], "bat": [0.55, 3.2, 0.03], "fx": "papillon"}),
    "g_cape_aurore": ("bag", "Cape d'aurore", "Élégant", "dos_cape_etoiles", 7.0, V(("#2F3A7E", "#8F7EE6", "#FFE08A"), ("#1F5F6E", "#4FC3A8", "#FFF4C8"), ("#6E2F5E", "#F58FB4", "#FFE08A")), "On l'a taillée dans un ciel du nord. Le ciel n'a rien dit.", {"magie": [5, "#7fe8c8", "#c08cff", 1.1]}),
}
TENUES = {
    "galaxie": ("Galaxie", 1, V(("#2B2560", "#FFD98A", "#FFFFFF"), ("#4A1F5E", "#FFC4E8", "#FFFFFF"), ("#123B5E", "#A8F0E8", "#FFFFFF")), [["#8a4dff", "#33b8ff"], ["#ff5fc0", "#8a6bff"], ["#1fc8b8", "#5f7bff"]], "dos_cape_etoiles", None, "couronne_galaxie",
                ("Tunique de la galaxie", "Une nébuleuse entière, repassée avec soin.", "Couronne des planètes", "Quatre planètes en orbite. Ne pas se baisser trop vite.", "Cape de la galaxie", "Elle est plus grande dedans que dehors.", "Bottines de la galaxie", "Un petit pas pour toi. Un grand pas aussi, d'ailleurs.")),
    "phenix": ("Phénix", 2, V(("#B3261E", "#FFB23E", "#FFF0B0"), ("#5E1F8A", "#FF6FB0", "#FFE0F5"), ("#0F5F8A", "#5FE0F0", "#EFFFFF")), [["#ff7a1f", "#ffe07a"], ["#ff5fd0", "#ffd0a0"], ["#2fb8ff", "#d8ffff"]], "dos_ailes_phenix", [0.34, 2.6, 0.04], "crete_phenix",
               ("Tunique du phénix", "Tiède en hiver, tiède en été. Ne prend jamais feu : c'est déjà fait.", "Crête du phénix", "Sept plumes qui n'ont jamais connu le froid.", "Ailes du phénix", "Elles brûlent, mais elles ne brûlent rien.", "Bottines du phénix", "Elles laissent des braises. Elles les ramassent en rentrant.")),
    "cristal": ("Cristal", 3, V(("#7FC8EE", "#E8FAFF", "#FFFFFF"), ("#C49AF2", "#F7E8FF", "#FFFFFF"), ("#8FE8C0", "#F0FFF4", "#FFFFFF")), [["#d0f6ff", "#bff0ff"], ["#f0d0ff", "#e8c8ff"], ["#d8ffe8", "#c0ffe0"]], "dos_ailes_cristal", [0.16, 1.7, 0.05], "couronne_cristal",
                ("Tunique de cristal", "Taillée dans un seul glaçon. Il a mis cent ans à dire oui.", "Couronne de givre", "Dix-sept aiguilles de glace. Aucune ne fond.", "Ailes de cristal", "Quatorze éclats qui flottent dans ton dos, sans jamais se toucher.", "Bottines de cristal", "Du givre pousse sous chaque pas. En plein mois d'août aussi.")),
}
EFFETS = {
    "bulles": ("Bulles de savon", "Une dizaine de bulles te suivent partout. Elles ne piquent pas les yeux.", "#bfe8f7", "#ffd8f5"),
    "notes": ("En musique", "Des notes s'échappent de tes poches. C'est ton humeur que l'on entend.", "#ff8fb0", "#7fc8ff"),
    "poussiere": ("Poussière d'étoile", "Ça brille autour de toi, et ça brille encore où tu es passé.", "#ffe08a", "#ffffff"),
    "fleurs": ("Pas fleuris", "Une fleur pousse à chacun de tes pas. Elle s'en va avant l'heure de l'arrosage.", "#ff9ac0", "#ffe08a"),
    "lucioles": ("Escorte de lucioles", "Elles t'ont élu. La nuit, plus besoin de lampe.", "#fff0a0", "#c8ffb0"),
    "nuee": ("Nuée de papillons", "Huit papillons, toujours les mêmes. Ils ont chacun leur caractère.", "#ff9fd0", "#8fd0ff"),
    "arc": ("Traîne arc-en-ciel", "Un ruban de sept couleurs flotte derrière toi. Plus tu cours, plus il est long.", "#ff8f9f", "#7fc8ff"),
    "or": ("Aura dorée", "Un cercle de lumière, un voile d'or, et des étoiles qui montent. On te voit venir, et c'est bien le but.", "#ffc94a", "#fff6d0"),
}

w = lire("wardrobe.json"); w["items"] = [x for x in w["items"] if not x.get("galerie")]; plans = {x["mesh"]: x["plane"] for x in w["items"] if "plane" in x}


def habit(k, slot, nom, cat, mesh, sc, col, desc, ex):
    d = dict(id=k, slot=slot, name=nom, cat=cat, mesh=mesh, scale=sc, colors=col, desc=desc, verrou="La Galerie des Merveilles", galerie=True); ex = dict(ex)
    if isinstance(ex.get("plane"), str): ex["plane"] = plans[ex["plane"]]
    if ex.get("covers_bottom") is False: ex.pop("covers_bottom")
    d.update(ex); w["items"].append(d)


for k, h in HABITS.items(): habit(k, *h)
for k, (nom, mode, col, mag, dos, bat, tete, t) in TENUES.items():
    M = lambda f: [mode, mag, None, f]
    for suf, slot, mesh, i, ex in (("haut", "top", "top_royal", 0, {"covers_bottom": True, "fx": k}), ("tete", "hat", "hat_" + tete, 2, {}), ("dos", "bag", dos, 4, {"bat": bat} if bat else {}), ("pieds", "shoes", "shoes_etoile", 6, {})):
        habit("g_%s_%s" % (k, suf), slot, t[i], "Fantaisie", mesh, 9.0, [dict(c, m=m) for c, m in zip(col, mag)], t[i + 1], {"magie": [mode, "", "", 1.0], **ex})
for k, (nom, desc, a, b) in EFFETS.items(): habit("g_fx_" + k, "effet", nom, "Effet", "", 1.0, [dict(a=a, b=b, c="#FFFFFF")], desc, {"fx": k})
json.dump(w, open(os.path.join(R, "wardrobe.json"), "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))

# --- compagnons -----------------------------------------------------------------------------------------------------------------------------
c = lire("compagnons.json")


def teinte(liste, nom, code):
    l = c[liste]
    for i, x in enumerate(l):
        if x[0] == nom: return i
    l.append([nom, code]); return len(l) - 1


PLATS, TERRE = ["plat", "poisson", "fruit"], [["branche", 5, 0], ["caillou", 5, 0], ["pomme_de_pin", 4, 0], ["argile", 4, 1], ["minerai", 3, 2], ["cristal", 2, 4], ["poussiere_etoile", 1, 5]]
CIEL = [["poussiere_etoile", 5, 0], ["cristal", 4, 0], ["pomme_de_pin", 3, 0], ["minerai", 3, 1], ["perle_reve", 1, 4], ["or", 1, 5]]
BETES = {
    "herisson": ("Hérisson", "m", "couine", 1.15, "Il roule en boule quand il est content. Il est souvent content.", (("Chocolat", ""), ("Vanille", ""), ("Noisette", "#C79A6B")), ["biscuit_os", "pomme", "poire", "champignon"], {}),
    "renardeau": ("Renardeau", "m", "jappe", 1.25, "Il a toujours l'air d'avoir une idée. En général, c'est une bêtise.", (("Renard", "#F0803E"), ("Blanc", ""), ("Bleu", "")), ["biscuit_os", "brochette", "poisson_grille", "fraise"], {}),
    "panda_roux": ("Panda roux", "m", "ronron", 1.3, "Il marche comme s'il portait des pantoufles. Il aimerait bien, d'ailleurs.", (("Cuivre", "#C8603A"), ("Réglisse", "#4A2E32"), ("Vert", "")), ["biscuit_os", "pomme", "the_fleurs", "salade_composee"], {}),
    "axolotl": ("Axolotl", "m", "bulle", 1.0, "Il nage dans l'air, et il sourit même en dormant. On n'a jamais su pourquoi.", (("Dragée", "#F9B4C8"), ("Rose pâle", ""), ("Framboise", "#E0567E")), ["biscuit_os", "poisson_grille", "soupe_algues", "madeleines"], {"magie": [["bulles", 0, 0.16, 0, 0.20, "#d8f5ff", "#ffe0f0", 5]]}),
    "licorne": ("Petite licorne", "f", "cristal", 1.2, "Sa corne éclaire quand elle réfléchit. Elle réfléchit surtout au goûter.", (("Perle", "#FFFFFF"), ("Lilas pâle", "#E8D8F5"), ("Rose", "")), ["biscuit_os", "sorbet_arc", "tarte_fraise", "carotte"], {"magie": [["etincelles", 0, 0.46, 0.04, 0.27, "#fff0c0", "#ffc8f0", 8]]}),
    "meduse": ("Méduse de lune", "f", "goutte", 0.9, "Elle flotte sans bruit, et elle éclaire la chambre. Elle ne pique que les bonbons.", (("Améthyste", "#B9A2FF"), ("Guimauve", "#FFC8F0"), ("Lagon", "#7FE0F5")), ["biscuit_os", "soupe_algues", "sirop_lune", "glace"], {"magie": [["bulles", 0, 0.10, 0, 0.24, "#d8f5ff", "#ffd8f5", 6]], "atours": "c_meduse"}),
    "faon_etoile": ("Faon étoilé", "m", "cristal", 0.85, "Il est né une nuit où toutes les étoiles tombaient. Il en a gardé quelques-unes.", (("Nuit étoilée", "#4E4A9A"), ("Crépuscule", "#C9D6FF"), ("Glacier", "#8FE8FF")), ["biscuit_os", "gateau_etoile", "pomme", "sorbet_arc"], {"magie": [["etincelles", 0, 0.46, 0.02, 0.36, "#fff3b8", "#8fe8ff", 10], ["orbite", 0, 0.62, 0.12, 0.17, "#ffffff", "#8fe8ff", 5]], "atours": "c_faon"}),
    "phenix": ("Phénix", "m", "piou", 0.7, "Il a mille ans, et il a peur des souris. Ne le dis à personne.", (("Braise", "#E8432F"), ("Flamme", "#FF9A3A"), ("Or", "#FFE08A")), ["biscuit_os", "brochette", "gateau_etoile", "tarte_fraise"], {"magie": [["braises", 0, 0.24, -0.16, 0.20, "#ffc24a", "#ff6a3a", 11], ["spirale", 0, 0.16, 0, 0.26, "#ffe9a0", "#ff9a4a", 9]], "atours": "c_phenix"}),
}
objets = lire("objets.json"); objets = objets.get("objets", objets)
for k, (nom, g, cri, ton, desc, robe, aime, ex) in BETES.items():
    r = [teinte(l, *t) for l, t in zip(("pelages", "ventres", "colliers"), robe)]
    c["especes"][k] = dict(nom=nom, genre=g, cle="galerie", cadeau=True, galerie=True, cri=cri, ton=ton, desc=desc, robe=r, aime=aime, mange=PLATS, trouve=CIEL if ex.get("atours") else TERRE, **ex)
json.dump(c, open(os.path.join(R, "compagnons.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

# --- le catalogue ---------------------------------------------------------------------------------------------------------------------------
A = []


def article(id_, rayon, genre, nom, cents, rarete, desc, **k): A.append(dict(id=id_, rayon=rayon, genre=genre, nom=nom, cents=cents, rarete=rarete, desc=desc, **k))


for id_, nom, cents, n, ra, d in (("pieces_1", "Pack découverte", 100, 1000, "classique", "Une petite bourse, pour voir."), ("pieces_2", "Petit pack", 200, 2100, "classique", "De quoi remplir un coin du salon."), ("pieces_5", "Pack standard", 500, 5500, "classique", "Une bourse bien ronde."),
                                   ("pieces_10", "Pack avancé", 1000, 11500, "rare", "Un coffret plein."), ("pieces_20", "Pack premium", 2000, 24000, "rare", "Un coffre qui ferme à peine."), ("pieces_50", "Pack supérieur", 5000, 62000, "epique", "Un grand coffre, et la clé."), ("pieces_100", "Grand pack", 10000, 130000, "legendaire", "Le coffre du roi. Il a dit oui.")): article(id_, "pieces", "Piécettes", nom, cents, ra, d, piecettes=n)
G = {"top": "Haut", "bottom": "Pantalon", "shoes": "Chaussures", "hat": "Chapeau", "bag": "Dans le dos", "neck": "Accessoire"}
for k, cents, ra in (("g_tee", 50, "classique"), ("g_pantalon", 50, "classique"), ("g_canotier", 100, "classique"), ("g_baskets", 100, "classique"), ("g_sac", 100, "classique"), ("g_sweat", 100, "classique"), ("g_echarpe", 150, "rare"), ("g_bottines", 200, "rare"), ("g_veste", 200, "rare"), ("g_robe_petales", 250, "rare"),
                     ("g_chapeau_bocal", 300, "epique"), ("g_bottes_etoile", 300, "epique"), ("g_ailes_papillon", 350, "epique"), ("g_cape_aurore", 350, "epique")): h = HABITS[k]; article(k[2:], "vetements", "Veste" if k == "g_veste" else G[h[0]], h[1], cents, ra, h[6], tenue=[k])
for k, d in (("galaxie", "Tunique, cape, couronne et bottines. Une nébuleuse bouge dans le tissu, des étoiles te tournent autour, et le geste « Merveille » les fait toutes s'envoler."), ("phenix", "Tunique, ailes, crête et bottines. Le tissu brûle sans brûler, les ailes battent, des braises montent, et le geste « Merveille » les embrase."),
             ("cristal", "Tunique, ailes, couronne et bottines. La glace scintille, il neige autour de toi, et le geste « Merveille » fait éclater mille éclats.")): article("tenue_" + k, "vetements", "Tenue complète", "Tenue " + TENUES[k][0], 500, "legendaire", d, tenue=["g_%s_%s" % (k, s) for s in ("haut", "tete", "dos", "pieds")])
for k, cents, ra in (("herisson", 50, "classique"), ("renardeau", 100, "classique"), ("panda_roux", 150, "rare"), ("axolotl", 200, "rare"), ("licorne", 300, "epique"), ("meduse", 350, "epique"), ("faon_etoile", 500, "legendaire"), ("phenix", 500, "legendaire")): article(k, "compagnons", {"classique": "Petit animal", "rare": "Animal rare", "epique": "Créature magique", "legendaire": "Créature légendaire"}[ra], BETES[k][0], cents, ra, BETES[k][4], bete=k)
m = lire("meubles.json")["objets"]; GM = {"assise": "Assise", "table": "Table", "rangement": "Étagère", "lit": "Lit", "lumiere": "Lumière", "mur": "Décoration murale", "nature": "Plante", "deco": "Objet rare"}
for k, cents, ra, g in (("table_rosace", 50, "classique", ""), ("chaise_papillon", 50, "classique", "Chaise"), ("etagere_lune", 100, "classique", ""), ("jardiniere_cygne", 100, "classique", "Jardin"), ("canape_coquille", 150, "classique", "Canapé"), ("plante_cristal", 150, "rare", ""), ("vitrail_colibri", 200, "rare", ""), ("lampe_meduse", 200, "rare", "Lampe"), ("lit_carrosse", 250, "rare", ""),
                        ("bocal_galaxie", 300, "epique", "Objet lumineux"), ("cheminee_dragon", 350, "epique", "Cheminée"), ("arbre_lanternes", 350, "epique", "Jardin"), ("piano_aurore", 500, "legendaire", "Piano"), ("fontaine_etoiles", 500, "legendaire", "Jardin")): article(k, "meubles", g or GM[m[k]["cat"]], m[k]["nom"], cents, ra, m[k]["desc"], objet=k)
for k, cents, ra in (("bulles", 50, "classique"), ("notes", 100, "classique"), ("poussiere", 100, "classique")): article("fx_" + k, "speciaux", "Effet autour de toi", EFFETS[k][0], cents, ra, EFFETS[k][1], tenue=["g_fx_" + k])
article("boule_ile", "speciaux", "Objet de saison", m["boule_ile"]["nom"], 100, "classique", m["boule_ile"]["desc"], objet="boule_ile")
for k, cents, ra in (("fleurs", 200, "rare"), ("lucioles", 200, "rare")): article("fx_" + k, "speciaux", "Effet autour de toi", EFFETS[k][0], cents, ra, EFFETS[k][1], tenue=["g_fx_" + k])
article("oeuf_dragon", "speciaux", "Objet de collection", m["oeuf_dragon"]["nom"], 200, "rare", m["oeuf_dragon"]["desc"], objet="oeuf_dragon"); article("fx_nuee", "speciaux", "Effet autour de toi", EFFETS["nuee"][0], 300, "epique", EFFETS["nuee"][1], tenue=["g_fx_nuee"])
article("automate_lune", "speciaux", "Objet de collection", m["automate_lune"]["nom"], 300, "epique", m["automate_lune"]["desc"], objet="automate_lune"); article("fx_arc", "speciaux", "Effet autour de toi", EFFETS["arc"][0], 350, "epique", EFFETS["arc"][1], tenue=["g_fx_arc"]); article("fx_or", "speciaux", "Effet autour de toi", EFFETS["or"][0], 500, "legendaire", EFFETS["or"][1], tenue=["g_fx_or"])
json.dump(dict(rayons=[["pieces", "Pièces", "songe"], ["vetements", "Vêtements", "cintre"], ["compagnons", "Compagnons", "patte"], ["meubles", "Meubles", "meuble"], ["speciaux", "Objets spéciaux", "eclat"]],
               raretes=dict(classique=["Classique", "#7F9CC4"], rare=["Rare", "#3FA9C8"], epique=["Épique", "#9A6BE0"], legendaire=["Légendaire", "#EFA02E"]), articles=A), open(os.path.join(R, "galerie.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

# --- le batiment ------------------------------------------------------------------------------------------------------------------------------
b = lire("batiments.json"); b["galerie"] = dict(nom="Galerie des Merveilles", article="la", chapeau="une couronne", tenancier="", niv=1, prix=0, mat={}, desc="La boutique d'Opaline. Des merveilles que l'on ne trouve nulle part ailleurs. Regarder est gratuit.", heures=[0, 24])
json.dump(b, open(os.path.join(R, "batiments.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
n = lire("niveaux.json"); n["cles"]["galerie"] = 1; json.dump(n, open(os.path.join(R, "niveaux.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
from collections import Counter  # noqa: E402
print(len(A), "articles", Counter(a["rayon"] for a in A), Counter(a["rarete"] for a in A)); assert all(50 <= a["cents"] <= 500 for a in A if a["rayon"] != "pieces") and len({a["id"] for a in A}) == len(A)
# ce que le serveur sait vendre, et combien de piecettes contient chaque pack : lui seul fait foi
json.dump({a["id"]: a.get("piecettes", 0) for a in A}, open(os.path.join(R, "..", "serveur", "src", "articles.json"), "w", encoding="utf-8"), indent="\t"); print("serveur/src/articles.json")
