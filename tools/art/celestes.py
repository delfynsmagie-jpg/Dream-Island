"""Ceux d'en haut : Celestine, brebis qui tient les Etoffes du Ciel, et quatre etres rares, une licorne, une panthere des etoiles,
un phenix et un dragon des nuees. Meme atelier que citadins.py, avec de nouvelles pieces : corne torsadee, longue criniere,
laine bouclee, huppe et traine de feu, moustaches de dragon.

Usage : python tools/art/celestes.py [noms]
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import animaux as an  # noqa: E402
import citadins as ci  # noqa: E402
import villageois as vi  # noqa: E402
from animaux import *  # noqa: E402,F403
from citadins import QUEUE_FINE, OS_FINE, PIECES  # noqa: E402
from meshlib import *  # noqa: E402,F403
from villageois import solid  # noqa: E402

PI = np.pi

CELESTES = {
    "celestine": dict(                                                        # brebis
        dos="#FFF3EC", sombre="#8E6F86", creme="#FFF9F4", r=(0.206, 0.186, 0.188), joues3d=(0.104, 0.772, 0.046, 0.100, 0.082, 0.096), museau=(0, 0.768, 0.178, 0.058, 0.044, 0.056, 0.045), nez=(0, 0.796, 0.2340, 0.0170, 0.0110, 0.0110), nez_couleur="#C98AA6", rond=1.10, boucles="#FFFFFF", gants=0.070, chaussettes=0.110, pompon=0.046,
        oreille=dict(genre="longue", base=(0.176, 0.902, 0.004), pointe=(0.316, 0.838, 0.030), large=0.050, plat=2.0, dedans="#F7BFD2"), ciel=["#FFFFFF", "#FFE0EC", "#D9C6FA", "#A9C8FF"],
        masque=[("e", 0, 0.800, 0.150, 0.140, 0, "#FFE9E2", False, 0.8)],
        visage=dict(iris="#7A6AD8", cil="#5a3f5a", sourcil="#A98AA6", bouche="#9a5a72", joue="#ff9ab8", cils=3, oeil_taille=[0.0370, 0.0480], paupiere=0.88, sourire=1.2, sourcils=[0.018, 0.005, 0.006, -0.04], joues=0.70), echelle=1.02, voix=(1.28, 0.18), chapeau="", tenue="robe+foulard"),
    "aurore": dict(                                                           # licorne
        dos="#FFFDFC", sombre="#E9C6DC", creme="#FFFFFF", r=(0.202, 0.190, 0.186), joues3d=(0.100, 0.772, 0.046, 0.096, 0.082, 0.096), museau=(0, 0.766, 0.182, 0.066, 0.050, 0.062, 0.045), nez=None, naseaux="#F9DCE6", torsade="#FFD36B", voile=True, gants=0.060, chaussettes=0.095,
        oreille=dict(genre="pointue", base=(0.128, 0.978, -0.020), pointe=(0.176, 1.112, -0.030), large=0.050, dedans="#FFC9DC"), queue=dict(pts=[(0, 0.360, -0.085), (0.0, 0.350, -0.190), (0.020, 0.250, -0.270), (0.040, 0.140, -0.270), (0.050, 0.070, -0.220)], r=[0.034, 0.052, 0.060, 0.050, 0.014], tris=1000), os_queue=[(0, 0.360, -0.085), (0.0, 0.330, -0.180), (0.018, 0.240, -0.250), (0.036, 0.150, -0.260)], queue_ciel=True, ciel=["#FFB7D9", "#FFD9A8", "#B8F0E0", "#B9B2FF"],
        masque=[("e", 0.120, 0.800, 0.044, 0.026, 0, "#FFD3E4", True, 0.5), ("e", 0, 0.930, 0.020, 0.028, 0, "#FFF0C8", False, 0.6)],
        visage=dict(iris="#C868C8", cil="#6a3f6e", sourcil="#E0A8CC", bouche="#b0607e", joue="#ffa8c8", cils=3, oeil_taille=[0.0390, 0.0510], paupiere=0.92, bouche_pos=[0, 0.092, 0.034], sourire=1.1, sourcils=[0.018, 0.005, 0.006, 0.02], joues=0.66), echelle=1.06, voix=(1.30, 0.14), chapeau="", tenue="foulard"),
    "lyra": dict(                                                             # panthere des etoiles
        dos="#3E4478", sombre="#22264E", creme="#8F96D2", r=(0.212, 0.186, 0.190), joues3d=(0.108, 0.772, 0.044, 0.102, 0.082, 0.098), museau=(0, 0.772, 0.172, 0.062, 0.043, 0.050, 0.045), nez=(0, 0.798, 0.2190, 0.0185, 0.0125, 0.0120), nez_couleur="#E89AC8", gants=0.10, chaussettes=0.060, ventre=0.0, etoiles_dos=True,
        meches=[((0.172, 0.782, 0.004), (0.228, 0.770, -0.006), (0.270, 0.748, -0.022), 0.034)], oreille=dict(genre="ronde", base=(0.144, 0.985, -0.014), pointe=(0.202, 1.080, -0.022), large=0.058, dedans="#C79AF0", bout=0.75),
        queue=dict(pts=[(0, 0.350, -0.075), (0.0, 0.250, -0.200), (0.050, 0.290, -0.350), (0.110, 0.470, -0.390), (0.070, 0.650, -0.330)], r=[0.030, 0.034, 0.035, 0.036, 0.044], tris=1000), os_queue=[(0, 0.350, -0.080), (0.008, 0.270, -0.210), (0.052, 0.310, -0.335), (0.098, 0.460, -0.370)], ciel=["#FFF6C8", "#9AD8FF", "#8E7BFF", "#2A2C66"],
        masque=[("e", 0.046, 0.752, 0.070, 0.052, 0, "#8F96D2", True), ("e", 0.098, 0.950, 0.030, 0.016, 14, "#A9B0EA", True)] + [("e", x, y, r_, r_, 0, "#FFF3C0", False) for x, y, r_ in ((-0.115, 0.985, 0.0070), (-0.045, 1.012, 0.0095), (0.020, 0.985, 0.0070), (0.080, 1.010, 0.0085), (0.135, 0.965, 0.0065), (-0.175, 0.905, 0.0060), (0.182, 0.890, 0.0070), (0.0, 0.945, 0.0055))],
        visage=dict(iris="#FFD25A", cil="#14163a", sourcil="#A9B0EA", bouche="#e89ac8", joue="#c98af0", cils=2, oeil_incline=0.14, oeil_taille=[0.0370, 0.0480], paupiere=0.82, sourire=0.9, sourcils=[0.020, 0.005, 0.007, 0.10], joues=0.60), echelle=1.05, voix=(0.86, 0.12), chapeau="", tenue="foulard"),
    "cendre": dict(                                                           # phenix
        dos="#F2643C", sombre="#B02E3E", creme="#FFE3A0", habille=False, rond=1.06, r=(0.202, 0.186, 0.186), joues3d=(0.100, 0.774, 0.040, 0.096, 0.082, 0.094), museau=None, bec="#FFC24A", ailes=True, ventre=0.086, ventre_bas=0.200, chaussettes=0.052, gants=9, pieds=(0.046, 0.024, 0.070), traine=True, huppe=True, ciel=["#FFF2A0", "#FFB23E", "#F2543C", "#8E2E7A"],
        masque=[("e", 0.100, 0.866, 0.076, 0.072, -8, "#FFE9B8", True), ("e", 0.128, 0.796, 0.050, 0.028, 0, "#FF9A5A", True, 0.6)],
        visage=dict(iris="#E8A020", cil="#5a1a24", sourcil="#C23A34", bouche="#ffc24a", joue="#ff8a5a", cils=2, oeil_taille=[0.0350, 0.0460], paupiere=0.78, bouche_pos=[0, 0.095, 0.004], bouche_style=0, sourcils=[0.022, 0.007, 0.008, 0.20], sourire=0.4), echelle=1.04, voix=(0.96, 0.26), chapeau="", tenue=""),
    "azur": dict(                                                             # dragon des nuees
        dos="#8FD0F2", sombre="#3E86C8", creme="#F4FBFF", r=(0.216, 0.188, 0.194), joues3d=(0.112, 0.772, 0.046, 0.106, 0.086, 0.102), museau=(0, 0.772, 0.182, 0.080, 0.052, 0.062, 0.045), nez=None, naseaux="#5FA8DC", cornes2=("#FFE7B8", 1.25), crete=[(0, 1.045, 0.060), (0, 1.090, -0.050), (0, 1.025, -0.160), (0, 0.880, -0.205)], crete_h=0.078, ailerons=("dragon", 1.28), moustaches="#FFFFFF", habille=False, rond=1.12, ventre=0.092, ventre_bas=0.200, gants=9, chaussettes=0.045,
        oreille=dict(genre="longue", base=(0.178, 0.925, -0.010), pointe=(0.312, 0.960, -0.040), large=0.048, plat=1.8, dedans="#FFF0D0"), queue=dict(pts=[(0, 0.345, -0.080), (0.0, 0.220, -0.230), (-0.030, 0.190, -0.390), (-0.080, 0.290, -0.520), (-0.090, 0.430, -0.560)], r=[0.070, 0.064, 0.048, 0.034, 0.058], tris=1100), os_queue=[(0, 0.350, -0.080), (0, 0.245, -0.215), (-0.026, 0.205, -0.360), (-0.068, 0.280, -0.490)], ciel=["#FFFFFF", "#BFEFFF", "#7FB4FF", "#9A7BEE"],
        masque=[("e", 0, 0.752, 0.090, 0.056, 0, "#F4FBFF", False), ("e", 0.150, 0.925, 0.016, 0.012, 0, "#5FA8DC", True), ("e", 0.176, 0.895, 0.012, 0.009, 0, "#5FA8DC", True), ("e", 0.120, 0.950, 0.011, 0.008, 0, "#5FA8DC", True)],
        visage=dict(iris="#4A5FD8", cil="#1c3560", sourcil="#3E86C8", bouche="#3a4a80", joue="#ffb0c8", oeil_taille=[0.0370, 0.0460], paupiere=0.84, bouche_pos=[0, 0.090, 0.034], sourire=1.3, sourcils=[0.024, 0.008, 0.010, -0.06], joues=0.62), echelle=1.14, voix=(0.70, 0.22), chapeau="", tenue="foulard"),
}


def torsade(A, RIG):
    """La corne : une torsade d'or qui s'affine, avec une etincelle au bout."""
    h = 0.235; a0, b0 = np.array([0, 1.000, 0.112]), np.array([0, 1.000 + h, 0.190]); u = (b0 - a0) / np.linalg.norm(b0 - a0); e1 = np.array([1.0, 0, 0]); e2 = np.cross(u, e1); ms = [sweep(np.array([a0 - u * 0.02, (a0 + b0) / 2, b0]), np.array([0.030, 0.020, 0.004]), 10, "soft", hexc(A["torsade"]), n=12)]
    t = np.linspace(0, 1, 60); q = t * 2 * PI * 4.4; r = 0.029 * (1 - t) + 0.004; ms.append(sweep(np.array([a0 + u * np.linalg.norm(b0 - a0) * t_ + e1 * np.cos(q_) * r_ + e2 * np.sin(q_) * r_ for t_, q_, r_ in zip(t, q, r)]), np.linspace(0.0105, 0.0030, 60), 6, "soft", hexc("#FFF1BE"), n=110))
    return solid(ms[:1], A["torsade"]) + solid(ms[1:], "#FFF1BE")


def voile(A, RIG):
    """Longue criniere de licorne : une vague qui part du front et descend dans le dos."""
    rng = np.random.default_rng(4); L = []
    for k in range(9):                                                        # le toupet et les meches du cote
        x = (k - 4) * 0.026; L.append([(x * 0.5, 1.045, 0.055), (x * 1.35 + 0.012, 1.050, 0.135), (x * 1.75 + 0.030, 0.955 - 0.010 * abs(k - 4), 0.196 - abs(x) * 0.55), 0.029])
    for s, n in ((1, 7), (-1, 7)):
        for k in range(n):
            t = k / (n - 1); y0 = 1.050 - 0.10 * t; z0 = 0.03 - 0.20 * t; L.append([(0.055 * s, y0, z0), (0.185 * s, y0 - 0.10, z0 - 0.055), ((0.225 + rng.uniform(-0.02, 0.02)) * s, y0 - 0.34 - 0.06 * t, z0 - 0.065), 0.044])
    for k in range(6): x = (k - 2.5) * 0.050; L.append([(x * 0.6, 1.030, -0.150), (x * 1.2, 0.880, -0.255), (x * 1.5, 0.600 + rng.uniform(-0.04, 0.02), -0.265), 0.050])

    def fn(p):
        d = smax(sd_ellipsoid(p, (0, 0.872, -0.045), (0.214, 0.206, 0.196)), p[:, 2] - F32(0.030), 0.02); d = smax(d, F32(0.86) - p[:, 1], 0.03)
        for a, b, c, q in L: d = smin(d, sd_tube(p, [a, b, c], [q, q * 0.95, 0.010], 7), 0.014)
        return smax(d, -sd_ellipsoid(p, (0, 0.835, 0.120), (0.172, 0.150, 0.120)), 0.014)
    m = sdf_mesh(fn, (-0.32, 0.50, -0.34), (0.32, 1.14, 0.21), 0.0108, 2700, "sky_fur", (1, 1, 1), ao=0.06); q = m.v; an.sky_uv(m, np.clip((1.09 - q[:, 1]) / 0.52, 0, 1), np.arctan2(q[:, 0], q[:, 2]) * 2.0); return [m]


def laine(A, RIG):
    """La laine de Celestine : un casque de boucles, et deux pompons au-dessus des oreilles."""
    rng = np.random.default_rng(2); B_ = []
    for k in range(34):
        t = (k + 0.5) / 34; phi = np.arccos(1 - 1.12 * t); th = k * 2.39996; d = np.array([np.sin(phi) * np.sin(th), np.cos(phi), np.sin(phi) * np.cos(th)])
        if d[2] > 0.30 and d[1] < 0.72: continue                              # le visage reste libre
        c = np.array([0, 0.868, -0.022]) + d * [0.198, 0.196, 0.180]; B_.append((c, 0.062 + rng.uniform(-0.006, 0.010)))
    B_ += [(np.array([x, 1.035, 0.088]), 0.052) for x in (-0.070, 0.0, 0.070)] + [(np.array([0.0, 1.098, 0.030]), 0.060)]

    def fn(p):
        d = None
        for c, r in B_: e = sd_ellipsoid(p, tuple(c), (r, r, r)); d = e if d is None else smin(d, e, 0.016)
        return d
    m = sdf_mesh(fn, (-0.32, 0.64, -0.30), (0.32, 1.20, 0.18), 0.0100, 2400, "soft", hexc(A["boucles"]), ao=0.05); return solid([m], A["boucles"])


def huppe(A, RIG):
    """La huppe du phenix : des flammes couchees vers l'arriere."""
    L = [((0, 1.030, 0.070), (0.0, 1.140, 0.030), (0.010, 1.230, -0.070), 0.036)] + [((0.040 * s, 1.030, 0.030), (0.066 * s, 1.120, -0.020), (0.090 * s, 1.170, -0.130), 0.032) for s in (1, -1)] + [((0.080 * s, 1.000, -0.020), (0.120 * s, 1.060, -0.080), (0.145 * s, 1.080, -0.190), 0.028) for s in (1, -1)] + [((0, 1.010, -0.080), (0, 1.080, -0.150), (0, 1.110, -0.250), 0.034)]
    m = sdf_mesh(lambda p: np.minimum.reduce([sd_tube(p, [a, b, c], [q, q * 0.80, 0.005], 8) for a, b, c, q in L]), (-0.20, 0.94, -0.30), (0.20, 1.26, 0.14), 0.0084, 1000, "sky_fur", (1, 1, 1), ao=0.04); an.sky_uv(m, np.clip((m.v[:, 1] - 1.0) / 0.22 * 0.6 + np.clip(-m.v[:, 2], 0, 0.3) * 1.6, 0, 1)[::1] * -1 + 1, m.v[:, 0] * 8); return [m]


