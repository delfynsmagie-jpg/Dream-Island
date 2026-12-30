"""L'Ilot aux Enigmes : la petite maison de Maitre Rebus, sous son chapeau de magicien, et ce qu'elle cache.

L'avant regarde +z. Sorties : assets/models/enigmes.glb (maison, coffre a trois lampes, cadre, ardoise, maquette de bateau), et le plan
de la piece dans data/interieurs.json.   Usage : python tools/art/enigmes.py
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import batiments as b  # noqa: E402
from batiments import *  # noqa: E402,F403
from batiments import B, Cy, Sp, Tu, Ex, St, La, H, T, Rx, Ry, Rz, S, WOOD, WOOD_L, WOOD_D, CREAM, GOLD, LEAF, PI  # noqa: E402,F401
from ouvrages import tonneau_, WHITE, FER, VITRE, CORDE  # noqa: E402

VIOLET = H("#6E4FB8"); NUIT_ = H("#3A2F63"); LUNE = H("#FFE08A"); ROSE_ = H("#F58FA8")


def question(s=1.0, r=0.06, c=None, zone=0, glow=0.0):
    """Un point d'interrogation bien rond, debout, haut d'un metre."""
    P = [(np.cos(a) * 0.24, 0.72 + np.sin(a) * 0.24, 0) for a in np.linspace(PI * 0.98, -PI * 0.42, 16)] + [(0.03, 0.44, 0), (0.0, 0.32, 0)]
    q = [Tu([(x * s, y * s, z) for x, y, z in P], r * s, zone, c, 9), Sp(r * 1.25 * s, r * 1.25 * s, r * 1.25 * s, 0, 0.13 * s, 0, zone, c, 12, 9)]
    if glow: 
        for m in q: m.uv2[:, 1] = glow
    return q


def maison():
    rx, rz, h = 2.25, 2.00, 2.15; ms = corps(rx, rz, h, fen=((-42, 51), (42, 52), (118, 53), (-118, 54)), seed=33) + lierre(rx, rz, h, 21, 52, (-160, -58))
    # le grand chapeau de magicien, un peu casse, ses etoiles et sa lune
    cone = [(1.03, -0.30), (1.02, 0.0), (0.94, 0.20), (0.78, 0.62), (0.58, 1.18), (0.40, 1.70), (0.24, 2.10), (0.12, 2.36), (0.0, 2.44)]; V = [bord(rx * 0.94, rz * 0.94, 0.90, 0.0, 0.12, 0.09, 5, 0.16)]
    m = La(cone, 0, 0, 0, 1, None, 34, rx=rx * 1.02, rz=rz * 1.02); y = m.v[:, 1]; k = np.clip((y - 0.9) / 1.6, 0, 1) ** 1.7; m.v[:, 0] += 0.95 * k; m.v[:, 1] -= 0.35 * k * k; m.recompute_normals(); V.append(m)
    V += [ruban(rx * 1.045, rz * 1.045, 0.0, 0.26, 3), Sp(0.16, 0.16, 0.16, 0.98, 2.10, 0, 3, None, 14, 10)]
    for a, yy, s in ((0.35, 0.72, 0.21), (-0.55, 1.10, 0.17), (1.25, 0.95, 0.15), (-1.35, 0.62, 0.19), (2.4, 0.80, 0.18), (3.3, 1.05, 0.16), (0.10, 1.62, 0.13)):
        f = np.interp(yy, [0.18, 0.62, 1.18, 1.70, 2.10], [0.93, 0.78, 0.58, 0.40, 0.24]) + 0.02; kk = np.clip((yy - 0.9) / 1.6, 0, 1) ** 1.7
        V.append(St(s, 0, 0, 0, 0, LUNE, 0.035, M=T(np.sin(a) * rx * 1.02 * f + 0.95 * kk, yy - 0.35 * kk * kk, np.cos(a) * rz * 1.02 * f) @ Ry(np.degrees(a)) @ Rx(-24)))
    ms += incline(V, T(0, h - 0.06, 0) @ Rz(-3) @ Rx(2))
    # le point d'interrogation au-dessus de la porte, la lanterne, la boite a questions
    ms += incline([La([(0, 0), (0.34, 0), (0.34, 0.05), (0, 0.06)], 0, 0, 0, 0, NUIT_, 24, M=Rx(90))] + [x.transform(T(0, -0.23, 0.07) @ S(0.50)) for x in question(1.0, 0.085, LUNE)], T(0, 2.02, rz + 0.13)) + lanterne(0.92, 1.55, rz + 0.22)
    ms += incline([B(0.44, 0.40, 0.32, 0, 0.62, 0, 3, None, r=0.05), Cy(0.05, 0.06, 0.62, 0, 0, 0, 0, WOOD_D, 9), B(0.26, 0.035, 0.03, 0, 0.90, 0.16, 0, NUIT_, r=0.01), dome(0.27, 0.21, 0.14, 1.01, e=2.0, seg=18, zone=0, c=NUIT_)], T(-1.28, 0, rz + 0.42) @ Ry(16))
    ms += incline(pot_fleuri("#C9A2F5"), T(1.62, 0, rz + 0.16)) + tonneau_(2.25, 0, rz - 0.42, "#6E4FB8", 0.25, 0.62)
    return ms


def fumee():
    """La cheminee fume des points d'interrogation : un seul, qui monte et se dissout (voir Enigmes)."""
    return question(1.0, 0.085, H("#F4EEFF"))


