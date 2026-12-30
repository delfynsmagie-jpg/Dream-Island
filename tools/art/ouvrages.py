"""Ce que l'on construit sur la mer : le quai des marchandises, son bateau, la passerelle qui rejoint la plage, et le chantier sur pilotis.

L'origine d'un quai est au niveau de son plancher ; celle du bateau, a la ligne de flottaison. L'avant des quais (+z) regarde l'ile.
Sorties : assets/models/bat_quai_cargo.glb, assets/models/ouvrages.glb, et la fiche du quai dans data/batiments_points.json.
Usage : python tools/art/ouvrages.py [quai|pieces]
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import batiments as b  # noqa: E402
from batiments import *  # noqa: E402,F403
from batiments import B, Cy, Sp, Tu, Ex, St, La, H, T, Rx, Ry, Rz, S, WOOD, WOOD_L, WOOD_D, CREAM, GOLD, METAL, LEAF, PI  # noqa: E402,F401

WHITE = H("#FFFFFF"); FER = H("#4A4766"); VITRE = H("#9ED8EE"); CORDE = H("#E3CDA0")
Q = np.random.default_rng(8)


def caisse_(x, y, z, w, h, c, ry=0, cadre=WOOD_D):
    """Une caisse a claire-voie, son cadre et sa pastille de couleur."""
    ms = [B(w, h, w * 0.86, 0, 0, 0, 0, WOOD_L * Q.uniform(0.92, 1.04), r=0.02)]
    for s in (-1, 1): ms += [B(w * 1.02, 0.07, w * 0.90, 0, (h - 0.07) if s > 0 else 0.0, 0, 0, cadre, r=0.012), B(0.07, h, 0.05, s * (w / 2 - 0.03), 0, w * 0.43, 0, cadre, r=0.012), B(0.07, h, 0.05, s * (w / 2 - 0.03), 0, -w * 0.43, 0, cadre, r=0.012)]
    ms.append(Cy(0.13 * w / 0.7, 0.13 * w / 0.7, 0.03, 0, 0, 0, 0, H(c), 14, M=T(0, h * 0.5, w * 0.43) @ Rx(90)))
    return incline(ms, T(x, y, z) @ Ry(ry))


def tonneau_(x, y, z, c="#A8653E", r=0.26, h=0.66): return incline([La([(0, 0), (r * 0.84, 0), (r, h * 0.5), (r * 0.84, h), (r * 0.70, h), (r * 0.70, h - 0.03), (0, h - 0.03)], 0, 0, 0, 0, H(c), 16)] + [La([(r * k, 0), (r * k + 0.012, 0.0), (r * k + 0.012, 0.05), (r * k, 0.05)], 0, yy, 0, 0, FER, 16) for k, yy in ((0.93, h * 0.20), (0.93, h * 0.72))], T(x, y, z))


def sac_(x, y, z, c="#E3CDA0", ry=0): return incline([Sp(0.26, 0.20, 0.20, 0, 0.17, 0, 0, H(c), 12, 8), Sp(0.07, 0.07, 0.07, 0.22, 0.26, 0.0, 0, H(c), 8, 6), Tu([(0.17, 0.20, 0.06), (0.19, 0.27, 0.0), (0.17, 0.20, -0.06)], 0.014, 0, H("#C8553D"), 5)], T(x, y, z) @ Ry(ry))


def mat_lanterne(x, z, h=1.9): return incline([Cy(0.10, 0.12, 0.08, 0, 0, 0, 0, WOOD_D, 12), Cy(0.05, 0.045, h, 0, 0.05, 0, 0, WOOD_D, 9), La([(0, 0), (0.10, 0), (0.12, 0.03), (0.09, 0.04)], 0, h + 0.02, 0, 0, FER, 12), Sp(0.105, 0.125, 0.105, 0, h + 0.17, 0, 0, H("#FFE7A0"), 12, 9, glow=1.0), La([(0.135, 0), (0.09, 0.07), (0.02, 0.11), (0, 0.16)], 0, h + 0.27, 0, 0, H("#C8553D"), 12)], T(x, 0, z))


def bitte(x, z): return [La([(0, 0), (0.16, 0), (0.17, 0.03), (0.10, 0.06), (0.085, 0.20), (0.16, 0.25), (0.165, 0.30), (0.10, 0.34), (0, 0.35)], x, 0, z, 0, FER, 14)]


def tablier(rx, rz, pas=0.40, xs=(), zs=(), bas=3.6, seed=4):
    """Planches, poutres et pieux : le plancher d'un quai, au-dessus de l'eau."""
    q = np.random.default_rng(seed); n = int(round(2 * rx / pas)); w = 2 * rx / n; ms = []
    ms += [B(w - 0.018, 0.085, 2 * rz + q.uniform(-0.05, 0.05), -rx + (i + 0.5) * w, -0.085, 0, 0, WOOD_L * q.uniform(0.88, 1.03), r=0.012, seg=1) for i in range(n)]
    ms += [B(2 * rx - 0.1, 0.18, 0.18, 0, -0.27, z, 0, WOOD_D, r=0.02, seg=1) for z in (-rz + 0.25, 0, rz - 0.25)]
    ms += [Cy(0.15, 0.17, bas, x, -bas - 0.10, z, 0, WOOD_D, 10) for x in xs for z in zs]
    return ms


def quai():
    rx, rz = 4.9, 2.55
    ms = tablier(rx, rz, xs=(-4.55, -1.55, 1.55, 4.55), zs=(-2.32, 2.32))
    # les tetes de pieux, cote large, et la corde qui court de l'une a l'autre cote ile
    for x in (-4.72, 4.72):
        for z in (-2.36, 2.36): ms += [Cy(0.12, 0.13, 0.62, x, 0, z, 0, WOOD_D, 10), Cy(0.135, 0.125, 0.06, x, 0.60, z, 0, CREAM, 10)]
    for s in (-1, 1):
        for x in (1.35, 3.0): ms += [Cy(0.07, 0.075, 0.60, s * x, 0, 2.40, 0, WOOD_D, 8), Cy(0.085, 0.08, 0.04, s * x, 0.59, 2.40, 0, CREAM, 8)]
        ms += [Tu([(s * a + (s * c - s * a) * t, 0.52 - 0.16 * np.sin(PI * t), 2.40) for t in np.linspace(0, 1, 7)], 0.022, 0, CORDE, 5) for a, c in ((1.35, 3.0), (3.0, 4.72))]
    ms += bitte(-3.1, -2.18) + bitte(0.3, -2.18) + bitte(3.4, -2.18) + mat_lanterne(-1.55, 2.05) + mat_lanterne(1.95, -2.10)
    # la grue de bois, et la caisse qu'elle tient
    g = [B(1.10, 0.16, 1.10, 0, 0, 0, 0, WOOD_D, r=0.04), Cy(0.34, 0.38, 0.22, 0, 0.16, 0, 0, FER, 16), B(0.30, 3.0, 0.30, 0, 0.36, 0, 0, H("#E9A23C"), r=0.05), B(0.72, 0.62, 0.62, 0.0, 0.60, 0.30, 0, H("#D9584F"), r=0.08, seg=2), B(0.42, 0.30, 0.02, 0, 0.80, 0.62, 0, VITRE, r=0.02, glow=1.0),
         Tu([(0, 3.22, 0.10), (0, 3.55, -2.25)], 0.10, 0, H("#E9A23C"), 8, n=2), Tu([(0, 2.35, -0.10), (0, 3.38, -1.10)], 0.055, 0, WOOD, 7, n=2), Tu([(0, 3.36, 0.10), (0, 2.30, 0.62), (0, 1.22, 0.42)], 0.016, 0, CORDE, 5, n=3),
         La([(0.17, -0.05), (0.19, 0), (0.17, 0.05), (0.10, 0.03), (0.10, -0.03)], 0, 0, 0, 0, FER, 14, M=T(0, 3.52, -2.22) @ Rz(90)), Tu([(0, 3.42, -2.30), (0, 2.12, -2.30)], 0.018, 0, CORDE, 5, n=2), Sp(0.07, 0.09, 0.07, 0, 2.10, -2.30, 0, FER, 9, 7)]
    g += caisse_(0, 1.34, -2.30, 0.62, 0.52, "#6CC9AD", 12) + [Tu([(0, 2.06, -2.30), (s * 0.28, 1.86, -2.30 + t * 0.22)], 0.012, 0, CORDE, 4, n=2) for s in (-1, 1) for t in (-1, 1)]
    ms += incline(g, T(-3.75, 0, 0.10) @ Ry(-16))
    # la cabane du quai, sous un suroit jaune
    c = murs(1.22, 1.02, 1.78, 2, sur=0.06) + poutres(1.22, 1.02, 1.78, (34, -34, 90, -90, 146, -146)) + incline(porte(1.02, 0.0), S(0.80)) + fenetre(74, 1.22, 1.02, 1.05, 0.25, False, seed=3) + fenetre(-74, 1.22, 1.02, 1.05, 0.25, False, seed=4)
    sur = [dome(1.24, 1.06, 0.98, 0.02, e=2.0, seg=28), La([(0.96, 0.02), (1.22, -0.06), (1.44, -0.20), (1.50, -0.18), (1.26, 0.02), (0.98, 0.12)], 0, 0, 0, 1, None, seg=32, rx=1.22, rz=1.06), ruban(1.25, 1.07, 0.05, 0.16, 3), Tu([(0, 0.99, 0.02), (0.02, 1.10, 0), (0.06, 1.15, 0.01)], 0.035, 1, None, 7)]
    sur += [Tu([(np.sin(a) * 1.262 * np.cos(t), 0.02 + 0.99 * np.sin(t), np.cos(a) * 1.082 * np.cos(t)) for t in np.linspace(0.22, PI / 2 - 0.04, 9)], 0.016, 1, v_wh() * 0.86, 4) for a in np.linspace(0, 2 * PI, 9)[:-1]]
    c += incline(sur, T(0.02, 1.74, -0.03) @ Rz(-4) @ Rx(3)) + incline(bouee(), T(-0.86, 0.62, 1.02) @ S(0.62))
    ms += incline(c, T(3.10, 0, 0.72) @ Ry(-8))
    # la marchandise qui attend, l'ardoise des heures
    ms += caisse_(-2.25, 0, 1.55, 0.74, 0.62, "#F6B84A", 8) + caisse_(-2.95, 0, 1.80, 0.60, 0.52, "#8CC4F4", -14) + caisse_(-2.42, 0.62, 1.60, 0.56, 0.48, "#E8566A", -9) + tonneau_(-1.62, 0, 1.12) + sac_(-3.55, 0, 2.02, "#E9D6AE", 30) + sac_(4.45, 0, -1.55, "#DCC59A", 100) + tonneau_(4.42, 0, -0.95, "#4C8FC4", 0.24, 0.60)
    a = [B(0.80, 1.02, 0.06, 0, 0.10, 0, 0, WOOD_D, r=0.02), B(0.68, 0.88, 0.03, 0, 0.17, 0.03, 0, H("#3A3550"), r=0.01), B(0.72, 0.98, 0.05, 0, 0.0, -0.30, 0, WOOD_D, r=0.02, M=Rx(14))]
    cd = lambda pts, r=0.013, q=WHITE: Tu([(x_, y_, 0.050) for x_, y_ in pts], r, 0, q, 5)
    a += [cd([(np.sin(t) * 0.17, 0.79 + np.cos(t) * 0.17) for t in np.linspace(0, 2 * PI, 19)]), cd([(0, 0.79), (-0.075, 0.71)], 0.016, H("#FFD35C")), cd([(0, 0.79), (0, 0.92)], 0.012, H("#FFD35C")), cd([(-0.24, 0.36), (-0.19, 0.25), (0.17, 0.25), (0.24, 0.36), (-0.24, 0.36)]), cd([(0.0, 0.36), (0.0, 0.53), (0.13, 0.40), (0.0, 0.40)])]
    ms += incline(a, T(1.02, 0, 1.92) @ Ry(-14) @ Rx(-9))
    return ms, dict(taille=[rx, rz], lum=[[-1.55, 2.0, 2.05], [1.95, 2.0, -2.10], [3.0, 1.5, 2.1]])


# ------------------------------------------------------------------------------------------------ le bateau de marchandises
def cargo():
    """« La Bonne Affaire » : 15 m, le ventre rond, des caisses de toutes les couleurs, et un chapeau melon en guise de cheminee."""
    n = 33; X0, X1 = -7.2, 7.5; xs = np.linspace(X0, X1, n)
    demi = lambda x: 2.30 * np.clip(1 - np.clip((x - 2.6) / 5.0, 0, 1) ** 2.3, 0, 1) ** 0.66 * (1 - 0.18 * np.clip((-x - 4.6) / 2.6, 0, 1) ** 2)
    quille = lambda x: 0.10 + 0.55 * np.clip((x - 3.6) / 3.9, 0, 1) ** 2; livet = lambda x: 1.42 + 1.05 * np.clip((x - 2.2) / 5.3, 0, 1) ** 2 + 0.34 * np.clip((-x - 3.6) / 3.6, 0, 1) ** 2; ms = []
    larg = lambda k: 0.72 + 0.28 * k ** 0.55
    biais = lambda x, s: (0 if s > 0 else 180) - s * np.degrees(np.arctan((demi(x + 0.1) - demi(x - 0.1)) / 0.2))      # le flanc tourne vers la proue : ce que l'on y pose aussi
    def peau(k0, k1, c, nl=5):
        for s in (-1, 1):
            V = []
            for k in np.linspace(k0, k1, nl):
                for x in xs: y0, y1 = -0.95 + quille(x) * 0.4, livet(x); V.append((x + (0.62 * k if x > X1 - 0.4 else 0.42 * k * np.clip((x - 4.4) / 3.0, 0, 1)), y0 + (y1 - y0) * k, s * demi(x) * larg(k)))
            m = Mesh(V, grid_faces(nl, n)); m.recompute_normals(); m.smooth_normals_by_position()
            if np.mean(m.n[:, 2] * s) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
            m.color(H(c)); ms.append(z2(m))
        V = [(X0, -0.95 + quille(X0) * 0.4 + (livet(X0) + 0.95 - quille(X0) * 0.4) * k, s * demi(X0) * larg(k)) for k in np.linspace(k0, k1, nl) for s in (-1, 1)]; m = Mesh(V, grid_faces(nl, 2)); m.recompute_normals()
        if m.n[:, 0].mean() > 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(H(c)); ms.append(z2(m))
    peau(0.0, 0.42, "#D9584F"); peau(0.42, 0.50, "#FFF6E2", 2); peau(0.50, 0.90, "#2F7F86"); peau(0.90, 1.0, "#FFF6E2", 2)
    def pont(y, x0, x1, k, c, dy):
        q = np.linspace(x0, x1, 21); V = [(x, y + dy(x), s * demi(x) * k) for s in (-1, 1) for x in q]; m = Mesh(V, grid_faces(2, 21)); m.recompute_normals()
        if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        m.color(H(c)); return z2(m)
    ms.append(pont(-0.34, X0 + 0.05, X1 - 0.1, 0.96, "#D9B58A", livet))
    for s in (-1, 1): ms.append(Tu([(x + 0.40 * np.clip((x - 4.4) / 3.0, 0, 1), livet(x) + 0.03, s * demi(x) * 0.985) for x in np.linspace(X0 + 0.05, X1 - 0.05, 26)], 0.065, 0, WOOD, 7))
    # des pneus en guise de pare-battage, et les hublots
    for s in (-1, 1):
        for x in (-5.4, -2.7, 0.0, 2.7): ms += incline([La([(0.15, -0.06), (0.27, -0.055), (0.28, 0), (0.27, 0.055), (0.15, 0.06)], 0, 0, 0, 0, H("#3A3550"), 16, M=Rx(90))], T(x, 0.52, s * (demi(x) * 0.93 + 0.08))) + [Tu([(x, 0.76, s * (demi(x) * 0.95 + 0.06)), (x, livet(x), s * demi(x) * 0.99)], 0.016, 0, CORDE, 4, n=2)]
        for x in (-6.2, -4.1, 3.5, 4.6): z = demi(x) * larg((1.02 + 0.95) / (livet(x) + 0.95)) + 0.015; ms += incline([La([(0, 0), (0.15, 0), (0, 0.02)], 0, 0, 0, 0, VITRE, 14, glow=1.0), La([(0.15, 0), (0.20, 0), (0.205, 0.03), (0.15, 0.035)], 0, 0, 0, 0, GOLD, 14)], T(x, 1.02, s * z) @ Ry(biais(x, s)) @ Rx(90))
    y = 1.08                                                                      # le pont, a la hauteur ou l'on pose les choses
    # les grandes caisses : trois rangs, deux etages, chacune ses rayures ou ses pois
    def conteneur(x, y0, z, c, d, motif):
        w, h, p = 1.72, 1.02, 1.62; q = [B(w, h, p, 0, 0, 0, 0, H(c), r=0.05, seg=1)] + [B(w + 0.05, 0.09, p + 0.05, 0, yy, 0, 0, H(d), r=0.02, seg=1) for yy in (-0.012, h - 0.075)] + [B(0.10, h, 0.10, sx * (w / 2 - 0.03), 0, sz * (p / 2 - 0.03), 0, H(d), r=0.02, seg=1) for sx in (-1, 1) for sz in (-1, 1)]
        for s in (-1, 1):
            if motif == 0: q += [B(0.13, h - 0.20, 0.03, -0.55 + 0.275 * k, 0.10, s * (p / 2 + 0.005), 0, H(d), r=0.008, seg=1) for k in range(5)]
            elif motif == 1: q += [Cy(0.12, 0.12, 0.03, 0, 0, 0, 0, H(d), 12, M=T(-0.5 + 0.5 * k, 0.33 + 0.34 * (k % 2), s * (p / 2 + 0.018) - 0.015) @ Rx(90)) for k in range(3)]
            else: q.append(St(0.30, 0, 0, 0, 0, H(d), 0.02, M=T(0, h * 0.5, s * (p / 2 + 0.012)) @ Ry(0 if s > 0 else 180)))
        return incline(q, T(x, y0, z) @ Ry(Q.uniform(-1.6, 1.6)))
    piles = [(-2.0, ["#E8566A", "#F6B84A"], ["#6CC9AD"]), (-0.1, ["#5B9BE0", "#F58FA8"], ["#FFD35C", "#8F7EE6"]), (1.8, ["#6CC9AD", "#E9803A"], ["#8CC4F4"])]; k = 0
    for x, bas, haut in piles:
        for j, c in enumerate(bas): ms += conteneur(x, y, (-0.86, 0.86)[j], c, "#FFF6E2", k % 3); k += 1
        for j, c in enumerate(haut): ms += conteneur(x, y + 1.03, (-0.86, 0.86)[j] if len(haut) == 2 else 0.62 * (-1) ** k, c, "#FFF6E2", k % 3); k += 1
    ms += caisse_(3.45, y + 0.10, 0.55, 0.70, 0.60, "#E8566A", 20) + caisse_(3.40, y + 0.10, -0.50, 0.62, 0.54, "#6CC9AD", -12) + tonneau_(4.25, y + 0.26, 0.30) + tonneau_(4.30, y + 0.26, -0.35, "#4C8FC4") + sac_(4.95, y + 0.42, 0.05, "#E9D6AE", 60)
    # le chateau, a l'arriere : deux etages, et la passerelle vitree
    def cabine(x0, x1, w, y0, hh, c=WHITE): return B(x1 - x0, hh, w, (x0 + x1) / 2, y0, 0, 0, c, r=0.16, seg=2)
    ms += [cabine(-6.35, -3.35, 3.30, y, 1.62), cabine(-6.60, -3.05, 3.75, y + 1.60, 0.12, H("#E9803A")), cabine(-5.95, -3.55, 2.70, y + 1.72, 1.36, H("#FFF6E2")), cabine(-6.25, -3.15, 3.25, y + 3.06, 0.13, H("#E9803A"))]
    for z in (-0.86, 0.0, 0.86): ms += incline([B(0.74, 0.56, 0.05, 0, 0, 0, 0, FER, r=0.05), B(0.62, 0.44, 0.03, 0, 0.06, 0.02, 0, VITRE, r=0.03, glow=1.0)], T(-3.56, y + 2.16, z) @ Ry(90))
    for s in (-1, 1):
        ms += incline([B(1.50, 0.50, 0.05, 0, 0, 0, 0, FER, r=0.05), B(1.38, 0.38, 0.03, 0, 0.06, 0.02, 0, VITRE, r=0.03, glow=1.0)], T(-4.75, y + 2.20, s * 1.355) @ Ry(0 if s > 0 else 180))
        for x in (-5.65, -4.85, -4.05): ms += incline([La([(0, 0), (0.17, 0), (0, 0.02)], 0, 0, 0, 0, VITRE, 14, glow=1.0), La([(0.17, 0), (0.22, 0), (0.225, 0.03), (0.17, 0.035)], 0, 0, 0, 0, GOLD, 14)], T(x, y + 0.92, s * 1.655) @ Ry(0 if s > 0 else 180) @ Rx(90))
    ms += incline(bouee(), T(-3.33, y + 0.90, 1.12) @ Ry(90) @ S(0.75)) + incline(bouee(), T(-3.33, y + 0.90, -1.12) @ Ry(90) @ S(0.75)) + incline([B(0.60, 1.16, 0.05, 0, 0, 0, 0, H("#2F7F86"), r=0.06), Sp(0.035, 0.035, 0.03, 0.20, 0.55, 0.04, 0, GOLD, 8, 6)], T(-3.33, y + 0.05, 0) @ Ry(90))
    # le chapeau melon, qui fume
    yy = y + 3.19; mel = [La([(0.62, 0), (0.60, 0.55), (0.64, 0.95)], 0, 0, 0, 0, H("#FFF6E2"), 22), La([(0.62, 0.62), (0.645, 0.62), (0.645, 0.80), (0.62, 0.80)], 0, 0, 0, 0, H("#E8566A"), 22), La([(0.60, 0.92), (0.98, 0.84), (1.06, 0.92), (1.02, 1.00), (0.74, 0.98), (0.73, 1.30), (0.62, 1.58), (0.36, 1.72), (0.30, 1.72), (0.28, 1.60), (0, 1.60)], 0, 0, 0, 0, H("#3F3A5E"), 26), La([(0.735, 1.0), (0.755, 1.0), (0.755, 1.14), (0.735, 1.14)], 0, 0, 0, 0, H("#F6B84A"), 26)]
    ms += incline(mel, T(-5.15, yy, 0) @ Rz(4))
    # le mat de charge et sa guirlande
    ms += [Cy(0.10, 0.06, 5.0, 3.0, y - 0.1, 0, 0, WOOD, 9), Tu([(3.0, y + 1.1, 0), (0.9, y + 3.6, 0)], 0.05, 0, WOOD_L, 7, n=2), Tu([(3.0, y + 4.6, 0), (0.95, y + 3.6, 0)], 0.014, 0, CORDE, 4, n=2), Tu([(0.95, y + 3.55, 0), (0.95, y + 2.55, 0)], 0.014, 0, CORDE, 4, n=2), Sp(0.07, 0.09, 0.07, 0.95, y + 2.50, 0, 0, FER, 8, 6), Sp(0.09, 0.09, 0.09, 3.0, y + 4.95, 0, 0, GOLD, 10, 7)]
    cs = ("#FF8D78", "#FFD166", "#8DCFB0", "#8CC4F4", "#C9A2F5")
    for A, C in (((7.6, 2.75, 0), (3.0, y + 4.75, 0)), ((3.0, y + 4.75, 0), (-4.2, y + 3.4, 0))):
        A, C = np.array(A), np.array(C); L = np.linalg.norm(C - A); f = lambda t: A + (C - A) * t - np.array([0, 0.06 * L * np.sin(PI * t), 0]); ms.append(Tu([f(t) for t in np.linspace(0, 1, 11)], 0.013, 0, CORDE, 4))
        for i, t in enumerate(np.arange(0.5, L - 0.3, 0.70)):
            for d in (1, -1): q = Ex([(-0.17, 0), (0.17, 0), (0, -0.34)] if d > 0 else [(-0.17, 0), (0, -0.34), (0.17, 0)], 0.012, 0, 0, 0, 0, H(cs[i % 5]), 0.0); q.transform(T(*f(t / L))); ms.append(q); break
    ms += [St(0.34, 0, 0, 0, 0, GOLD, 0.05, M=T(5.75, 1.34, s * (demi(5.6) * larg(0.82) + 0.03)) @ Ry(biais(5.6, s))) for s in (-1, 1)]
    ms += [Cy(0.045, 0.04, 1.3, -7.0, 1.5, 0, 0, WOOD_L, 7), Sp(0.07, 0.07, 0.07, -7.0, 2.85, 0, 0, GOLD, 8, 6), B(0.02, 0.42, 0.72, -7.0, 2.30, -0.40, 0, H("#E8566A"), r=0.008, seg=1), St(0.13, 0, 0, 0, 0, WHITE, 0.03, M=T(-7.0, 2.51, -0.40) @ Ry(90))]
    return ms


def planche_embarquement():
    """La planche entre le bateau et le quai : 1 m de long, on l'etire a la bonne mesure."""
    return [B(0.92, 0.06, 1.0, 0, -0.03, 0, 0, WOOD_L, r=0.01, seg=1)] + [B(0.92, 0.03, 0.05, 0, 0.03, -0.42 + 0.21 * k, 0, WOOD_D, r=0.008, seg=1) for k in range(5)]


