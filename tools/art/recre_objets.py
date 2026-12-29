"""Ce que l'on gagne a la recre : fanions a planter, cabane en carton, sifflet d'or et tapis de peinture. Rien ne s'achete.

python3 tools/art/recre_objets.py            tout refaire (modeles et fiches)
python3 tools/art/recre_objets.py fiches     noms et textes seulement
Sorties : assets/models/meubles_recre.glb, data/meubles.json
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jardin as J_  # noqa: E402
from jardin import *  # noqa: E402,F403
from jardin import B, Cy, Sp, Tu, Ex, St, H, mfinish, measure, semer_, cos, sin, PI, ROOT, WHITE, GOLD  # noqa: E402
from meshlib import T, S, Rx, Ry, Rz, save_static  # noqa: E402
import recre as R_  # noqa: E402

FER = H("#4A4470"); KRAFT = H("#DDAE78"); KRAFT_C = H("#EFCB9C"); KRAFT_F = H("#B98552"); BOIS = H("#C98F5C"); CORAIL_ = H("#FF8D78"); CIEL_ = H("#7DB8F2"); MENTHE_ = H("#6FCBAA")


def socle(): return [Cy(0.21, 0.19, 0.055, 0, 0, 0, 2, None, 30, b=0.012), Cy(0.075, 0.060, 0.05, 0, 0.050, 0, 2, None, 18)]
def plante(ms): return [m.transform(T(0, 0.055, 0) @ S(0.92)) for m in ms]
def fanion_soleils(): return socle() + plante(R_.fanion_soleil())
def fanion_lunes(): return socle() + plante(R_.fanion_lune())


def cabane_carton():
    """Une vraie cabane faite de cartons : une porte, une fenetre, un toit de travers et un drapeau. On s'y cache dehors comme dedans."""
    w, h, p = 1.30, 0.98, 1.10; ms = []; d = p / 2
    mur = lambda pts, z, c=KRAFT, r=0.0, x=0.0: Ex(pts, 0.030, 0, 0, 0, 0, c, 0.004, M=T(x, 0, z) @ Ry(r))
    # devant : deux pans, un linteau, un pignon ; la porte reste ouverte
    for a, b in ((-w / 2, -0.22), (0.22, w / 2)): ms.append(mur([(a, 0), (b, 0), (b, h), (a, h)], d))
    ms += [mur([(-0.22, 0.74), (0.22, 0.74), (0.22, h), (-0.22, h)], d), mur([(-w / 2, h), (w / 2, h), (0, h + 0.44)], d), mur([(-w / 2, 0), (w / 2, 0), (w / 2, h), (0, h + 0.44), (-w / 2, h)], -d, KRAFT_F)]
    ms.append(Ex([(0, 0), (0.42, 0), (0.42, 0.73), (0, 0.73)], 0.022, 0, 0, 0, 0, KRAFT_C, 0.004, M=T(0.22, 0.004, d + 0.004) @ Ry(-118) @ T(0, 0, 0)))
    for s in (1, -1): ms.append(mur([(-d, 0), (d, 0), (d, h), (-d, h)], 0, KRAFT if s > 0 else KRAFT_C, 90, s * w / 2))
    # la fenetre du cote droit, ses croisillons et un rideau
    ms += [B(0.030, 0.36, 0.36, w / 2 + 0.008, 0.42, 0.02, 0, H("#5B4A78"), 0.004)] + [B(0.040, 0.36, 0.028, w / 2 + 0.010, 0.42, 0.02, 0, KRAFT_C, 0.003), B(0.040, 0.028, 0.36, w / 2 + 0.010, 0.586, 0.02, 0, KRAFT_C, 0.003)]
    # le toit : deux grands rabats qui debordent
    L = np.hypot(w / 2, 0.44) + 0.16; a = np.degrees(np.arctan2(0.44, w / 2))
    for s in (1, -1): ms.append(B(L, 0.030, p + 0.26, 0, 0, 0, 0, KRAFT_C if s > 0 else KRAFT, 0.006, M=T(0, h + 0.462, 0) @ Rz(-s * a) @ T(s * (L / 2 - 0.02), 0, 0)))
    ms += [B(0.13, 0.036, p + 0.27, 0, 0, 0, 0, H("#F4E3C8"), 0.004, M=T(0, h + 0.452, 0)), B(0.12, h * 0.98, 0.036, -w / 2 + 0.20, 0.004, d + 0.004, 0, H("#F4E3C8"), 0.003)]
    # ce que les enfants ont dessine
    ms += R_.soleil(0.13, T(-0.43, 0.66, d + 0.020), R_.SOLEIL, 0.010) + R_.lune(0.12, T(0.42, 0.64, d + 0.020), R_.LUNE, 0.010) + [St(0.065, 0, h + 0.18, d + 0.020, 0, CORAIL_, 0.010)]
    for k, c in enumerate((CORAIL_, CIEL_, MENTHE_)): ms.append(Tu([(-0.58 + 0.13 * k, 0.12, d + 0.018), (-0.53 + 0.13 * k, 0.26 + 0.03 * k, d + 0.018), (-0.48 + 0.13 * k, 0.12, d + 0.018)], 0.012, 0, c, 6, n=8))
    # le drapeau
    ms += [Cy(0.014, 0.012, 0.52, -0.02, h + 0.44, -0.30, 0, BOIS, 9), Ex([(0, 0), (0.30, 0.09), (0, 0.19)], 0.012, -0.012, h + 0.74, -0.30, 1, None, bevel=0.003), Sp(0.020, 0.020, 0.020, -0.02, h + 0.97, -0.30, 0, GOLD, 10, 7)]
    return ms


