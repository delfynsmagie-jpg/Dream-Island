"""Objets a dessin : tapis, tableau, drapeau et chevalet. La toile est vide ; le dessin du joueur se pose dessus (champ « dessin »).

python3 tools/art/motifs_objets.py           modeles et fiches
python3 tools/art/motifs_objets.py fiches    noms, prix, recettes et niveaux seulement
Sorties : assets/models/meubles_motifs.glb, data/meubles.json
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jardin as J_  # noqa: E402
from grotte_objets import *  # noqa: E402,F403
from grotte_objets import B, Cy, Sp, Tu, Ex, La, St, H, T, S, Rx, Ry, Rz, WOOD, WOOD_D, WOOD_L, CREAM, GOLD, METAL, STONE, cos, sin, PI, ROOT, measure, mfinish, semer_, save_static, np  # noqa: E402


def coins(w, h, r, n=6):
    """Rectangle aux coins ronds, centre sur l'origine."""
    P = []
    for cx, cy, a0 in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180), (w / 2 - r, -h / 2 + r, 270)): P += [(cx + np.cos(np.radians(a0 + k * 90 / n)) * r, cy + np.sin(np.radians(a0 + k * 90 / n)) * r) for k in range(n + 1)]
    return P


def tapis_motif():
    """Un carre de laine bien epais, borde d'un gros point."""
    ms = [Ex(coins(1.90, 1.90, 0.20), 0.016, 0, 0.0, 0, 1, None, 0.005, Rx(-90)), Ex(coins(1.72, 1.72, 0.10), 0.006, 0, 0.0155, 0, 2, None, 0.002, Rx(-90))]
    for k in range(14):
        u = -0.80 + k * 1.60 / 13
        for x, z in ((u, 0.905), (u, -0.905), (0.905, u), (-0.905, u)): ms.append(Sp(0.022, 0.006, 0.022, x, 0.0165, z, 3, seg=8, rings=4))
    return ms


def tableau_motif():
    """Un cadre de bois arrondi, et une toile tendue dedans."""
    ms = [B(0.76, 0.76, 0.022, 0, -0.38, 0.014, 2, r=0.006)]
    for a in range(4): ms.append(B(0.94, 0.095, 0.060, 0, 0.375, 0.032, 1, r=0.022, seg=3).transform(Rz(a * 90)))
    ms += [Sp(0.038, 0.038, 0.030, x * 0.422, y * 0.422, 0.060, 3, seg=12, rings=8) for x in (-1, 1) for y in (-1, 1)]
    return ms + [St(0.055, 0, 0.475, 0.050, 3, None, 0.016) if False else Sp(0.030, 0.030, 0.024, 0, 0.470, 0.045, 3, seg=10, rings=7)]


def drapeau_motif():
    """Un mat de bois clair, trois pierres au pied, une boule en haut. Le tissu flotte a part."""
    ms = [Cy(0.034, 0.042, 2.86, 0, 0, 0, 0, WOOD_L, 12), Sp(0.070, 0.070, 0.070, 0, 2.90, 0, 3, seg=14, rings=10), La([(0, 0), (0.105, 0), (0.115, 0.03), (0.085, 0.10), (0.05, 0.13), (0, 0.13)], 0, 0, 0, 1, seg=18)]
    ms += [Tu([(0.0, y, 0.0), (0.075, y, 0.0)], 0.012, 3, seg=6, n=3) for y in (1.68, 2.62)] + [La([(0.036, 0), (0.052, 0.006), (0.052, 0.044), (0.036, 0.05)], 0, y, 0, 1, seg=14) for y in (1.655, 2.595)]
    return ms + [pierre(0.13, x, 0.035, z, 830 + i, 2, 0.65, 90) for i, (x, z) in enumerate(((0.15, 0.05), (-0.08, 0.14), (-0.09, -0.13)))]