def coffre():
    """Le grand coffre a trois serrures. Les lampes se posent a part : elles s'allument l'une apres l'autre."""
    ms = [B(1.50, 0.62, 0.86, 0, 0.10, 0, 0, H("#7A4E86"), 0.05), B(1.62, 0.12, 0.98, 0, 0, 0, 0, NUIT_, 0.03)] + [B(0.13, 0.64, 0.90, x, 0.10, 0, 0, GOLD, 0.015) for x in (-0.62, 0.62)] + [B(1.54, 0.09, 0.90, 0, 0.66, 0, 0, GOLD, 0.015)]
    ms += [La([(0, 0), (0.135, 0), (0.135, 0.03), (0, 0.035)], 0, 0, 0, 0, NUIT_, 20, M=T(x, 0.40, 0.44) @ Rx(90)) for x in (-0.34, 0.0, 0.34)] + [La([(0.105, 0), (0.140, 0), (0.140, 0.05), (0.105, 0.05)], 0, 0, 0, 0, GOLD, 20, M=T(x, 0.40, 0.44) @ Rx(90)) for x in (-0.34, 0.0, 0.34)]
    ms += [B(1.38, 0.05, 0.74, 0, 0.69, 0, 0, H("#FFE7A6"), 0.02, glow=0.9)] + [Sp(0.075, 0.03, 0.075, x, 0.76, z, 0, GOLD, 10, 6) for x, z in ((-0.42, 0.10), (-0.20, -0.14), (0.05, 0.14), (0.30, -0.06), (0.48, 0.16), (-0.52, -0.16), (0.12, -0.20))] + [Sp(0.06, 0.06, 0.06, x, 0.78, z, 0, H(c), 9, 7, glow=0.5) for x, z, c in ((-0.05, 0.0, "#5BD0E8"), (0.40, -0.20, "#F58FA8"), (-0.32, 0.20, "#8F7EE6"))]
    return ms


def couvercle():
    """Charniere a l'arriere, a l'origine ; il s'etend vers +z."""
    P = [(0.0, 0.0)] + [(0.43 - 0.43 * np.cos(a), 0.36 * np.sin(a)) for a in np.linspace(0.12, PI - 0.12, 13)] + [(0.86, 0.0)]; q = Ex([(z, y) for z, y in P][::-1], 1.50, 0, 0, 0, 0, H("#7A4E86"), 0.03, M=Ry(-90)); ms = [q]
    for x in (-0.62, 0.62): ms.append(Tu([(x, 0.012 + 0.37 * np.sin(a), 0.43 - 0.44 * np.cos(a)) for a in np.linspace(0.02, PI - 0.02, 13)], 0.055, 0, GOLD, 6))
    return ms + [B(1.54, 0.07, 0.07, 0, -0.01, 0.86, 0, GOLD, 0.015), St(0.11, 0, 0.13, 0.80, 0, LUNE, 0.03)] 


def lampe(): return [Sp(0.085, 0.085, 0.05, 0, 0, 0, 1, None, 14, 10, glow=1.0)]