def sifflet_or():
    """Le sifflet d'or de l'arbitre, sur son coussin."""
    ms = [B(0.40, 0.050, 0.34, 0, 0, 0, 2, None, 0.018), Sp(0.180, 0.060, 0.150, 0, 0.085, 0, 1, None, 26, 14)] + [Sp(0.022, 0.022, 0.022, x, 0.078, z, 3, None, 10, 7) for x in (-0.155, 0.155) for z in (-0.12, 0.12)]
    M = T(-0.025, 0.178, 0.0) @ Rz(7)
    ms += [m.transform(M) for m in (Cy(0.064, 0.064, 0.070, 0, 0, 0, 0, GOLD, 30, M=T(-0.030, 0, 0.035) @ Rx(-90)), B(0.120, 0.044, 0.070, 0.052, 0.016, 0, 0, GOLD, 0.010), B(0.036, 0.030, 0.060, 0.118, 0.023, 0, 0, H("#F6D27A"), 0.008), B(0.030, 0.012, 0.052, 0.034, 0.057, 0, 0, FER, 0.003), Cy(0.026, 0.026, 0.076, 0, 0, 0, 0, H("#D99A2B"), 18, M=T(-0.030, 0, 0.038) @ Rx(-90)))]
    ms += [Tu([(-0.115, 0.182, 0), (-0.165, 0.165, 0.03), (-0.20, 0.10, 0.07), (-0.15, 0.062, 0.125), (0.0, 0.066, 0.158), (0.13, 0.060, 0.14), (0.19, 0.040, 0.10)], 0.0085, 3, None, 7, n=34)]
    return ms


def tache(R, n, g, c, y):
    """Une flaque de peinture : un rond aux bords capricieux, quelques gouttes autour."""
    a = np.linspace(0, 2 * PI, n + 1)[:-1]; f = 1 + 0.16 * np.sin(a * 3 + g.uniform(0, 6)) + 0.10 * np.sin(a * 5 + g.uniform(0, 6)) + 0.06 * np.sin(a * 8 + g.uniform(0, 6))
    return Ex([(cos(t) * R * k, sin(t) * R * k) for t, k in zip(a, f)], 0.006, 0, 0, 0, 0, c, 0.002, M=T(0, y, 0) @ Rx(-90))


