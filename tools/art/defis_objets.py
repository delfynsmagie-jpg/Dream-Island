"""Les recompenses des maisons de defis : l'arene Boum et le manoir des Ombres. On les paie en points gagnes sur place, jamais en argent.

python3 tools/art/defis_objets.py            tout refaire (modeles et fiches)
python3 tools/art/defis_objets.py fiches     noms et textes seulement
Sorties : assets/models/meubles_defis.glb, data/meubles.json
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jardin as J_  # noqa: E402
from jardin import *  # noqa: E402,F403
from jardin import B, Cy, Sp, Tu, Ex, St, H, mfinish, measure, semer_, cos, sin, PI, ROOT, WHITE, GOLD  # noqa: E402
from meshlib import T, S, Rx, Ry, Rz, save_static  # noqa: E402
import defis as D_  # noqa: E402

BOIS = H("#C99566"); BOIS_F = H("#8E6244"); CREME = H("#FFF4DF"); OR = H("#F2BE4E"); ENCRE = H("#3A3157")


def mis(ms, k): return [m.transform(S(k)) for m in ms]


def tapis_ring():
    """Un rond de toile, une moitie de chaque couleur, une etoile au milieu."""
    from meubles import col, z2
    ms = [Cy(1.05, 1.05, 0.016, 0, 0, 0, 2, None, 60, b=0.005)]
    for s, zone in ((1, 1), (-1, 3)): ms.append(Ex([(0, -0.93)] + [(s * sin(a) * 0.93, -cos(a) * 0.93) for a in np.linspace(0.02, PI - 0.02, 26)] + [(0, 0.93)], 0.004, 0, 0, 0, zone, None, 0.001, M=T(0, 0.017, 0) @ Rx(-90)))
    return ms + [Cy(0.27, 0.27, 0.004, 0, 0.0215, 0, 2, None, 36, b=0.001), Ex([(cos(PI / 2 + k * PI / 5) * (0.22 if k % 2 == 0 else 0.10), sin(PI / 2 + k * PI / 5) * (0.22 if k % 2 == 0 else 0.10)) for k in range(10)], 0.004, 0, 0, 0, 0, OR, 0.001, M=T(0, 0.026, 0) @ Rx(-90))]


def sac_frappe():
    """Un gros sac de mousse sur sa potence. Il revient toujours dire bonjour."""
    ms = [B(0.86, 0.06, 0.62, 0, 0, 0, 0, BOIS_F, 0.02), Cy(0.045, 0.04, 1.92, -0.34, 0.05, 0, 0, BOIS, 12), Tu([(-0.34, 1.94, 0), (-0.10, 2.05, 0), (0.16, 2.00, 0)], 0.040, 0, BOIS, 9), Tu([(-0.34, 1.50, 0), (-0.06, 2.00, 0)], 0.025, 0, BOIS, 7), Tu([(0.16, 2.0, 0), (0.16, 1.72, 0)], 0.014, 0, ENCRE, 6)]
    return ms + [Cy(0.20, 0.20, 0.96, 0.16, 0.70, 0, 1, None, 26, b=0.07), Cy(0.205, 0.205, 0.10, 0.16, 0.84, 0, 2, None, 26), Cy(0.205, 0.205, 0.10, 0.16, 1.40, 0, 2, None, 26), Sp(0.10, 0.10, 0.05, 0.16, 1.68, 0, 3, None, 14, 9), St(0.11, 0.16, 1.17, 0.195, 3, None, 0.03)]


def gong_salon(): return mis(D_.gong(), 0.62)


def peluche_edredon():
    """L'arbitre, en peluche, avec ses gants."""
    P = H("#A9C6EE"); P2 = H("#F4F8FF"); ms = [Sp(0.20, 0.21, 0.17, 0, 0.22, 0, 0, P, 22, 14), Sp(0.13, 0.14, 0.08, 0, 0.21, 0.11, 0, P2, 18, 11), Sp(0.19, 0.17, 0.165, 0, 0.53, 0.01, 0, P, 22, 14), Sp(0.085, 0.060, 0.055, 0, 0.485, 0.155, 0, P2, 14, 9), Sp(0.024, 0.017, 0.016, 0, 0.512, 0.205, 0, ENCRE, 10, 7)]
    for s in (-1, 1): ms += [Sp(0.062, 0.060, 0.040, s * 0.135, 0.665, 0, 0, P, 14, 9), Sp(0.036, 0.034, 0.020, s * 0.135, 0.665, 0.028, 0, P2, 10, 7), Sp(0.017, 0.022, 0.012, s * 0.072, 0.560, 0.157, 0, ENCRE, 9, 7), Sp(0.085, 0.070, 0.105, s * 0.115, 0.065, 0.10, 0, P, 14, 9), Sp(0.048, 0.044, 0.014, s * 0.115, 0.070, 0.198, 0, P2, 10, 7), Tu([(s * 0.16, 0.34, 0.02), (s * 0.23, 0.29, 0.09), (s * 0.22, 0.27, 0.16)], 0.050, 0, P, 9), Sp(0.085, 0.080, 0.075, s * 0.215, 0.275, 0.20, 1, None, 16, 10), Cy(0.055, 0.055, 0.035, 0, 0, 0, 2, None, 14, M=T(s * 0.222, 0.27, 0.125) @ Rx(72))]
    return ms + [Tu([(sin(a) * 0.155, 0.385, cos(a) * 0.135) for a in np.linspace(0, 2 * PI, 25)], 0.026, 3, None, 7)]