def cadre():
    """Un immense cadre dore. L'image se dessine dans le jeu."""
    ms = [B(2.70, 1.72, 0.05, 0, 0, 0, 0, NUIT_, 0.01)]
    for x, y, w, h in ((0, -0.06, 2.94, 0.16), (0, 1.62, 2.94, 0.16), (-1.40, -0.06, 0.16, 1.84), (1.40, -0.06, 0.16, 1.84)): ms.append(B(w, h, 0.12, x, y, 0.02, 0, GOLD, 0.035))
    return ms + [Sp(0.11, 0.11, 0.07, sx * 1.40, yy, 0.06, 0, H("#FFE7A6"), 12, 9) for sx in (-1, 1) for yy in (0.02, 1.70)] + [St(0.16, 0, 1.76, 0.07, 0, H("#FFE7A6"), 0.04)]


def ardoise():
    """Le tableau noir des questions, sur son chevalet."""
    ms = [B(1.50, 1.04, 0.05, 0, 0.72, 0, 0, NUIT_, 0.02), B(1.62, 0.08, 0.10, 0, 0.66, 0.02, 0, WOOD_L, 0.02), B(1.62, 0.08, 0.10, 0, 1.74, 0.02, 0, WOOD_L, 0.02), B(0.08, 1.16, 0.10, -0.79, 0.66, 0.02, 0, WOOD_L, 0.02), B(0.08, 1.16, 0.10, 0.79, 0.66, 0.02, 0, WOOD_L, 0.02)]
    ms += [Tu([(s * 0.62, 1.70, -0.02), (s * 0.78, 0.0, 0.16)], 0.035, 0, WOOD, 8, n=2) for s in (-1, 1)] + [Tu([(0, 1.70, -0.04), (0, 0.0, -0.52)], 0.035, 0, WOOD, 8, n=2)]
    ms += [x.transform(T(-0.36, 0.78, 0.045) @ S(0.86)) for x in question(1.0, 0.045, WHITE)] + [Tu([(0.02 + 0.03 * np.sin(k * 7), 1.50 - 0.19 * k, 0.035), (0.62 - 0.12 * (k % 2), 1.50 - 0.19 * k, 0.035)], 0.014, 0, H(c), 5, n=2) for k, c in enumerate(("#FFFFFF", "#FFE08A", "#FFFFFF", "#9BE0C8"))] + [B(0.16, 0.035, 0.05, 0.50, 0.74, 0.05, 0, ROSE_, 0.01), B(0.10, 0.03, 0.03, 0.28, 0.74, 0.05, 0, WHITE, 0.008)]
    return ms


def maquette():
    """Le petit bateau de la regate, sur sa colonne, et ses fanions."""
    import mer
    ms = [Cy(0.30, 0.34, 0.08, 0, 0, 0, 0, WOOD_D, 22), Cy(0.13, 0.17, 0.66, 0, 0.08, 0, 0, WOOD_L, 16), Cy(0.36, 0.30, 0.07, 0, 0.74, 0, 0, WOOD_D, 22)]
    for m in mer.bateau(): m.transform(T(0, 0.98, 0) @ Ry(62) @ Rz(5) @ S(0.40)); ms.append(m)
    for s, c in ((-1, "#F0705E"), (1, "#5B9BE0")): ms += [Cy(0.014, 0.012, 0.80, s * 0.42, 0.0, -0.16, 0, WOOD_D, 7), Ex([(0, 0), (0.26 * s, 0.08), (0, 0.17)][::s], 0.012, s * 0.42, 0.62, -0.16, 0, H(c), 0.003)]
    return ms


