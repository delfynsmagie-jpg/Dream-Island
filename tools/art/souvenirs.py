"""Des souvenirs que l'on ne trouve dans aucune boutique : ceux de l'aeroport, et le tresor de l'Ilot aux Enigmes.

python3 tools/art/souvenirs.py            tout refaire (modeles et fiches)
python3 tools/art/souvenirs.py fiches     noms et textes seulement
Sorties : assets/models/meubles_souvenirs.glb, data/meubles.json
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jardin as J_  # noqa: E402
from jardin import *  # noqa: E402,F403
from jardin import B, Cy, Sp, Tu, Ex, St, La, H, mfinish, measure, semer_, PI, ROOT, WHITE, GOLD  # noqa: E402
from meshlib import T, S, Rx, Ry, Rz, save_static  # noqa: E402
import aeroport as A_  # noqa: E402

BOIS = H("#B9835A"); BOIS_F = H("#8A5B3E"); NUIT_ = H("#3A3468"); LAITON = H("#E9B44C")


def pied(r=0.20, h=0.06): return [La([(0, 0), (r, 0), (r * 1.02, h * 0.4), (r * 0.82, h), (0, h)], 0, 0, 0, 0, BOIS_F, 26), La([(r * 0.70, h), (r * 0.72, h + 0.012), (0, h + 0.012)], 0, 0, 0, 0, LAITON, 24)]


def maquette_avion():
    """Le biplan de la mare, en petit, pique sur sa tige."""
    ms = pied() + [Tu([(0, 0.06, 0), (0.02, 0.22, -0.02), (0, 0.36, 0)], 0.014, 0, LAITON, 8)]
    for m in A_.avion() + [x.transform(T(0, 0.92, 1.25)) for x in A_.helice()]: m.transform(T(0, 0.28, 0) @ Rz(12) @ Rx(-10) @ S(0.205)); ms.append(m)
    return ms


def helice_bonheur():
    """L'helice du nid : debout sur son socle, avec trois petits oeufs dans un creux de paille."""
    ms = pied(0.24, 0.07) + [Cy(0.030, 0.034, 0.52, 0, 0.07, -0.03, 0, BOIS_F, 12)]
    for m in A_.helice(): m.transform(T(0, 0.62, 0.03) @ Rz(24) @ S(0.60)); ms.append(m)
    ms += [La([(0, 0), (0.09, 0.0), (0.115, 0.045), (0.085, 0.05), (0.06, 0.02), (0, 0.018)], 0.10, 0.082, 0.10, 0, H("#D9B25E"), 18)] + [Sp(0.026, 0.033, 0.026, 0.10 + np.sin(a) * 0.030, 0.125, 0.10 + np.cos(a) * 0.030, 0, H(c), 10, 8) for a, c in ((0.3, "#BFE3F2"), (2.4, "#D5EEF6"), (4.5, "#AFD8EC"))]
    return ms


def globe_ciel():
    """Un globe de verre : dedans, tous les nuages que Nuagine a connus."""
    ms = pied(0.21, 0.07) + [Tu([(np.cos(a) * 0.245, 0.36 + np.sin(a) * 0.245, 0) for a in np.linspace(-2.0, 2.0, 25)], 0.015, 0, LAITON, 7), Cy(0.018, 0.022, 0.09, 0, 0.07, 0, 0, LAITON, 10), Sp(0.205, 0.205, 0.205, 0, 0.36, 0, 1, None, 26, 18, glow=0.25)]
    for a, y, r in ((0.2, 0.08, 0.050), (1.5, -0.03, 0.062), (2.7, 0.11, 0.044), (3.9, 0.01, 0.058), (5.2, -0.09, 0.048)):
        for d, k in ((0, 1.0), (0.24, 0.72), (-0.24, 0.76)): c = np.sqrt(max(0.205 ** 2 - y ** 2, 0)); ms.append(Sp(r * k, r * k * 0.72, r * k * 0.5, np.sin(a + d) * c, 0.36 + y - 0.006 * (k < 1), np.cos(a + d) * c, 0, WHITE, 10, 7, glow=0.35))
    return ms + [St(0.030, 0, 0.595, 0, 0, LAITON, 0.012), Sp(0.018, 0.018, 0.018, 0, 0.575, 0, 0, LAITON, 8, 6)]