def traine(A, RIG):
    """La traine du phenix : cinq longues plumes, chacune finie par un oeil d'or."""
    ms = []; O = np.array([0, 0.345, -0.110])
    for k, a in enumerate(np.radians((-54, -28, 0, 28, 54))):
        L = 0.60 - 0.10 * abs(k - 2); C = bezier(np.array([O, O + [np.sin(a) * 0.10, 0.02, -0.16], O + [np.sin(a) * 0.30, 0.02 + 0.10 * np.cos(a), -0.30], O + [np.sin(a) * 0.46 * L / 0.6, 0.20 * np.cos(a) + 0.04, -0.36 - 0.10 * np.cos(a)]]), 12); t = np.linspace(0, 1, 12); w = np.interp(t, [0, 0.4, 0.8, 0.93, 1], [0.012, 0.030, 0.058, 0.046, 0.003]); u = np.array([np.cos(a), 0.0, 0.0]) + np.array([0, -np.sin(a) * 0.8, 0]); u /= np.linalg.norm(u); V, U = [], []
        for i in range(12):
            for j in (-1, 0, 1): V.append(C[i] + u * w[i] * j + np.array([0, 0.012 if j == 0 else 0, 0])); U.append((0.5 + j * 0.02 + k * 0.07, 0.95 - 0.80 * t[i]))
        m = Mesh(np.array(V), grid_faces(12, 3), uv=np.array(U), mat="sky_fur"); m.smooth_normals_by_position(); b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; b.c[:, :3] = 1; m.c[:, :3] = 1; ms += [m, b]; e = ellipsoid((0.022, 0.026, 0.022), tuple(C[9]), 9, 7); an.sky_uv(e, np.full(len(e.v), 0.02), e.v[:, 0] * 3); e.c[:, :3] = 1; ms.append(e)
    m = merge(ms); m.mat = "sky_fur"; return skin_rigid_(m, RIG, "Hips")