def passerelle():
    """Un metre de passerelle, de la plage au quai : on en met autant qu'il en faut."""
    ms = [B(1.72, 0.075, 0.232, 0, -0.075, -0.375 + 0.25 * k, 0, WOOD_L * (0.90 + 0.05 * (k % 3)), r=0.012, seg=1) for k in range(4)] + [B(0.13, 0.13, 1.0, s * 0.70, -0.20, 0, 0, WOOD_D, r=0.015, seg=1) for s in (-1, 1)]
    ms += [Cy(0.055, 0.06, 0.62, s * 0.80, -0.08, 0, 0, WOOD_D, 8) for s in (-1, 1)] + [Cy(0.07, 0.065, 0.04, s * 0.80, 0.53, 0, 0, CREAM, 8) for s in (-1, 1)]
    ms += [Tu([(s * 0.80, 0.46 - 0.10 * np.sin(PI * (t + 0.5)) if t < 0 else 0.46 - 0.10 * np.sin(PI * (0.5 - t)), t) for t in np.linspace(-0.5, 0.5, 7)], 0.020, 0, CORDE, 5, caps=False) for s in (-1, 1)]
    return ms


def pilots(): return [Cy(0.13, 0.15, 3.4, s * 0.70, -3.55, 0, 0, WOOD_D, 9) for s in (-1, 1)]