def buis():
    """Un buis taille en point d'interrogation, dans son pot. Il en faut, de la patience."""
    ms = [La([(0, 0), (0.24, 0), (0.30, 0.34), (0.33, 0.36), (0.33, 0.44), (0.27, 0.44), (0.25, 0.38), (0, 0.38)], 0, 0, 0, 1, None, 22), Cy(0.036, 0.045, 0.42, 0, 0.36, 0, 0, WOOD, 8)]
    P = [(np.cos(a) * 0.30, 1.46 + np.sin(a) * 0.30, 0) for a in np.linspace(PI * 0.98, -PI * 0.42, 12)] + [(0.05, 1.08, 0), (0.0, 0.92, 0)]; rng = np.random.default_rng(5)
    for k, (x, y, z) in enumerate(P): r = 0.135 + 0.015 * rng.random(); ms.append(Sp(r, r, r, x, y, z, 0, H(("#5FA552", "#6DB35C", "#578F4C")[k % 3]), 12, 9))
    return ms + [Sp(0.16, 0.16, 0.16, 0, 0.70, 0, 0, H("#6DB35C"), 14, 10)] + [Sp(0.032, 0.032, 0.032, x + sx, y + sy, 0.13, 0, LUNE, 7, 5) for (x, y, z), sx, sy in zip(P[1::3], (0.03, -0.05, 0.04, 0.02, -0.03), (0.05, 0.02, -0.04, 0.05, 0.0))]


def dalle():
    """Une pierre du chemin, avec sa petite etoile."""
    rng = np.random.default_rng(8); a = np.linspace(0, 2 * PI, 13)[:-1]; P = [(np.cos(t) * (0.40 + 0.05 * rng.random()), np.sin(t) * (0.33 + 0.05 * rng.random())) for t in a]
    return [Ex(P, 0.10, 0, 0.02, 0, 0, H("#D8D2E6"), 0.03, M=Rx(-90)), St(0.13, 0, 0, 0, 0, H("#A79BD0"), 0.02, M=T(0, 0.075, 0) @ Rx(-90))]


def livres():
    """Une pile de grimoires et un chandelier : il en traine partout."""
    ms = []; y = 0.0
    for k, (w, h, c) in enumerate(((0.52, 0.10, "#6E4FB8"), (0.46, 0.08, "#C8553D"), (0.50, 0.09, "#3E8E7E"), (0.40, 0.07, "#E9B44C"), (0.44, 0.09, "#5B7BE0"))): ms += incline([B(w, h, w * 0.74, 0, 0, 0, 0, H(c), 0.015), B(w * 0.97, h * 0.66, w * 0.72, 0.012, h * 0.17, 0, 0, H("#FFF6E2"), 0.006)], T(0, y, 0) @ Ry(13 * (-1) ** k + 5 * k)); y += h
    return ms + [Cy(0.055, 0.065, 0.025, 0.02, y, 0, 0, GOLD, 14), Cy(0.024, 0.026, 0.14, 0.02, y + 0.02, 0, 0, H("#FFF6E2"), 10), La([(0, 0), (0.022, 0.02), (0.014, 0.06), (0, 0.085)], 0.02, y + 0.165, 0, 0, H("#FFC24A"), 9, glow=1.0)]


def plan():
    p = os.path.join(ROOT, "data/interieurs.json"); d = json.load(open(p, encoding="utf-8"))
    d["enigmes"] = {"taille": "XL", "papier": 12, "sol": 4, "rideaux": "#6e4fb8", "teintes": ["#6e4fb8", "#8a5a3e", "#ffe08a"], "fenetres": [[142, 0], [218, 0]], "props": [],
                    "meubles": [["bibliotheque_haute", -4.35, -1.75, 62], ["bibliotheque_haute", 4.35, -1.75, -62], ["tapis_rustique", 0.0, 0.35, 0], ["lampe_rustique", -4.75, 0.55, 0], ["lampe_rustique", 4.75, 0.55, 0], ["globe", -4.55, 1.75, 0], ["telescope", 4.45, 1.85, 30]],
                    "tenancier": [0, 0, 0], "clients": [], "actions": []}
    json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)


def main():
    out = {}
    for k, f, sol in (("maison", maison, 0.0), ("fumee", fumee, None), ("coffre", coffre, 0.0), ("couvercle", couvercle, None), ("lampe", lampe, None), ("cadre", cadre, None), ("ardoise", ardoise, 0.0), ("maquette", maquette, 0.0), ("livres", livres, 0.0), ("buis", buis, 0.0), ("dalle", dalle, None)):
        m = merge(f(), "objet"); vertex_ao([m], 20, 0.9, 0.75, ground=sol); g = m.uv2[:, 1] > 0.4; m.c[g, 3] = 1; out[k] = m
    st = save_static(os.path.join(ROOT, "assets/models/enigmes.glb"), out); print("enigmes.glb", st)


if __name__ == "__main__":
    main(); plan()