def ceinture_champion():
    """La grande ceinture, dans sa vitrine sur pied."""
    ms = [B(1.04, 0.07, 0.44, 0, 0, 0, 0, BOIS_F, 0.02)] + [Cy(0.030, 0.026, 0.62, s * 0.40, 0.06, 0, 0, BOIS, 10) for s in (-1, 1)] + [B(1.14, 0.64, 0.07, 0, 0.60, -0.02, 0, BOIS, 0.03), B(1.02, 0.52, 0.04, 0, 0.66, 0.02, 1, None, 0.015)]
    ms += [Tu([(-0.44, 0.96, 0.07), (-0.22, 0.90, 0.10), (0, 0.885, 0.11), (0.22, 0.90, 0.10), (0.44, 0.96, 0.07)], 0.052, 3, None, 9, n=22), Cy(0.155, 0.150, 0.04, 0, 0, 0, 0, OR, 34, M=T(0, 0.90, 0.10) @ Rx(90)), St(0.115, 0, 0.90, 0.145, 0, H("#FFF1B8"), 0.025, glow=0.4)]
    return ms + [Cy(0.070, 0.066, 0.03, 0, 0, 0, 0, OR, 20, M=T(s * 0.26, 0.915, 0.10) @ Rx(90)) for s in (-1, 1)]


def gants_or():
    """Les gants d'or, sur leur coussin. On ne boxe pas avec : on les regarde."""
    ms = [La([(0, 0), (0.30, 0), (0.30, 0.05), (0.20, 0.11), (0.17, 0.52), (0.24, 0.60), (0.28, 0.64), (0, 0.64)], 0, 0, 0, 2, None, 26), Sp(0.30, 0.075, 0.30, 0, 0.68, 0, 1, None, 26, 10)] if "La" in globals() else []
    g = lambda s: [Sp(0.112, 0.125, 0.105, 0, 0.145, 0.006, 0, OR, 18, 12), Sp(0.048, 0.076, 0.052, s * 0.088, 0.110, 0.046, 0, OR, 12, 9), Cy(0.068, 0.076, 0.08, 0, 0, 0, 0, WHITE, 16, b=0.012), St(0.040, 0, 0.180, 0.100, 0, H("#FFF1B8"), 0.012, glow=0.4)]
    for s in (-1, 1): ms += [m.transform(T(s * 0.115, 0.735, 0.0) @ Rz(-14 * s) @ S(1.25)) for m in g(-s)]
    return ms


def tapis_manoir(): return D_.tapis_long()
def chandelier_ombre(): return D_.bougies()
def coffre_manoir(): return D_.coffre() + [m.transform(T(0, 0.46, -0.32) @ Rx(-62)) for m in D_.couvercle()]
def portrait_baron():
    """Le Baron, peint par lui-meme, sur un chevalet."""
    ms = [Tu([(s * 0.30, 0, 0.12), (s * 0.05, 1.72, -0.06)], 0.026, 0, BOIS_F, 8) for s in (-1, 1)] + [Tu([(0, 0, -0.42), (0, 1.62, -0.08)], 0.024, 0, BOIS_F, 8), B(0.72, 0.05, 0.10, 0, 0.52, 0.09, 0, BOIS_F, 0.012)]
    t = [m.transform(T(0, -0.62, 0)) for m in D_.pan_portrait()[len(D_.panneau(2.0)):]]
    return ms + [m.transform(T(0, 0.04, 0.075) @ Rx(-6) @ S(0.86)) for m in t]
def armure_peluche(): return mis(D_.armure(), 0.86)
def fontaine_coeurs(): return mis(D_.fontaine(), 0.92)
def trone_baron(): return mis(D_.trone(), 0.74)


