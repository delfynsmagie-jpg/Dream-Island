"""Les chapeaux que l'on gagne dans les maisons de jeux : la toque, la visiere de golf, la casquette de detective et le casque de chantier.

python3 tools/art/maisons_habits.py     -> assets/models/avatar_maisons.glb, et toutes les tenues des maisons dans data/wardrobe.json
"""
import json
import os

import numpy as np

from meshlib import *  # noqa: F401,F403
from avatar import *  # noqa: F401,F403
import avatar as A
from chapeaux import lathe, ring_at, star_on

OUT = A.OUT; sin, cos, PI = np.sin, np.cos, np.pi
DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "wardrobe.json")


def toque():
    ms = [lathe([(0.001, 1.075), (0.19, 1.075), (0.205, 1.060), (0.206, 0.975), (0.212, 0.950), (0.216, 0.944)], 36), ring_at(0.213, 0.968, 0.006, 0.014, TRIM)]
    for k, a in enumerate(np.linspace(0, 2 * PI, 9)[:-1]): ms.append(ellipsoid((0.098, 0.092 + 0.008 * (k % 2), 0.094), (sin(a) * 0.140, 1.130, cos(a) * 0.134 - 0.004), 16, 11, "cloth", MAIN))
    for a in np.linspace(0, 2 * PI, 25)[:-1]: ms.append(sweep(np.array([(sin(a) * 0.209, 0.992, cos(a) * 0.201 - 0.004), (sin(a) * 0.209, 1.070, cos(a) * 0.201 - 0.004)]), 0.0035, 4, "cloth", LIGHT))
    return ms + [ellipsoid((0.165, 0.085, 0.158), (0, 1.170, -0.004), 22, 12, "cloth", MAIN), star_on(0.0, 1.022, 0.203, 0.026, 0, TRIM)]


def _visiere(a0, a1, r0, r1, y0, y1, col=MAIN, n=19, tour=0.0, ep=0.010):
    """Une visiere en croissant, de l'angle a0 a l'angle a1 (0 : devant)."""
    V, F_ = [], []
    for s, dy in ((0, 0.0), (1, -ep)):
        for a in np.linspace(a0, a1, n):
            t = (a - a0) / (a1 - a0); w = np.sin(PI * t) ** 0.55
            for q in np.linspace(0, 1, 4): r = r0 + (r1 - r0) * q * w; y = y0 + (y1 - y0) * (q * w) ** 1.5 + dy; V.append((sin(a + tour) * r, y, cos(a + tour) * r * 0.96 - 0.004))
    for s in range(2):
        for i in range(n - 1):
            for j in range(3): b = s * n * 4 + i * 4 + j; f = [(b, b + 1, b + 5), (b, b + 5, b + 4)]; F_ += f if s == 1 else [t[::-1] for t in f]
    for i in range(n - 1): a, b = i * 4 + 3, n * 4 + i * 4 + 3; F_ += [(a, b, b + 4), (a, b + 4, a + 4)]
    m = Mesh(np.array(V), np.array(F_), mat="cloth"); m.recompute_normals(); m.c[:, :3] = col
    if m.n[1, 1] < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    return m


def visiere_golf():
    ms = [lathe([(0.214, 0.945), (0.221, 0.950), (0.222, 1.006), (0.215, 1.012), (0.207, 1.006), (0.207, 0.950), (0.214, 0.945)], 40), ring_at(0.222, 0.978, 0.003, 0.010, TRIM), _visiere(-1.05, 1.05, 0.216, 0.345, 0.972, 0.944, TRIM)]
    return ms + [ellipsoid((0.030, 0.030, 0.012), (0, 0.985, 0.212), 14, 10, "cloth", LIGHT), sweep(np.array([(0.020, 0.975, 0.222), (0.020, 1.030, 0.224)]), 0.0035, 5, "cloth", LIGHT)]


