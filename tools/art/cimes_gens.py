"""Les deux habitants du bout du monde : Escarbille, salamandre et forgeronne du volcan, et Gresil, yack du grand froid. Leurs maisons,
quand ils acceptent de venir vivre sur l'ile. Meme atelier que celestes.py et maisons_ciel.py.

Usage : python3 tools/art/cimes_gens.py [gens] [maisons]
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import animaux as an  # noqa: E402
import citadins as ci  # noqa: E402
import celestes as ce  # noqa: E402
import villageois as vi  # noqa: E402
from meshlib import *  # noqa: E402,F403

GENS = {
    "escarbille": dict(                                                       # salamandre
        dos="#3B3444", sombre="#231D2B", creme="#FFC75A", r=(0.216, 0.176, 0.194), joues3d=(0.114, 0.772, 0.048, 0.106, 0.082, 0.102), museau=(0, 0.772, 0.166, 0.098, 0.044, 0.054, 0.05), nez=None, crete=[(0, 1.030, 0.070), (0, 1.085, -0.020), (0, 1.060, -0.130), (0, 0.950, -0.190)], crete_h=0.085, chaussettes=0.050, gants=0.17, ventre=0.0,
        queue=dict(pts=[(0, 0.345, -0.080), (0.0, 0.250, -0.220), (0.020, 0.200, -0.380), (0.060, 0.270, -0.510), (0.070, 0.390, -0.560)], r=[0.056, 0.054, 0.046, 0.036, 0.012], tris=1000), os_queue=[(0, 0.350, -0.080), (0, 0.265, -0.210), (0.018, 0.215, -0.355), (0.050, 0.268, -0.480)], ciel=["#FFE08A", "#FF9A3E", "#E2452B", "#4A2A4A"],
        masque=[("p", "#FFC75A", [(0, 0.795), (0.100, 0.800), (0.190, 0.822), (0.26, 0.79), (0.26, 0.62), (0, 0.60), (-0.26, 0.62), (-0.26, 0.79), (-0.190, 0.822), (-0.100, 0.800)], False), ("e", 0.022, 0.846, 0.0050, 0.0036, 0, "#1A1420", True), ("e", 0.070, 0.985, 0.036, 0.022, 14, "#FFA63E", True), ("e", 0.190, 0.905, 0.026, 0.020, 0, "#FFA63E", True), ("e", 0.020, 1.045, 0.020, 0.014, 0, "#FFA63E", False)],
        visage=dict(iris="#F2762E", cil="#17121c", sourcil="#FFA63E", bouche="#8a2f2a", joue="#ff8a5a", cils=2, oeil_pos=[0.126, 0.262], oeil_taille=[0.0360, 0.0420], paupiere=0.66, sourcils_pos=[0.126, 0.330], sourcils=[0.026, 0.009, 0.010, 0.30], bouche_pos=[0, 0.158, 0.056], sourire=0.5, joues=0.55), echelle=0.98, voix=(0.96, 0.16), chapeau="", tenue="tee+tablier"),
    "gresil": dict(                                                           # yack
        dos="#6A5B62", sombre="#43383F", creme="#EDE3DC", r=(0.216, 0.188, 0.194), joues3d=(0.112, 0.772, 0.046, 0.106, 0.086, 0.102), museau=(0, 0.768, 0.180, 0.080, 0.054, 0.064, 0.045), nez=None, naseaux="#B9A5A0", cornes2=("#F0E2C6", 1.35), boucles="#F7F3F0", gants=0.150, chaussettes=0.150, ventre=0.0, rond=1.12,
        oreille=dict(genre="longue", base=(0.180, 0.905, -0.004), pointe=(0.318, 0.850, 0.010), large=0.050, plat=2.0, dedans="#D9B8B4"), queue=ci.QUEUE_FINE, os_queue=ci.OS_FINE, ciel=["#EAF6FF", "#A9D4F2", "#6F8FD0", "#3F4A8E"],
        masque=[("e", 0, 0.756, 0.092, 0.058, 0, "#EDE3DC", False), ("e", 0.112, 0.866, 0.062, 0.060, 0, "#7D6C74", True, 0.6)],
        visage=dict(iris="#5FA8D8", cil="#2a2228", sourcil="#F7F3F0", bouche="#5a3f48", joue="#e59a9a", cils=0, oeil_taille=[0.0330, 0.0390], paupiere=0.60, bouche_pos=[0, 0.092, 0.034], sourire=0.35, sourcils=[0.030, 0.011, 0.012, 0.26], joues=0.50), echelle=1.16, voix=(0.60, 0.10), chapeau="", tenue="pull+jean+echarpe"),
}


def gens():
    vi.VILLAGEOIS.update(GENS)
    for n in GENS: vi.build2(n)
    vi.fiches2(); ci.fiches3()


def maisons():
    import batiments as b
    import maisons_voisins as mv
    from maisons_voisins import B, Cy, Sp, Tu, Ex, St, La, H, T, Rx, Ry, Rz, RX, RZ, HM, PI, dome, bord
    ancien = mv.toit

    def toit(kind):
        rx, rz = RX, RZ; OR = H("#F0C25A"); FER = H("#5E5A6E"); BRAISE = H("#FF8A3E")
        if kind == "forgeron":                                                 # un casque de forge releve, sa visiere rouge, et une cheminee qui fume dedans
            a = np.linspace(0, 2 * PI, 49); hat = [dome(rx * 1.05, rz * 1.07, 1.50, 0.16, e=2.5, seg=40), La([(1.02, -0.16), (1.10, -0.12), (1.11, 0.16), (1.04, 0.20)], 0, 0, 0, 3, seg=40, rx=rx, rz=rz * 1.02), Tu(np.stack([np.zeros(25), 0.20 + 1.52 * np.cos(np.linspace(-1.45, 1.45, 25)), rz * 1.10 * np.sin(np.linspace(-1.45, 1.45, 25))], 1), 0.13, 3, None, 8, n=26)]
            V = [(np.sin(q) * rx * 1.13 * k, y, np.cos(q) * rz * 1.17 * k) for y, k in ((0.62, 1.0), (1.02, 0.96), (1.34, 0.84)) for q in np.linspace(-1.05, 1.05, 17)]
            for s in (1, -1):
                m = mv.Mesh(np.array(V) * [1 + 0.02 * s, 1, 1 + 0.02 * s], mv.grid_faces(3, 17)); m.recompute_normals()
                if (m.n[:, 2].mean() * s) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
                m.color(np.array(FER)); hat.append(mv.z2(m, 0))
            hat += [B(1.30, 0.20, 0.06, 0, 0.88, rz * 1.17, 0, BRAISE, 0.04, glow=1.0)] + [Sp(0.10, 0.10, 0.07, s * rx * 1.02, 0.84, rz * 0.62, 0, OR, 11, 8) for s in (-1, 1)] + [Sp(0.05, 0.05, 0.04, np.sin(q) * rx * 1.12, 0.02, np.cos(q) * rz * 1.14, 0, OR, 8, 6) for q in np.arange(14) * 2 * PI / 14]
            hat += [Cy(0.21, 0.18, 0.80, -0.92, 1.12, -0.35, 0, FER, 14), La([(0.18, 0), (0.27, 0.04), (0.27, 0.13), (0.18, 0.16)], -0.92, 1.86, -0.35, 0, H("#3A3547"), 15), Cy(0.16, 0.16, 0.03, -0.92, 1.99, -0.35, 0, BRAISE, 13, glow=1.0)]
            return hat, T(0, HM + 0.02, 0) @ Rz(3)
        if kind == "chapka":                                                   # une grosse chapka : deux oreilles qui pendent, et de la neige dessus
            r = np.random.default_rng(4); hat = [dome(rx * 1.02, rz * 1.04, 1.45, 0.30, e=2.3, seg=40)]
            for i in range(26): q = i * 2 * PI / 26; hat.append(Sp(0.30, 0.27, 0.27, np.sin(q) * rx * 1.05, 0.12 + r.uniform(-0.03, 0.03), np.cos(q) * rz * 1.07, 3, None, 10, 7))
            for i in range(9): x = -0.78 + 0.195 * i; hat.append(Sp(0.17, 0.42, 0.16, x, 0.62 + 0.12 * np.cos(x * 1.6), rz * 1.02 - 0.16 * abs(x), 3, None, 10, 8))
            for s in (-1, 1): hat += [Sp(0.24, 0.66, 0.46, s * rx * 1.10, -0.34, 0.05, 1, None, 14, 10), Sp(0.27, 0.22, 0.42, s * rx * 1.12, -0.78, 0.05, 3, None, 12, 8), Tu([(s * rx * 1.14, -0.95, 0.10), (s * rx * 1.16, -1.25, 0.14)], 0.030, 0, OR, 6, n=3), Sp(0.10, 0.10, 0.10, s * rx * 1.16, -1.30, 0.14, 0, OR, 10, 7)]
            hat += [Sp(rx * 0.72, 0.20, rz * 0.70, 0.05, 1.68, -0.05, 0, H("#F4F9FF"), 20, 8), St(0.24, 0, 0.72, rz * 1.13, 0, H("#BFE9FF"), 0.06, glow=0.7)] + [La([(0.07, 0), (0.004, -h)][::-1], np.sin(q) * rx * 1.18, -0.02, np.cos(q) * rz * 1.20, 0, H("#CDEBFA"), 6, glow=0.3) for q, h in ((-0.5, 0.34), (-0.2, 0.50), (0.35, 0.40), (0.62, 0.30))]
            return hat, T(0, HM + 0.02, 0) @ Rz(-3)
        return ancien(kind)
    mv.toit = toit; b.LISTE.clear(); b.LISTE.update({"chez_escarbille": mv.chez("forgeron", 25), "chez_gresil": mv.chez("chapka", 26)})
    b.COULEURS.update({"chez_escarbille": [["#D9583E", "#F2DCC6", "#5E5A6E"], ["#4A3D4C", "#FFE3B8", "#FF8A3E"], ["#8E4A5E", "#FBEBD3", "#F0C25A"]], "chez_gresil": [["#5B7FBE", "#EAF3FB", "#FFFFFF"], ["#8A6A5A", "#F6EFE6", "#E9DFD2"], ["#4F8F8A", "#EEF7F6", "#DDF0F2"]]})
    b.OMBRES.update({k: (2.2, 1.9, 2.0, 1.4, 0.5) for k in b.LISTE}); b.main(list(b.LISTE))


if __name__ == "__main__":
    quoi = sys.argv[1:] or ["gens", "maisons"]
    if "gens" in quoi: gens()
    if "maisons" in quoi: maisons()