def chantier_mer():
    """Pieux, premieres planches et ponton-grue : le quai se construit. Quatre metres sur trois ; on l'agrandit au besoin."""
    ms = [Cy(0.15, 0.17, 3.6 + 0.5 * ((i + j) % 2), x, -3.0, z, 0, WOOD_D, 10) for i, x in enumerate((-3.4, -1.15, 1.15, 3.4)) for j, z in enumerate((-1.6, 1.6))] + [B(7.2, 0.16, 0.18, 0, -0.27, z, 0, WOOD_D, r=0.02, seg=1) for z in (-1.6, 1.6)]
    ms += [B(0.37, 0.085, 3.7, -3.4 + 0.40 * i, -0.085, 0, 0, WOOD_L * Q.uniform(0.9, 1.03), r=0.012, seg=1) for i in range(9)] + [B(0.37, 0.085, 3.7, 0.55 + 0.52 * i, -0.075 + 0.02 * i, 0, 0, WOOD_L * Q.uniform(0.9, 1.03), r=0.012, seg=1, M=Ry(7 * (-1) ** i)) for i in range(2)]
    ms += caisse_(-2.5, 0, -0.9, 0.62, 0.52, "#FFD166", 12) + [Tu([(-3.2, 0.08 + 0.10 * k, 0.5 + 0.12 * k), (-0.6, 0.08 + 0.10 * k, 0.7 + 0.12 * k)], 0.07, 0, WOOD, 8, n=2) for k in range(3)]
    ms += [B(0.07, 0.95, 0.07, -1.0, 0, 1.75, 0, WOOD, r=0.014), B(0.86, 0.46, 0.05, -1.0, 0.66, 1.80, 0, H("#FFD166"), r=0.03, seg=2)] + incline([Tu([(0, -0.13, 0), (0, 0.10, 0)], 0.024, 0, WOOD, 6, n=2), B(0.19, 0.085, 0.05, 0, 0.07, 0, 0, FER, r=0.02)], T(-1.0, 0.89, 1.84) @ Rz(-32))
    # le ponton-grue
    ms += incline([B(2.5, 0.46, 1.9, 0, -0.95, 0, 0, H("#E9803A"), r=0.10, seg=2), B(2.3, 0.05, 1.7, 0, -0.49, 0, 0, WOOD_L, r=0.01), B(0.80, 0.90, 0.80, -0.55, -0.45, 0, 0, H("#FFD35C"), r=0.09, seg=2), B(0.52, 0.34, 0.02, -0.55, 0.0, 0.41, 0, VITRE, r=0.02, glow=1.0), Tu([(-0.2, 0.30, 0), (1.9, 2.55, 0)], 0.085, 0, H("#E9803A"), 8, n=2), Tu([(1.88, 2.50, 0), (1.88, 1.30, 0)], 0.016, 0, CORDE, 5, n=2), Sp(0.07, 0.09, 0.07, 1.88, 1.26, 0, 0, FER, 8, 6), Tu([(1.35, 1.10, 0.25), (2.40, 1.10, -0.25)], 0.10, 0, WOOD, 9, n=2), Tu([(1.88, 1.24, 0), (1.62, 1.10, 0.13)], 0.012, 0, CORDE, 4, n=2), Tu([(1.88, 1.24, 0), (2.14, 1.10, -0.13)], 0.012, 0, CORDE, 4, n=2)], T(2.9, 0, -3.1) @ Ry(118))
    return ms