def moustaches(A, RIG):
    """Deux longues moustaches de dragon, qui flottent."""
    ms = [sweep(np.array([(0.060 * s, 0.792, 0.226), (0.130 * s, 0.812, 0.236), (0.205 * s, 0.782, 0.205), (0.268 * s, 0.806, 0.145), (0.320 * s, 0.862, 0.115)]), np.array([0.0125, 0.0115, 0.0095, 0.0070, 0.0025]), 7, "soft", hexc(A["moustaches"]), n=22) for s in (1, -1)]
    b = sdf_mesh(lambda p: np.minimum.reduce([sd_tube(p, [(x, 0.716, 0.190), (x * 1.3, 0.672, 0.212), (x * 0.3, 0.618, 0.196)], [0.019, 0.015, 0.003], 7) for x in (-0.013, 0.013)]), (-0.07, 0.60, 0.14), (0.07, 0.76, 0.26), 0.006, 360, "soft", hexc(A["moustaches"])); return solid(ms + [b], A["moustaches"])


PIECES += [("torsade", torsade, "Head"), ("voile", voile, "Head"), ("boucles", laine, "Head"), ("huppe", huppe, "Head"), ("traine", traine, None), ("moustaches", moustaches, "Head")]
vi.PIECES = PIECES
vi.VILLAGEOIS.update(CELESTES)

if __name__ == "__main__":
    for n in (sys.argv[1:] or CELESTES): vi.build2(n)
    vi.fiches2(); ci.fiches3()