def detective():
    """Deux visieres, devant et derriere, et les oreillettes nouees sur le dessus."""
    ms = [lathe([(0.001, 1.128), (0.07, 1.122), (0.135, 1.095), (0.185, 1.045), (0.209, 0.990), (0.214, 0.955), (0.212, 0.945)], 38), ring_at(0.215, 0.962, 0.005, 0.015, TRIM), _visiere(-0.85, 0.85, 0.210, 0.318, 0.960, 0.930, MAIN), _visiere(-0.85, 0.85, 0.210, 0.305, 0.960, 0.930, MAIN, tour=PI)]
    for s in (-1, 1):
        P = np.array([(s * 0.212, 0.968, 0.0), (s * 0.200, 1.040, 0.0), (s * 0.140, 1.108, 0.0), (s * 0.040, 1.142, 0.0)]); ms.append(sweep(P, np.array([0.050, 0.052, 0.044, 0.018]), 9, "cloth", MAIN)); ms.append(ellipsoid((0.030, 0.016, 0.022), (s * 0.030, 1.150, 0.0), 12, 8, "cloth", TRIM))
    for q in (0.0, PI / 2): ms.append(sweep(np.array([(sin(q) * sin(t) * 0.216, 0.950 + 0.181 * cos(t) ** 0.9 if cos(t) > 0 else 0.950, cos(q) * sin(t) * 0.208 - 0.004) for t in np.linspace(-PI / 2, PI / 2, 21)]), 0.0035, 4, "cloth", TRIM))
    return ms + [ellipsoid((0.016, 0.016, 0.016), (0, 1.152, 0), 10, 8, "cloth", TRIM)]


def casque():
    ms = [lathe([(0.001, 1.160), (0.09, 1.150), (0.165, 1.105), (0.208, 1.035), (0.222, 0.965), (0.222, 0.950), (0.214, 0.948)], 40), lathe([(0.218, 0.955), (0.246, 0.950), (0.252, 0.958), (0.246, 0.968), (0.220, 0.972)], 40), _visiere(-0.95, 0.95, 0.222, 0.312, 0.960, 0.944, MAIN)]
    for x in (-0.062, 0.0, 0.062): ms.append(sweep(np.array([(x * (0.55 + 0.45 * sin(t)), 0.960 + (0.203 - abs(x) * 0.35) * sin(t) ** 0.9, cos(t) * 0.212 - 0.004) for t in np.linspace(0.16, PI - 0.16, 19)]), 0.014 if x == 0 else 0.010, 6, "cloth", MAIN))
    return ms + [star_on(0.0, 1.030, 0.214, 0.034, 0, TRIM), ring_at(0.223, 0.982, 0.002, 0.005, LIGHT)]