V = [["#E0574E", "#FFF6E2", "#4F8FE0"], ["#F2B84B", "#FFF6E2", "#7B6CF0"], ["#6FCBAA", "#FFF6E2", "#FF9DBB"], ["#47407E", "#FFF6E2", "#FFD45E"]]
N = [["#A83A5E", "#CFC6E6", "#E58A3C"], ["#4B3B8C", "#CFC6E6", "#FFD45E"], ["#2F6F6A", "#CFC6E6", "#E58A3C"]]
#  id: (forme, nom, genre, categorie, lieu, couleurs, description, champs en plus)
MEUBLES = {
    "tapis_ring": (tapis_ring, "Tapis de l'arène", "m", "tapis", "dedans", V, "Chacun sa moitié. En cas de dispute pour la télécommande, on sait où aller.", dict(rond=True, plat=True)),
    "sac_frappe": (sac_frappe, "Sac de mousse", "m", "deco", "partout", V, "On le pousse, il revient. On le pousse encore, il revient encore. C'est un ami fidèle.", dict()),
    "gong_salon": (gong_salon, "Petit gong", "m", "deco", "partout", [["#E0574E", "#FFF6E2", "#F2B84B"]], "Pour annoncer le goûter avec toute la solennité qu'il mérite.", dict()),
    "peluche_edredon": (peluche_edredon, "Peluche Édredon", "f", "deco", "partout", V, "L'arbitre, en plus petit et en plus mou. Il siffle si l'on se couche trop tard.", dict(petit=True)),
    "ceinture_champion": (ceinture_champion, "Ceinture des champions", "f", "deco", "partout", V, "Dans sa vitrine. Elle est beaucoup trop grande pour tout le monde, même pour Édredon.", dict()),
    "gants_or": (gants_or, "Gants d'or", "m", "deco", "partout", V, "Pour ceux qui sont tombés assis cent fois, et relevés cent une.", dict(rond=True, rayon=0.34)),
    "tapis_manoir": (tapis_manoir, "Tapis du Baron", "m", "tapis", "dedans", [["#A83A5E", "#CFC6E6", "#F2BE4E"]], "Il y tenait beaucoup. Il l'a dit. Plusieurs fois.", dict(plat=True)),
    "chandelier_ombre": (chandelier_ombre, "Chandelier violet", "m", "lumiere", "partout", N, "Ses flammes sont froides et ne sentent rien. Elles rient tout bas.", dict(rond=True, rayon=0.26, lum=[0, 1.45, 0, 1.1, 4.0, "#d9b0ff"])),
    "coffre_manoir": (coffre_manoir, "Coffre du manoir", "m", "deco", "partout", N, "Vide, d'après Dame Chandelle. Alors qu'est-ce qui brille ?", dict()),
    "portrait_baron": (portrait_baron, "Portrait du Baron", "m", "deco", "partout", N, "Peint par lui-même. Ses yeux suivent le plateau du goûter.", dict()),
    "armure_peluche": (armure_peluche, "Armure en peluche", "f", "deco", "partout", N, "Elle monte la garde, sauf quand elle dort. Elle dort beaucoup.", dict(rond=True, rayon=0.40)),
    "fontaine_coeurs": (fontaine_coeurs, "Fontaine aux cœurs", "f", "deco", "partout", N, "On s'y assoit fatigué, on en repart content. Personne ne sait comment.", dict(rond=True, rayon=0.62)),
    "trone_baron": (trone_baron, "Trône du Baron", "m", "assise", "partout", N, "Il l'a laissé en partant par la cheminée. Le coussin est encore froid.", dict(assise=[[0, 0.05, 0, 0.055]])),
}


def main(only=()):
    modeles = "fiches" not in only; D = os.path.join(ROOT, "data"); meubles = json.load(open(os.path.join(D, "meubles.json"))); F, pose = meubles["objets"], {}
    for k, (fn, nom, gen, cat, lieu, var, desc, ex) in MEUBLES.items():
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="defis")
        if modeles: semer_(k); m = mfinish(fn()); pose[k] = m; d["taille"], d["h"] = measure(m)
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=0, niv=15, recette={}, desc=desc, var=var, exclu=True); d.update(ex); F[k] = d
    if modeles: print("meubles_defis", save_static(os.path.join(ROOT, "assets/models/meubles_defis.glb"), pose))
    J_.ecrire(os.path.join(D, "meubles.json"), meubles); print(len(MEUBLES), "objets a gagner", {k: (F[k]["taille"], F[k]["h"]) for k in MEUBLES})


if __name__ == "__main__":
    main(sys.argv[1:])