def tapis_couleurs():
    """Un tapis rond ou l'on a renverse tous les pots, expres."""
    g = np.random.default_rng(8); ms = [Cy(1.05, 1.05, 0.020, 0, 0, 0, 2, None, 60, b=0.006)]
    for k, (x, z, R, zone) in enumerate(((-0.38, -0.26, 0.46, 1), (0.40, 0.18, 0.44, 3), (-0.12, 0.52, 0.27, 3), (0.24, -0.58, 0.25, 1), (0.02, 0.02, 0.22, 0))):
        m = tache(R, 44, g, CORAIL_, 0.0205 + 0.0012 * k); m.transform(T(x, 0, z)); ms.append(teinte(m, zone) if zone else m)
    for k in range(16):
        t = g.uniform(0, 2 * PI); r = g.uniform(0.60, 0.95); q = Cy(g.uniform(0.022, 0.050), 0.03, 0.006, cos(t) * r, 0.020, sin(t) * r, 1 + 2 * (k % 2), None, 14, b=0.002); ms.append(q)
    return ms


def teinte(m, zone):
    """Donne a une forme la couleur choisie par le joueur."""
    from meubles import col, z2
    m.c[:, :3] = np.asarray(col(zone, None), float)[:3]; return z2(m, zone, 0.0)


V = [["#FFB52E", "#FFF6E2", "#7B6CF0"], ["#FF8D78", "#FFF6E2", "#6FA8F0"], ["#6FCBAA", "#FFF6E2", "#FF9DBB"], ["#FFD45E", "#47407E", "#5CBF9A"]]
#  id: (forme, nom, genre, categorie, lieu, couleurs, description, champs en plus)
MEUBLES = {
    "fanion_soleils": (fanion_soleils, "Fanion des Soleils", "m", "deco", "partout", [["#FFB52E", "#FFF6E2", "#C98F5C"], ["#FFB52E", "#FFF6E2", "#F4E3C8"]], "Rapporté du camp d'en face, ou presque. Il claque au vent, même quand il n'y en a pas.", dict(rond=True, rayon=0.21)),
    "fanion_lunes": (fanion_lunes, "Fanion des Lunes", "m", "deco", "partout", [["#7B6CF0", "#FFF6E2", "#C98F5C"], ["#7B6CF0", "#FFF6E2", "#F4E3C8"]], "La nuit, on jurerait que son croissant éclaire un peu.", dict(rond=True, rayon=0.21)),
    "cabane_carton": (cabane_carton, "Cabane en carton", "f", "deco", "partout", [["#FF8D78", "#FFF6E2", "#C98F5C"], ["#7DB8F2", "#FFF6E2", "#C98F5C"], ["#6FCBAA", "#FFF6E2", "#C98F5C"]], "Trois cartons, du ruban adhésif et beaucoup d'imagination. Défense d'entrer aux grandes personnes.", dict()),
    "sifflet_or": (sifflet_or, "Sifflet d'or", "m", "deco", "partout", [["#D9506A", "#5B4A78", "#F6C64B"], ["#6F7BE0", "#47407E", "#F6C64B"], ["#4FAF93", "#5C4634", "#F6C64B"]], "On ne l'obtient qu'en gagnant partout. Un seul coup, et toute la ville se met en équipe.", dict(petit=True)),
    "tapis_couleurs": (tapis_couleurs, "Tapis renversé", "m", "tapis", "dedans", V, "Quelqu'un a sauté dans tous les pots. Le tapis, lui, trouve que cela lui va bien.", dict(rond=True, plat=True)),
}


def main(only=()):
    modeles = "fiches" not in only; D = os.path.join(ROOT, "data"); meubles = json.load(open(os.path.join(D, "meubles.json"))); F, pose = meubles["objets"], {}
    for k, (fn, nom, gen, cat, lieu, var, desc, ex) in MEUBLES.items():
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="recre")
        if modeles: semer_(k); m = mfinish(fn()); pose[k] = m; d["taille"], d["h"] = measure(m)
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=0, niv=15, recette={}, desc=desc, var=var, exclu=True); d.update(ex); F[k] = d
    if modeles: print("meubles_recre", save_static(os.path.join(ROOT, "assets/models/meubles_recre.glb"), pose))
    J_.ecrire(os.path.join(D, "meubles.json"), meubles); print(len(MEUBLES), "objets a gagner", {k: (F[k]["taille"], F[k]["h"]) for k in MEUBLES})


if __name__ == "__main__":
    main(sys.argv[1:])