RIGIDES = {"hat_toque": toque, "hat_visiere": visiere_golf, "hat_detective": detective, "hat_chantier": casque}
C = lambda a, b, c="#FFFFFF", **k: dict(a=a, b=b, c=c, **k)
OU = "Belle-Étoile, maisons de jeux"
TENUES = [
    dict(id="chemise_bowling", slot="top", name="Chemise de bowling", cat="Sport", mesh="top_chemise", scale=7.0, colors=[C("#F0705E", "#FFF6E0", "#FFD35C", p="rayures", pc="#FFF6E0"), C("#5B6FE0", "#FFF6E0", "#FFD35C", p="rayures", pc="#8C9CF2"), C("#4FA38B", "#FFF6E0", "#F0705E", p="losanges", pc="#7CC7B6")], desc="Ton nom est brodé dans le dos. Enfin, celui de Rigole. Il partage."),
    dict(id="bonnet_flocon", slot="hat", name="Bonnet de la boule à neige", cat="Hiver", mesh="hat_bonnet", scale=12.0, plane=[0, 1, 0, 0.325], colors=[C("#5FA9E0", "#FFFFFF", p="etoiles", pc="#FFFFFF"), C("#F0705E", "#FFFFFF", p="etoiles", pc="#FFFFFF"), C("#8F7EE6", "#FFFFFF", p="etoiles", pc="#FFE9A8")], desc="Il y neige un tout petit peu, à l'intérieur. C'est normal."),
    dict(id="lunettes_disco", slot="glasses", name="Lunettes disco", cat="Fantaisie", mesh="acc_lunettes_etoiles", scale=9.0, magie=[4, "#ffffff", "#ffffff", 1.0], colors=[C("#FF7FB0", "#7BE0F5", "#FFE08A"), C("#FFD35C", "#FF7FB0", "#FFFFFF"), C("#8F7EE6", "#7FF0B8", "#FFFFFF")], desc="Deux étoiles devant les yeux. On ne voit rien, mais on danse très bien."),
    dict(id="toque_chef", slot="hat", name="Toque de chef", cat="Métier", mesh="hat_toque", scale=7.0, plane=[0, 1, 0, 0.318], colors=[C("#FFFFFF", "#E8664F", "#E3E6F2"), C("#FFF6E2", "#4FA38B", "#F0E2C8"), C("#FFE3EC", "#D9468A", "#F7C9DA")], desc="Plus elle est haute, plus la soupe est bonne. Personne n'a jamais vérifié."),
    dict(id="echarpe_patineur", slot="neck", name="Écharpe de patineur", cat="Hiver", mesh="acc_echarpe", scale=10.0, colors=[C("#4FA8E0", "#FFFFFF", "#F0705E", p="rayures", pc="#FFFFFF"), C("#F0705E", "#FFFFFF", "#4FA8E0", p="rayures", pc="#FFFFFF"), C("#6CC9AD", "#FFFFFF", "#8F7EE6", p="rayures", pc="#FFFFFF")], desc="Elle flotte derrière, même quand on est déjà tombé."),
    dict(id="noeud_maestro", slot="neck", name="Nœud du Maestro", cat="Élégant", mesh="acc_papillon", scale=16.0, colors=[C("#F2BE4E", "#C9485B"), C("#C9485B", "#F2BE4E"), C("#3A2F5E", "#F2BE4E")], desc="Il se redresse tout seul quand la musique s'arrête."),
    dict(id="visiere_golf", slot="hat", name="Visière de golf", cat="Sport", mesh="hat_visiere", scale=7.0, colors=[C("#FFFFFF", "#63B060", "#FFFFFF"), C("#FFF6E2", "#F0705E", "#FFFFFF"), C("#4FA8E0", "#FFFFFF", "#FFE08A")], desc="Pour suivre la balle des yeux. Et surtout, l'endroit où elle n'est pas."),
    dict(id="echarpe_gala", slot="neck", name="Écharpe de gala", cat="Élégant", mesh="acc_echarpe", scale=10.0, magie=[4, "#ffe9a8", "#ff9ec8", 0.8], colors=[C("#D9468A", "#F2B84B", "#FFFFFF"), C("#6B3FA0", "#FFE08A", "#FFFFFF"), C("#FFF4F6", "#D9468A", "#FFE08A")], desc="Celle que l'on porte sur la plus haute marche. Elle gratte un peu, mais on ne le dit pas."),
    dict(id="chapeau_detective", slot="hat", name="Casquette de détective", cat="Métier", mesh="hat_detective", scale=7.0, plane=[0, 1, 0, 0.318], colors=[C("#A98058", "#6E4630", "#F6EAD6", p="carreaux", pc="#8A6443"), C("#6F7FA0", "#3A4466", "#FFFFFF", p="carreaux", pc="#55648A"), C("#8FA070", "#4F5E38", "#FFFFFF", p="carreaux", pc="#73855A")], desc="Une visière devant, une derrière. On ne sait jamais d'où viendra l'indice."),
    dict(id="cape_mystere", slot="bag", name="Cape de la Chambre Close", cat="Fantaisie", mesh="dos_cape_etoiles", scale=7.0, colors=[C("#4B3B8C", "#E9A23C", "#FFE9A8"), C("#2F4F6E", "#9EEAFF", "#FFFFFF"), C("#6E2F4E", "#FFB0C4", "#FFFFFF")], desc="Elle a vingt poches secrètes. Dix-neuf sont vides, et l'autre aussi."),
    dict(id="beret_cafe", slot="hat", name="Béret du café", cat="Quotidien", mesh="hat_beret", scale=7.0, plane=[0, 0.995, 0.02, 0.335], colors=[C("#4FA38B", "#2F6F5E", p="carreaux", pc="#62B69E"), C("#C97B4E", "#8A4E2E", p="carreaux", pc="#DA9468"), C("#F6E3C8", "#C97B4E", p="carreaux", pc="#FFF4E0")], desc="Il sent le chocolat chaud. C'est voulu."),
    dict(id="casque_chantier", slot="hat", name="Casque de chantier", cat="Métier", mesh="hat_chantier", scale=7.0, plane=[0, 1, 0, 0.318], colors=[C("#FFC23D", "#FFFFFF", "#F08A3C"), C("#F0705E", "#FFFFFF", "#FFE08A"), C("#FFFFFF", "#4F8FE0", "#F0705E"), C("#FF9EC8", "#FFFFFF", "#FFE08A")], desc="Obligatoire sur le chantier. Très à la mode partout ailleurs."),
]


def main():
    g = GLB(); stats = {}; off = -np.array([0, 0.625, 0])
    for k, fn in RIGIDES.items():
        ms = join(fn())
        for m in ms: m.translate(*off)
        stats[k] = sum(m.tris() for m in ms); g.node(k, g.mesh(k, ms))
    g.save(os.path.join(OUT, "avatar_maisons.glb")); print(stats)
    w = json.load(open(DATA)); ids = {t["id"] for t in TENUES}; w["items"] = [i for i in w["items"] if i["id"] not in ids] + [{**t, "verrou": OU, "maison": True} for t in TENUES]
    brut = open(DATA).read(); json.dump(w, open(DATA, "w"), ensure_ascii=False, indent=1 if "\n " in brut[:200] else None, separators=None if "\n " in brut[:200] else (",", ":")); print(len(TENUES), "tenues")


if __name__ == "__main__":
    main()