def chouette_or():
    """La Chouette d'Or, le tresor de l'Ilot aux Enigmes : elle a toutes les reponses, et elle ne dit rien."""
    or_, or2 = H("#F3BE45"), H("#FFE08A"); ms = [La([(0, 0), (0.25, 0), (0.255, 0.03), (0.215, 0.05), (0.205, 0.17), (0.235, 0.19), (0.235, 0.215), (0, 0.215)], 0, 0, 0, 1, None, 30)]
    ms += [St(0.055, 0, 0.11, 0.212, 0, or2, 0.012)]
    ms += [La([(0, 0), (0.13, 0.01), (0.185, 0.10), (0.195, 0.22), (0.17, 0.34), (0.155, 0.42), (0.175, 0.52), (0.15, 0.62), (0.08, 0.67), (0, 0.68)], 0, 0.215, 0, 0, or_, 28, rx=1.0, rz=0.90)]
    for s in (-1, 1):
        ms += [Sp(0.055, 0.17, 0.115, s * 0.175, 0.215 + 0.21, -0.01, 0, H("#E3A52F"), 14, 10), Ex([(-0.045, 0), (0.045, 0), (0.015 * s, 0.125)], 0.05, s * 0.095, 0.215 + 0.63, -0.02, 0, or_, 0.012)]
        ms += [La([(0, 0), (0.072, 0), (0.078, 0.014), (0.060, 0.026), (0, 0.020)], 0, 0, 0, 0, or2, 20, M=T(s * 0.072, 0.215 + 0.535, 0.125) @ Ry(s * 12) @ Rx(84)), Sp(0.034, 0.034, 0.016, s * 0.074, 0.215 + 0.538, 0.150, 0, NUIT_, 14, 10), Sp(0.011, 0.011, 0.006, s * 0.066, 0.215 + 0.552, 0.166, 0, WHITE, 8, 6, glow=0.8)]
        ms += [Sp(0.040, 0.020, 0.055, s * 0.065, 0.215 + 0.018, 0.135, 0, H("#E3A52F"), 10, 7)]
    ms += [Ex([(-0.022, 0), (0.022, 0), (0, -0.055)], 0.030, 0, 0.215 + 0.520, 0.165, 0, H("#E3A52F"), 0.008)]
    for r in range(3):
        for k in range(4 - r % 2): x = (k - (3 - r % 2) / 2) * 0.062; ms.append(La([(0, 0), (0.030, 0), (0, 0.010)], 0, 0, 0, 0, or2, 12, M=T(x, 0.215 + 0.33 - 0.065 * r, 0.166 + 0.008 * r - abs(x) * 0.28) @ Rx(88)))
    return ms


SOCLES = [["#5B4A9A", "#FFF6E2", "#F6C64B"], ["#B9485B", "#FFF6E2", "#F6C64B"], ["#3E8E7E", "#FFF6E2", "#F6C64B"]]
#  id: (forme, nom, genre, categorie, lieu, couleurs, description, champs en plus)
MEUBLES = {
    "maquette_avion": (maquette_avion, "Maquette d'avion", "f", "deco", "partout", [["#F0705E", "#FFF6E6", "#FFC94D"], ["#5B9BE0", "#FFF6E6", "#FF9F7A"], ["#6CC29A", "#FFF6E6", "#F7A5C4"]], "Le premier avion du Commandant Altaïr, celui de la mare. Il en garde une odeur de nénuphar.", dict(rond=True, rayon=0.24)),
    "helice_bonheur": (helice_bonheur, "Hélice porte-bonheur", "f", "deco", "partout", [["#F0705E", "#FFF6E6", "#FFC94D"], ["#5B9BE0", "#FFF6E6", "#E9803A"]], "Une hirondelle y a fait son nid. Boulonne l'a polie, et a gardé la paille.", dict(rond=True, rayon=0.26)),
    "globe_ciel": (globe_ciel, "Globe du ciel", "m", "deco", "partout", [["#6FB4EE", "#FFFFFF", "#FFE08A"], ["#8F8CF0", "#FFFFFF", "#FFE08A"], ["#F2A0C0", "#FFFFFF", "#FFE08A"]], "Tous les nuages que Nuagine a connus. Le tien est tout en haut.", dict(rond=True, rayon=0.25)),
    "chouette_or": (chouette_or, "Chouette d'Or", "f", "deco", "partout", SOCLES, "Le trésor de l'Îlot aux Énigmes. Elle a toutes les réponses, et elle ne dit rien.", dict(rond=True, rayon=0.27)),
}


def main(only=()):
    modeles = "fiches" not in only; D = os.path.join(ROOT, "data"); meubles = json.load(open(os.path.join(D, "meubles.json"))); F, pose = meubles["objets"], {}
    for k, (fn, nom, gen, cat, lieu, var, desc, ex) in MEUBLES.items():
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="souvenirs")
        if modeles: semer_(k); m = mfinish(fn()); pose[k] = m; d["taille"], d["h"] = measure(m)
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=0, niv=15, recette={}, desc=desc, var=var, exclu=True); d.update(ex); F[k] = d
    if modeles: print("meubles_souvenirs", save_static(os.path.join(ROOT, "assets/models/meubles_souvenirs.glb"), pose))
    J_.ecrire(os.path.join(D, "meubles.json"), meubles); print(len(MEUBLES), "souvenirs", {k: (F[k]["taille"], F[k]["h"]) for k in MEUBLES})


if __name__ == "__main__":
    main(sys.argv[1:])