b.LISTE.clear(); b.LISTE["quai_cargo"] = quai
b.COULEURS["quai_cargo"] = [["#FFCB3D", "#FFF4E2", "#2F7F86"], ["#E8566A", "#EAF2F6", "#FFD35C"], ["#6CC9AD", "#F6ECFA", "#6E5FC0"]]


def fiche_quai():
    """Ce que le jeu doit savoir : il se pose sur l'eau, on marche dessus, et voici ce qui arrete les pas."""
    p = os.path.join(ROOT, "data/batiments_points.json"); d = json.load(open(p, encoding="utf-8"))
    d["quai_cargo"].update(ouvert=True, eau=0.85, passerelle=0.0, degage=[0.0, -5.6, 8.0, 3.1], seuil=[0.0, 1.75], planchers=[[0, 0, 4.9, 2.55, 0]],
                           obstacles=[[3.10, 0.72, 1.36, 1.16], [-3.75, 0.10, 0.56, 0.56], [-2.6, 1.66, 0.75, 0.48], [1.02, 1.80, 0.40, 0.22]], ronds=[[-1.62, 1.12, 0.27], [-1.55, 2.05, 0.12], [1.95, -2.10, 0.12], [-3.1, -2.18, 0.17], [0.3, -2.18, 0.17], [3.4, -2.18, 0.17], [4.42, -1.2, 0.40], [-3.6, 2.02, 0.24]])
    json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)


def pieces():
    out = {}
    for k, f, sol in (("cargo", cargo, None), ("passerelle", passerelle, None), ("pilots", pilots, None), ("planche", planche_embarquement, None), ("chantier_mer", chantier_mer, None)):
        m = merge(f(), "objet"); vertex_ao([m], 20, 0.9, 0.75, ground=sol); g = m.uv2[:, 1] > 0.4; m.c[g, 3] = 1; m.uv2[:, 0] = 0; out[k] = m
    st = save_static(os.path.join(ROOT, "assets/models/ouvrages.glb"), out); print("ouvrages.glb", st)


if __name__ == "__main__":
    quoi = sys.argv[1:] or ["quai", "pieces"]
    if "quai" in quoi: b.main(["quai_cargo"]); fiche_quai()
    if "pieces" in quoi: pieces()