def chevalet():
    """Trois pieds, une traverse, une toile. Et un pot de pinceaux accroche au cote."""
    ms = [Tu([(s * 0.30, 0.0, 0.16), (s * 0.055, 1.34, -0.06)], 0.021, 0, WOOD, 8, n=3) for s in (-1, 1)] + [Tu([(0, 0.0, -0.34), (0, 1.26, -0.09)], 0.019, 0, WOOD_D, 8, n=3), B(0.66, 0.040, 0.085, 0, 0.500, 0.115, 0, WOOD, r=0.010), B(0.20, 0.046, 0.050, 0, 1.225, -0.005, 0, WOOD, r=0.010)]
    ms.append(B(0.70, 0.70, 0.026, 0, 0, 0, 2, r=0.006).transform(T(0, 0.540, 0.092) @ Rx(-9)))
    ms += [La([(0, 0), (0.044, 0), (0.050, 0.09), (0.042, 0.09), (0.038, 0.012), (0, 0.012)], 0.375, 0.500, 0.105, 1, seg=16), Tu([(0.30, 0.545, 0.105), (0.335, 0.545, 0.105)], 0.008, 0, METAL, 5, n=2)]
    for i, (dx, dz, c) in enumerate(((-0.016, 0.008, "#F2725C"), (0.014, -0.010, "#4F9BE8"), (0.006, 0.018, "#F5B53F"))): ms += [Tu([(0.375, 0.515, 0.105), (0.375 + dx * 2.4, 0.655, 0.105 + dz * 2.4)], 0.0046, 0, WOOD_L, 5, n=2), Sp(0.011, 0.024, 0.011, 0.375 + dx * 2.6, 0.668, 0.105 + dz * 2.6, 0, H(c), 8, 6)]
    return ms


VT = [["#5BA7D9", "#FFF6E4", "#FFE3A0"], ["#E9806E", "#FFF6E4", "#FFE0C8"], ["#6CC9AD", "#FFF6E4", "#FFF0B8"], ["#8F7EE6", "#FBF3FF", "#FFD98A"], ["#F2B24B", "#FFF8EA", "#F9808C"], ["#5E5A78", "#F6F2FA", "#C9C2E6"]]
VB = [["#B98A5E", "#FFF6E4", "#F2C46A"], ["#7A5138", "#FFF6E4", "#E9806E"], ["#F3E9DA", "#FFFDF8", "#8CC4F4"], ["#5E5A78", "#FBF3FF", "#FFD98A"], ["#6CA68A", "#FFF8EA", "#FFE3A0"]]
VD = [["#E9806E", "#B9B0C8", "#FFD166"], ["#5BA7D9", "#B9B0C8", "#FFF3D6"], ["#6CC9AD", "#C4BBAE", "#FFD98A"], ["#8F7EE6", "#B9B0C8", "#FFB9CF"]]
MEUBLES_M = {
    "chevalet": (chevalet, "Chevalet", "m", "deco", "partout", 520, 7, {"bois": 6, "fibre": 3}, VT, "La toile est blanche. C'est le moment le plus impressionnant.", dict(action="dessin", dessin=dict(o=[0, 0.8905, 0.0665], t=[0.64, 0.64], sens="face", inc=-9), boite=[0.30, 0.26])),
    "tapis_motif": (tapis_motif, "Tapis à dessin", "m", "tapis", "partout", 480, 7, {"fibre": 10}, VT, "On marche dessus. L'artiste a donné son accord.", dict(plat=True, action="dessin", dessin=dict(o=[0, 0.0232, 0], t=[1.66, 1.66], sens="sol"))),
    "tableau_motif": (tableau_motif, "Tableau à dessin", "m", "mur", "mur", 360, 7, {"bois": 3, "fibre": 2}, VB, "Même un gribouillis a l'air sérieux, dans un cadre.", dict(action="dessin", dessin=dict(o=[0, 0, 0.0265], t=[0.755, 0.755], sens="face"))),
    "drapeau_motif": (drapeau_motif, "Drapeau à dessin", "m", "deco", "dehors", 640, 8, {"bois": 5, "fibre": 6, "caillou": 3}, VD, "Il dit à tout le monde : ici, c'est chez toi.", dict(rond=True, rayon=0.14, action="dessin", dessin=dict(o=[0.575, 2.15, 0], t=[1.0, 1.0], sens="drapeau"))),
}


def main_(only=()):
    modeles = "fiches" not in only; p = os.path.join(ROOT, "data", "meubles.json"); m_ = json.load(open(p)); F = m_["objets"]; pose = {}
    for k, (fn, nom, gen, cat, lieu, prix, niv, mat, var, desc, ex) in MEUBLES_M.items():
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="motifs")
        if modeles:
            semer_(k); m = mfinish(fn(), wall=True) if lieu == "mur" else mfinish(fn()); pose[k] = m; d["taille"], d["h"] = measure(m)
            if k == "drapeau_motif": d["taille"] = [0.36, 0.36]            # le tissu flotte au-dessus des tetes : seul le pied compte
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=prix, niv=niv, recette=mat, desc=desc, var=var); d.update(ex); F[k] = d
    if modeles: print(save_static(os.path.join(ROOT, "assets/models/meubles_motifs.glb"), pose))
    J_.ecrire(p, m_); print({k: (F[k]["taille"], F[k]["h"]) for k in MEUBLES_M})


if __name__ == "__main__": main_(sys.argv[1:])
