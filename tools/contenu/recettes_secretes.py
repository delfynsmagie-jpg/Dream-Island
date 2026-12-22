"""Recettes que le niveau ne donne pas : elles se decouvrent (bouteilles, amities, fetes, musee, iles revees).

r = rarete (1 peu commune, 2 rare, 3 tres rare) ; s = source ; mot = ce que raconte la lettre ou la bouteille.
Sortie : data/recettes_secretes.json
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
B, A, F, M, I = "bouteille", "ami:", "fete:", "musee:", "ile:"
R = {
    "epouvantail": (1, B, "Aux oiseaux : ceci n'est pas un épouvantail, c'est un ami avec un grand chapeau. Voici comment le construire."),
    "bac_sable": (1, B, "J'ai enfermé un morceau de plage dans quatre planches. Elle n'a pas protesté. Je joins le plan."),
    "tableau_ciel": (2, B, "Je peins le ciel tous les jours depuis onze ans. Il n'est jamais prêt à l'heure. Essaie, toi."),
    "machine_ecrire": (2, B, "Cette lettre a été tapée avec la machine dont tu trouveras le plan au dos. Pardon pour les fautes de frappr."),
    "horloge_pied": (2, B, "Elle sonne treize coups quand quelqu'un rêve dans la maison. Plan ci-joint. Ne la regarde pas de travers."),
    "puits": (2, B, "On m'a rendu mon vœu, avec un mot : « adresse incomplète ». Construis-en un chez toi, on ne sait jamais."),
    "moulin": (3, B, "Le vent cherchait du travail. J'ai dessiné ceci. Il a accepté tout de suite."),
    "fauteuil_nuage": (3, B, "Il faut attraper un nuage fatigué, le flatter un peu, puis suivre le plan. Le plus dur, c'est de se relever."),
    "nichoir": (1, A + "aubin", "Les mésanges m'ont demandé où tu habitais. J'ai dit : là où il y aura un nichoir."),
    "etal": (2, A + "grisou", "Entre commerçants, on se doit la vérité : un bel étal fait la moitié du travail. Voici le mien, sur papier."),
    "pot_soleil": (1, A + "brume", "J'ai recopié la recette des pots-soleil. Les tournesols ont relu et corrigé deux fautes."),
    "bassin": (2, A + "neree", "Un petit morceau de mer pour chez toi ! Bon, d'eau douce. Mais avec du caractère !"),
    "brouette": (1, A + "kaki", "Trois planches, une roue, zéro discours. Tu me diras merci au troisième sac de cailloux."),
    "paravent": (2, A + "boreal", "Un vêtement mérite une entrée en scène. Le paravent est la moitié du spectacle."),
    "barbecue": (2, A + "honore", "Mon petit chef, ce plan ne quitte jamais ma poche. Il sent d'ailleurs un peu le romarin."),
    "couronne_fleurs": (1, A + "clapotine", "Une couronne de fleurs sur la porte, et la maison chante juste. Enfin, moi, je l'entends."),
    "cerf_volant": (1, A + "samare", "Trouvé dans un arbre ! Dessiné en deux minutes ! Testé en une ! Il vole ! Presque droit !"),
    "horloge_murale": (1, A + "quasar", "Le temps n'existe pas. Mais il est l'heure du thé. D'où ce plan."),
    "oeuf_fleuri": (2, F + "fleurs", ""), "barque_fleurie": (2, F + "peche", ""), "boite_musique": (2, F + "musique", ""), "citrouille": (2, F + "recoltes", ""),
    "lampions": (2, F + "lanternes", ""), "bonhomme_neige": (2, F + "neige", ""), "borne_etoile": (3, F + "voeux", ""),
    "globe": (2, M + "15", ""), "totem": (3, M + "50", ""),
    "parasol": (2, I + "palmes", ""), "sapin_lumineux": (3, I + "givre", ""), "panier_moisson": (3, I + "feuilles", ""),
}

if __name__ == "__main__":
    items = json.load(open(os.path.join(ROOT, "data/meubles.json")))["objets"]
    assert all(k in items for k in R), [k for k in R if k not in items]
    json.dump({k: dict(r=r, s=s, mot=m) for k, (r, s, m) in R.items()}, open(os.path.join(ROOT, "data/recettes_secretes.json"), "w"), ensure_ascii=False, indent=1)
    print(len(R), "recettes secretes")
