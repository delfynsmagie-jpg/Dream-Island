"""L'aeroport : il flotte contre le rivage, sur de grosses bouees. Une piste, une tour, un hall coiffe d'un casque d'aviateur, une aire
pour l'helicoptere. Avec lui, tout ce qui vole : l'avion, l'helicoptere, les anneaux, les ballons, les colis et leurs cibles.

L'avant (+z) regarde l'ile, la piste court cote large. Sorties : assets/models/bat_aeroport.glb, vol.glb, aeroport_salle.glb, et la
fiche dans data/batiments_points.json.  Usage : python tools/art/aeroport.py [dehors|vol|salle]
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import batiments as b  # noqa: E402
from batiments import *  # noqa: E402,F403
from batiments import B, Cy, Sp, Tu, Ex, St, La, H, T, Rx, Ry, Rz, S, WOOD, WOOD_L, WOOD_D, CREAM, GOLD, METAL, LEAF, PI  # noqa: E402,F401
from ouvrages import caisse_, tonneau_, WHITE, FER, VITRE, CORDE  # noqa: E402

RX, RZ = 9.6, 4.7
CUIR = H("#A8653E"); CUIR_F = H("#7C4629"); PISTE = H("#76719C"); BLEU = H("#5B9BE0"); CORAIL = H("#F0705E"); MIEL = H("#FFC94D"); DALLE_ = H("#EFE8F0")
PZ = -2.85                            # le milieu de la piste
HALL = (-5.6, 0.95)                   # le milieu du hall
TOUR = (-1.95, 0.75)
HELI = (6.95, 1.75)


def plat(w, d, x, y, z, c, r=0.0): return B(w, 0.02, d, x, y, z, 0, c, r=r, seg=1)


def disque(r0, r1, x, y, z, c, n=36): return La([(r0, 0), (r1, 0), (r1, 0.012), (r0, 0.012)] if r0 > 0 else [(r1, 0), (r1, 0.012), (0, 0.012)], x, y, z, 0, c, n)


def casque(rx, rz, h):
    """Le casque de cuir du pilote : la calotte et ses coutures, les oreillettes qui pendent, et les grosses lunettes relevees sur le front."""
    ms = [dome(rx, rz, h, 0.02, e=2.5, seg=34)]
    for a in (0, PI / 2, PI, 3 * PI / 2): ms.append(Tu([(np.sin(a) * rx * 1.01 * np.cos(t) ** 0.8, 0.02 + h * 1.005 * np.sin(t) ** 0.8, np.cos(a) * rz * 1.01 * np.cos(t) ** 0.8) for t in np.linspace(0.03, PI / 2, 12)], 0.035, 0, CUIR_F, 6))
    ms.append(La([(1.0, -0.02), (1.05, 0.0), (1.055, 0.16), (1.0, 0.20)], 0, 0, 0, 0, CUIR_F, seg=36, rx=rx, rz=rz))
    for s in (-1, 1): ms += incline([Sp(0.16, 0.62, 0.52, 0, -0.16, 0, 0, CUIR, 14, 10), Sp(0.09, 0.34, 0.30, s * 0.10, -0.14, 0, 0, H("#F3E2C0"), 12, 8), B(0.07, 0.70, 0.15, s * 0.02, -1.02, 0.05, 0, CUIR_F, r=0.02), Cy(0.06, 0.06, 0.05, 0, 0, 0, 0, GOLD, 10, M=T(s * 0.03, -0.92, 0.05) @ Rz(90))], T(s * rx * 1.02, 0.05, 0.05) @ Rz(s * 7))
    # les lunettes
    band = [Tu([(np.sin(a) * rx * 1.045, 0.50 + 0.10 * np.cos(a), np.cos(a) * rz * 1.045) for a in np.linspace(-PI / 2 - 0.5, PI / 2 + 0.5, 25)], 0.085, 0, H("#4A4766"), 7)]
    for s in (-1, 1):
        band += incline([La([(0, 0), (0.42, 0), (0.44, 0.05), (0, 0.13)], 0, 0, 0, 0, VITRE, 26, glow=1.0), La([(0.42, -0.06), (0.56, -0.05), (0.57, 0.09), (0.46, 0.13), (0.41, 0.07)], 0, 0, 0, 0, GOLD, 26), Tu([(-0.20, 0.13, -0.16), (0.02, 0.15, -0.24)], 0.028, 0, WHITE, 6, n=2)], T(s * 0.56, 0.66, rz * 1.03) @ Ry(s * 14) @ Rx(74))
    return ms + band + [B(0.26, 0.10, 0.10, 0, 0.62, rz * 1.09, 0, GOLD, r=0.03)]


def aeroport():
    ms = [B(2 * RX, 0.26, 2 * RZ, 0, -0.26, 0, 0, DALLE_, r=0.05, seg=1), B(2 * RX + 0.16, 0.12, 2 * RZ + 0.16, 0, -0.34, 0, 0, CORAIL, r=0.04, seg=1)]
    # les grosses bouees qui le portent
    for i, x in enumerate(np.linspace(-RX + 0.9, RX - 0.9, 8)):
        for z in (-RZ + 0.25, RZ - 0.25): ms.append(Sp(0.92, 0.50, 0.92, x, -0.78, z, 0, CORAIL if i % 2 else WHITE, 16, 10))
    for i, z in enumerate((-2.2, 0, 2.2)):
        for x in (-RX + 0.2, RX - 0.2): ms.append(Sp(0.92, 0.50, 0.92, x, -0.78, z, 0, WHITE if i % 2 else CORAIL, 16, 10))
    # la piste
    ms += [plat(2 * RX - 0.3, 3.25, 0, 0.0, PZ, PISTE), plat(2 * RX - 0.3, 0.09, 0, 0.012, PZ - 1.48, WHITE), plat(2 * RX - 0.3, 0.09, 0, 0.012, PZ + 1.48, WHITE)] + [plat(1.05, 0.17, x, 0.012, PZ, WHITE) for x in np.arange(-6.0, 6.1, 2.0)]
    ms += [plat(1.0, 0.22, s * (RX - 1.0), 0.012, PZ + d, WHITE) for s in (-1, 1) for d in (-1.05, -0.63, -0.21, 0.21, 0.63, 1.05)]
    for x in np.arange(-RX + 0.6, RX, 2.1):
        for z in (PZ - 1.70, PZ + 1.74): ms += [Cy(0.07, 0.08, 0.06, x, 0, z, 0, FER, 9), Sp(0.065, 0.075, 0.065, x, 0.08, z, 0, H("#FFE7A0"), 10, 7, glow=1.0)]
    # l'allee, des dalles un peu plus roses, jusqu'a la porte
    ms += [plat(1.18, 1.18, x, 0.0, z, H("#F6D9CF") * q) for x, z, q in ((0.9, 4.05, 1.0), (0.9, 2.85, 0.96), (-0.3, 3.45, 0.98), (-1.5, 3.45, 1.0), (-2.7, 3.45, 0.96), (-3.9, 3.45, 1.0), (-5.1, 3.45, 0.98))]
    # l'aire de l'helicoptere
    hx, hz = HELI; ms += [disque(0, 2.12, hx, 0.0, hz, H("#5F5A8A")), disque(1.80, 1.95, hx, 0.013, hz, MIEL)] + [plat(0.24, 1.60, hx + s * 0.52, 0.014, hz, WHITE) for s in (-1, 1)] + [plat(0.84, 0.24, hx, 0.014, hz, WHITE)]
    for k in range(8): a = k * PI / 4 + 0.39; ms += [Cy(0.06, 0.07, 0.05, hx + np.cos(a) * 2.24, 0, hz + np.sin(a) * 2.24, 0, FER, 8), Sp(0.055, 0.06, 0.055, hx + np.cos(a) * 2.24, 0.07, hz + np.sin(a) * 2.24, 0, H("#9BF0C8"), 9, 6, glow=1.0)]
    # la place de l'avion
    ms += [Tu([(2.9 + np.sin(a) * 2.0, 0.012, 1.15 + np.cos(a) * 1.55) for a in np.linspace(0, 2 * PI, 41)], 0.03, 0, MIEL, 4, caps=False)]
    # le hall
    rx, rz, h = 2.72, 1.60, 2.20; X, Z = HALL
    hall = corps(rx, rz, h, fen=((-40, 31), (40, 32), (108, 33), (-108, 34), (180, 35)), seed=41) + incline(casque(rx * 1.02, rz * 1.05, 1.55), T(0, h - 0.10, -0.02) @ Rx(-3)) + lanterne(-1.02, 1.60, rz + 0.22)
    ms += incline(hall, T(X, 0, Z))
    # la tour de controle
    x, z = TOUR; ht = 3.35; tour = [La([(1.0, 0), (1.0, 0.16), (0.90, 0.20), (0.84, 0.4), (0.74, ht), (0, ht)], 0, 0, 0, 2, None, 22)] + [La([(0.862 - 0.030 * k, 0), (0.876 - 0.030 * k, 0.02), (0.862 - 0.030 * k, 0.30), (0.85 - 0.030 * k, 0.30)], 0, 0.62 + 0.86 * k, 0, 3, None, 22) for k in range(3)]
    tour += [La([(0.72, 0), (1.22, 0.22), (1.26, 0.30), (0, 0.30)], 0, ht - 0.08, 0, 0, CREAM, 26)] + [La([(1.00, 0), (1.10, 0.92), (0, 0.92)], 0, ht + 0.22, 0, 0, VITRE, 26, glow=1.0)] + [Tu([(np.sin(a) * 1.02, ht + 0.22, np.cos(a) * 1.02), (np.sin(a) * 1.125, ht + 1.15, np.cos(a) * 1.125)], 0.042, 0, CREAM, 6, n=2) for a in np.linspace(0, 2 * PI, 11)[:-1]]
    tour += [La([(1.32, 0), (1.36, 0.07), (1.12, 0.16), (0.0, 0.18)], 0, ht + 1.12, 0, 0, CREAM, 26)] + [dome(0.98, 0.98, 0.62, ht + 1.26, e=2.0, seg=26, zone=3), Cy(0.05, 0.05, 0.16, 0, ht + 1.86, 0, 0, FER, 8), Sp(0.09, 0.09, 0.09, 0, ht + 2.06, 0, 0, GOLD, 10, 7)] + [incline([Sp(0.44, 0.035, 0.12, 0.40, 0, 0, 0, q, 12, 6)], T(0, ht + 2.02, 0) @ Ry(a) @ Rz(5))[0] for a, q in ((20, CORAIL), (200, MIEL))]
    tour += [Tu([(np.sin(a) * 1.21, ht + 0.62, np.cos(a) * 1.21) for a in np.linspace(0, 2 * PI, 33)], 0.022, 0, FER, 5, caps=False)] + [Tu([(np.sin(a) * 1.21, ht + 0.20, np.cos(a) * 1.21), (np.sin(a) * 1.21, ht + 0.62, np.cos(a) * 1.21)], 0.016, 0, FER, 5, n=2) for a in np.linspace(0, 2 * PI, 13)[:-1]]
    tour += [Cy(0.018, 0.012, 0.95, 0.62, ht + 1.62, -0.30, 0, FER, 6), Sp(0.045, 0.045, 0.045, 0.62, ht + 2.58, -0.30, 0, CORAIL, 8, 6, glow=1.0)] + incline([B(0.52, 1.05, 0.05, 0, 0, 0, 0, WOOD_D, r=0.05), B(0.42, 0.93, 0.04, 0, 0.04, 0.02, 3, None, r=0.05), Sp(0.03, 0.03, 0.03, 0.13, 0.52, 0.06, 0, GOLD, 8, 6)], T(0, 0.02, 0.90))
    ms += incline(tour, T(x, 0, z))
    # la manche a air, les bidons, les valises, un banc
    man = [Cy(0.12, 0.14, 0.10, 0, 0, 0, 0, FER, 12), Cy(0.045, 0.040, 2.75, 0, 0.05, 0, 0, WHITE, 9), Sp(0.07, 0.07, 0.07, 0, 2.84, 0, 0, GOLD, 9, 7)]
    for k in range(5): r0, r1 = 0.24 - 0.030 * k, 0.21 - 0.030 * k; man.append(La([(r0, 0), (r1, 0.30), (r1 - 0.02, 0.30), (r0 - 0.02, 0)], 0, 0, 0, 0, CORAIL if k % 2 == 0 else WHITE, 16, M=T(0.06 + 0.29 * k, 2.66 - 0.05 * k * k * 0.35, 0) @ Rz(-90 - 5 * k)))
    ms += incline(man, T(4.35, 0, 4.15) @ Ry(18))
    ms += tonneau_(-0.35, 0, 1.55, "#5B9BE0", 0.24, 0.62) + tonneau_(-0.40, 0, 1.02, "#F0705E", 0.24, 0.62) + caisse_(-8.85, 0, 1.70, 0.70, 0.58, "#FFC94D", 14) + caisse_(-8.80, 0.58, 1.72, 0.52, 0.44, "#6CC9AD", -12)
    for x, z, w, hh, d, c, r in ((-3.55, 3.95, 0.50, 0.40, 0.20, "#E8566A", 12), (-3.62, 3.66, 0.40, 0.52, 0.20, "#5B9BE0", -6), (-3.10, 4.05, 0.34, 0.28, 0.18, "#F6B84A", 30)): ms += incline([B(w, hh, d, 0, 0, 0, 0, H(c), r=0.05), B(w * 1.01, 0.03, d * 1.01, 0, hh * 0.30, 0, 0, H(c) * 0.75, r=0.01, seg=1), B(w * 1.01, 0.03, d * 1.01, 0, hh * 0.66, 0, 0, H(c) * 0.75, r=0.01, seg=1), Tu([(-0.09, hh, 0), (-0.08, hh + 0.08, 0), (0.08, hh + 0.08, 0), (0.09, hh, 0)], 0.018, 0, CUIR_F, 6)], T(x, 0, z) @ Ry(r))
    ms += incline([B(1.10, 0.06, 0.34, 0, 0.36, 0, 0, WOOD_L, r=0.02), B(1.10, 0.30, 0.05, 0, 0.48, -0.17, 0, WOOD_L, r=0.02)] + [B(0.07, 0.36, 0.30, k * 0.44, 0, 0, 0, FER, r=0.02) for k in (-1, 1)], T(-7.55, 0, 3.55) @ Ry(8))
    # le bord, cote ile : des poteaux et une corde, sauf devant la passerelle
    P = [x for x in np.linspace(-RX + 0.2, RX - 0.2, 14) if not -0.4 < x < 2.2]
    for x in P: ms += [Cy(0.055, 0.06, 0.58, x, 0, RZ - 0.14, 0, WHITE, 8), Sp(0.075, 0.075, 0.075, x, 0.60, RZ - 0.14, 0, CORAIL, 9, 7)]
    for u, v in zip(P[:-1], P[1:]):
        if v - u < 2.0: ms.append(Tu([(u + (v - u) * t, 0.50 - 0.11 * np.sin(PI * t), RZ - 0.14) for t in np.linspace(0, 1, 7)], 0.018, 0, CORDE, 5))
    return ms, dict(taille=[RX, RZ], lum=[[X - 1.02, 1.6, Z + 1.95], [HELI[0], 0.6, HELI[1]], [0.9, 1.6, 4.2], [2.9, 0.8, -1.0]])


def fiche():
    p = os.path.join(ROOT, "data/batiments_points.json"); d = json.load(open(p, encoding="utf-8")); X, Z = HALL
    d["aeroport"].update(eau=0.85, passerelle=0.9, porte=[X, Z + 1.72], seuil=[X, Z + 2.45], planchers=[[0, 0, RX, RZ, 0]], sansmur=True,
                         obstacles=[[X, Z, 2.80, 1.68], [-8.82, 1.70, 0.42, 0.36], [-7.55, 3.55, 0.60, 0.24], [-3.42, 3.85, 0.42, 0.30]], ronds=[[TOUR[0], TOUR[1], 0.98], [-0.37, 1.28, 0.42], [4.35, 4.15, 0.14]],
                         avion=[2.9, 1.15, 180], heli=[HELI[0], HELI[1], 90], piste=[0.0, PZ],
                         allees=[[[0.9, 5.3], [0.9, 4.2], [0.2, 3.4], [-1.2, 3.1], [-2.4, 3.09], [-3.42, 3.09], [-4.4, 3.1], [-5.6, 3.4]]])      # de la passerelle a la porte, entre le hall et les valises
    json.dump(d, open(p, "w", encoding="utf-8"), ensure_ascii=False, indent=1)


# ------------------------------------------------------------------------------------------------ ce qui vole
def fuselage(P, zone=1, c=None, seg=22):
    """Un corps rond le long de z : liste de (z, hauteur du centre, demi-largeur, demi-hauteur)."""
    V = []; n = len(P)
    for z, y, w, h in P:
        for k in range(seg): a = 2 * PI * k / seg; V.append((np.sin(a) * w, y + np.cos(a) * h, z))
    F_ = []
    for i in range(n - 1):
        for k in range(seg): a, q, r_, s_ = i * seg + k, i * seg + (k + 1) % seg, (i + 1) * seg + (k + 1) % seg, (i + 1) * seg + k; F_ += [(a, q, r_), (a, r_, s_)]
    m = Mesh(np.array(V, float), np.array(F_)); m.recompute_normals()
    cen = np.repeat([[0, p[1], p[0]] for p in P], seg, 0)
    if np.mean(np.sum(m.n * (m.v - cen), 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.color(col(zone, c)); return z2(m, zone)


def aile(l, d, y, z, zone=2, ep=0.055, fleche=0.0, diedre=0.0, c=None):
    """Une aile aux bouts ronds, un peu relevee."""
    ms = []
    for s in (-1, 1):
        P = [(0, -d / 2), (l / 2 - d * 0.42, -d / 2 - fleche)] + [(l / 2 - d * 0.42 + np.sin(a) * d * 0.42, -np.cos(a) * d / 2 - fleche) for a in np.linspace(0.2, PI - 0.2, 9)] + [(l / 2 - d * 0.42, d / 2 - fleche), (0, d / 2)]
        q = Ex([(x * s, -zz) for x, zz in P][::(1 if s < 0 else -1)], ep, 0, 0, 0, zone, c, 0.02, M=Rx(-90)); q.transform(T(0, y, z) @ Rz(s * diedre)); ms.append(q)
    return ms


def avion():
    """Un petit biplan tout rond. L'avant vers +z, les roues a zero."""
    ms = [fuselage([(1.22, 0.92, 0.30, 0.30), (1.16, 0.92, 0.42, 0.42), (0.80, 0.92, 0.48, 0.48), (0.30, 0.92, 0.47, 0.47), (-0.40, 0.92, 0.42, 0.42), (-1.05, 0.98, 0.26, 0.27), (-1.62, 1.05, 0.12, 0.14), (-1.72, 1.06, 0.03, 0.05)])]
    ms += [fuselage([(1.21, 0.92, 0.435, 0.435), (1.05, 0.92, 0.485, 0.485), (0.86, 0.92, 0.492, 0.492), (0.84, 0.92, 0.47, 0.47)], 3), La([(0, 0), (0.32, 0.0), (0.30, 0.03), (0, 0.04)], 0, 0, 0, 0, FER, 20, M=T(0, 0.92, 1.20) @ Rx(90))]
    # le poste : un rebord de cuir, le siege, le pare-brise
    ms += [incline([La([(0.30, 0), (0.37, 0.0), (0.385, 0.05), (0.34, 0.075), (0.30, 0.04)], 0, 0, 0, 0, CUIR_F, 24, rx=1.0, rz=1.18)], T(0, 1.33, -0.16) @ Rx(2))[0], La([(0, 0), (0.30, 0), (0.30, 0.012), (0, 0.012)], 0, 1.345, -0.16, 0, H("#3A3550"), 24, rx=1.0, rz=1.18)]
    ms += incline([Ex([(-0.27, 0), (0.27, 0), (0.22, 0.24), (0, 0.29), (-0.22, 0.24)], 0.02, 0, 0, 0, 0, H("#D7F2FF"), 0.006), Tu([(-0.27, 0, 0), (-0.22, 0.24, 0), (0, 0.29, 0), (0.22, 0.24, 0), (0.27, 0, 0)], 0.018, 0, GOLD, 6)], T(0, 1.35, 0.30) @ Rx(-28))
    # la place du passager, derriere : le meme rebord de cuir, un peu plus petit, et son petit pare-brise
    ms += [incline([La([(0.25, 0), (0.315, 0.0), (0.330, 0.05), (0.29, 0.075), (0.25, 0.04)], 0, 0, 0, 0, CUIR_F, 22, rx=1.0, rz=1.16)], T(0, 1.255, -0.86) @ Rx(7))[0], incline([La([(0, 0), (0.255, 0), (0.255, 0.012), (0, 0.012)], 0, 0, 0, 0, H("#3A3550"), 22, rx=1.0, rz=1.16)], T(0, 1.268, -0.86) @ Rx(7))[0]]
    ms += incline([Ex([(-0.21, 0), (0.21, 0), (0.17, 0.17), (0, 0.21), (-0.17, 0.17)], 0.018, 0, 0, 0, 0, H("#D7F2FF"), 0.006), Tu([(-0.21, 0, 0), (-0.17, 0.17, 0), (0, 0.21, 0), (0.17, 0.17, 0), (0.21, 0, 0)], 0.015, 0, GOLD, 6)], T(0, 1.32, -0.52) @ Rx(-26))
    # les deux ailes, leurs mats et leurs fils
    ms += aile(3.50, 0.80, 0.60, 0.30, 2, diedre=2.5) + aile(3.90, 0.84, 1.98, 0.42, 2, diedre=1.5)
    for s in (-1, 1):
        for x in (1.28,): ms += [Tu([(s * x, 0.66, 0.30 + d), (s * (x + 0.06), 2.02, 0.42 + d)], 0.032, 0, WOOD, 7, n=2) for d in (-0.24, 0.26)] + [Tu([(s * 0.44, 0.70, 0.36), (s * (x + 0.05), 1.98, 0.42)], 0.008, 0, FER, 4, n=2), Tu([(s * 0.30, 1.96, 0.42), (s * x, 0.66, 0.32)], 0.008, 0, FER, 4, n=2)]
        ms += [Tu([(s * 0.34, 1.24, 0.62), (s * 0.26, 1.97, 0.62)], 0.028, 0, WOOD, 7, n=2), Tu([(s * 0.36, 1.22, 0.24), (s * 0.26, 1.97, 0.26)], 0.028, 0, WOOD, 7, n=2)]
        ms += [St(0.24, 0, 0, 0, 3, None, 0.02, M=T(s * 1.45, 2.055 + 0.012, 0.42) @ Rx(-90)), La([(0, 0), (0.20, 0), (0, 0.012)], 0, 0, 0, 0, WHITE, 18, M=T(s * 0.437, 0.95, -0.50) @ Ry(s * 90) @ Rx(90)), St(0.13, 0, 0, 0, 3, None, 0.012, M=T(s * 0.452, 0.95, -0.50) @ Ry(90 * s))]
    # la queue
    ms += aile(1.42, 0.50, 1.06, -1.46, 2, ep=0.045) + [Ex([(-1.72, 1.04), (-1.20, 1.10), (-1.36, 1.52), (-1.56, 1.66), (-1.76, 1.58), (-1.80, 1.30)][::-1], 0.05, 0, 0, 0, 3, None, 0.015, M=T(0, 0, 0) @ Ry(-90))]
    # le train
    for s in (-1, 1):
        ms += [Tu([(s * 0.26, 0.56, 0.62), (s * 0.55, 0.27, 0.70)], 0.035, 0, FER, 7, n=2), Tu([(s * 0.26, 0.54, 0.30), (s * 0.55, 0.27, 0.68)], 0.026, 0, FER, 6, n=2)] + incline([La([(0.14, -0.06), (0.25, -0.055), (0.27, 0), (0.25, 0.055), (0.14, 0.06)], 0, 0, 0, 0, H("#3A3550"), 18), La([(0, -0.045), (0.15, -0.045), (0.15, 0.045), (0, 0.045)], 0, 0, 0, 0, MIEL, 14)], T(s * 0.60, 0.27, 0.70) @ Rz(90))
    ms += [Tu([(0, 0.92, -1.40), (0, 0.70, -1.56)], 0.026, 0, FER, 6, n=2)] + incline([La([(0, -0.03), (0.085, -0.03), (0.085, 0.03), (0, 0.03)], 0, 0, 0, 0, H("#3A3550"), 12)], T(0, 0.64, -1.60) @ Rz(90))
    ms += [Tu([(s * 0.40, 0.66, 0.96), (s * 0.50, 0.58, 0.60), (s * 0.50, 0.58, 0.20)], 0.035, 0, H("#C98A3A"), 7) for s in (-1, 1)]
    return ms


def helice():
    ms = [Sp(0.15, 0.15, 0.20, 0, 0, 0.03, 3, None, 14, 10)]
    for a in (0, 180): ms += incline([Sp(0.10, 0.46, 0.025, 0, 0.48, 0, 0, WOOD, 12, 8), Sp(0.085, 0.09, 0.028, 0, 0.86, 0, 0, MIEL, 10, 6)], Rz(a) @ Ry(12))
    return ms


def helico():
    """Une grosse bulle, une longue queue et deux patins. L'avant vers +z, les patins a zero."""
    # la cabine est creuse : on voit le pilote (et son passager) derriere les arceaux
    dedans = fuselage([(-0.20, 1.06, 0.02, 0.02), (-0.20, 1.06, 0.52, 0.55), (0.14, 1.04, 0.645, 0.665), (0.40, 1.02, 0.62, 0.64), (0.53, 1.02, 0.585, 0.605)], 0, H("#F3E2C6")); dedans.f = dedans.f[:, ::-1]; dedans.n = -dedans.n
    ms = [dedans, fuselage([(0.53, 1.02, 0.585, 0.605), (0.52, 1.02, 0.61, 0.63), (0.20, 1.04, 0.72, 0.74), (-0.28, 1.08, 0.70, 0.72), (-0.72, 1.18, 0.48, 0.50), (-1.05, 1.28, 0.24, 0.26), (-2.10, 1.42, 0.12, 0.13), (-2.46, 1.46, 0.09, 0.10)])]
    # le nez : un plancher, un tableau de bord, et l'armature de la bulle
    ms += [fuselage([(0.50, 0.62, 0.58, 0.22), (0.86, 0.60, 0.46, 0.17), (1.08, 0.60, 0.20, 0.08), (1.10, 0.60, 0.02, 0.02)], 1), B(0.74, 0.24, 0.12, 0, 0.78, 0.92, 0, FER, r=0.05), Sp(0.07, 0.07, 0.03, -0.18, 0.93, 0.86, 0, VITRE, 10, 7, glow=1.0), Sp(0.07, 0.07, 0.03, 0.02, 0.93, 0.86, 0, MIEL, 10, 7, glow=1.0), Sp(0.05, 0.05, 0.03, 0.20, 0.93, 0.86, 0, CORAIL, 10, 7, glow=1.0)]
    for x in (-0.36, 0.0, 0.36): ms.append(Tu([(x * 1.05, 0.72, 1.00 - abs(x) * 0.35), (x * 1.25, 1.22, 1.10 - abs(x) * 0.5), (x * 1.15, 1.64, 0.80 - abs(x) * 0.4), (x * 0.9, 1.78, 0.36)], 0.024, 0, CREAM, 6))
    ms += [Tu([(np.sin(a) * 0.66, 1.02 + 0.66 * np.cos(a) * 1.12, 0.52) for a in np.linspace(-2.2, 2.2, 21)], 0.045, 3, None, 7), Tu([(np.sin(a) * 0.80 * 0.72, 1.24, 0.42 + np.cos(a) * 0.66) for a in np.linspace(-1.35, 1.35, 13)], 0.022, 0, CREAM, 6)]
    ms += [B(0.46, 0.06, 0.38, 0, 0.405, 0.18, 0, CUIR, r=0.025), B(0.84, 0.46, 0.09, 0, 0.44, -0.09, 0, CUIR, r=0.045), La([(0, 0), (0.20, 0), (0, 0.012)], 0, 0, 0, 0, WHITE, 18, M=T(0.715, 1.10, -0.10) @ Ry(90) @ Rx(90)), St(0.13, 0, 0, 0, 3, None, 0.012, M=T(0.732, 1.10, -0.10) @ Ry(90)), La([(0, 0), (0.20, 0), (0, 0.012)], 0, 0, 0, 0, WHITE, 18, M=T(-0.715, 1.10, -0.10) @ Ry(-90) @ Rx(90)), St(0.13, 0, 0, 0, 3, None, 0.012, M=T(-0.732, 1.10, -0.10) @ Ry(-90))]
    ms += [Cy(0.16, 0.20, 0.16, 0, 1.76, -0.10, 0, FER, 14), Cy(0.055, 0.055, 0.42, 0, 1.86, -0.10, 0, FER, 10), B(0.30, 0.20, 0.62, 0, 1.68, -0.42, 3, None, r=0.08)]
    ms += [Ex([(-2.62, 1.40), (-2.18, 1.46), (-2.34, 1.94), (-2.66, 2.02), (-2.74, 1.78)][::-1], 0.05, 0, 0, 0, 3, None, 0.015, M=Ry(-90)), Ex([(-2.52, 1.44), (-2.26, 1.44), (-2.40, 1.06), (-2.56, 1.08)], 0.04, 0, 0, 0, 3, None, 0.012, M=Ry(-90))] + aile(0.86, 0.30, 1.40, -1.86, 3, ep=0.04)
    for s in (-1, 1):
        ms += [Tu([(s * 0.62, 0.20, 1.12), (s * 0.62, 0.05, 0.92), (s * 0.62, 0.05, 0.0), (s * 0.62, 0.05, -0.92), (s * 0.62, 0.10, -1.05)], 0.045, 0, FER, 8)] + [Tu([(s * 0.36, 0.56, z), (s * 0.62, 0.06, z * 1.15)], 0.032, 0, FER, 7, n=2) for z in (0.46, -0.44)]
    return ms


def rotor():
    ms = [Cy(0.12, 0.14, 0.10, 0, -0.05, 0, 0, FER, 14), Sp(0.10, 0.07, 0.10, 0, 0.07, 0, 0, GOLD, 12, 8)]
    for a in (0, 90, 180, 270): ms += incline([B(1.72, 0.022, 0.17, 1.02, 0, 0, 0, H("#5A5680"), r=0.01, seg=1), B(0.16, 0.024, 0.172, 1.76, 0, 0, 0, MIEL, r=0.01, seg=1)], Ry(a) @ Rx(6))
    return ms


def rotor_queue(): return [Sp(0.06, 0.06, 0.06, 0, 0, 0, 0, GOLD, 9, 7)] + sum((incline([B(0.02, 0.36, 0.085, 0, 0.04, 0, 0, H("#5A5680"), r=0.008, seg=1)], Rx(a)) for a in (0, 120, 240)), [])


def anneau():
    ms = [Tu([(np.cos(a), np.sin(a), 0) for a in np.linspace(0, 2 * PI, 41)], 0.055, 1, None, 10, caps=False), Tu([(np.cos(a) * 0.93, np.sin(a) * 0.93, 0) for a in np.linspace(0, 2 * PI, 41)], 0.018, 0, WHITE, 6, caps=False, glow=1.0)]
    return ms + [St(0.10, 0, 0, 0, 0, WHITE, 0.03, glow=1.0, M=T(np.cos(a), np.sin(a), s * 0.055) @ Rz(np.degrees(a) - 90)) for a in np.linspace(0, 2 * PI, 9)[:-1] for s in (-1, 1)]


def ballon(or_=False):
    ms = [La([(0, -0.62), (0.12, -0.58), (0.36, -0.34), (0.52, 0.0), (0.54, 0.22), (0.44, 0.48), (0.24, 0.63), (0, 0.67)], 0, 0, 0, 1, None, 24), La([(0, -0.70), (0.10, -0.70), (0.03, -0.60), (0, -0.60)], 0, 0, 0, 1, None, 10), Sp(0.07, 0.15, 0.03, -0.26, 0.24, 0.41, 0, WHITE, 10, 7, glow=0.6), Tu([(0, -0.68, 0), (0.05, -0.95, 0.02), (-0.03, -1.20, 0), (0.03, -1.45, 0.01)], 0.010, 0, WHITE, 4)]
    return ms + ([St(0.24, 0, 0, 0, 0, WHITE, 0.03, glow=1.0, M=T(0, 0.10, s * 0.53) @ Ry(0 if s > 0 else 180)) for s in (-1, 1)] if or_ else [])


def nuage_gris():
    g = H("#6F6C93"); ms = [Sp(r, r * 0.80, r * 0.85, x, y, z, 0, g * k, 16, 10) for x, y, z, r, k in ((0, 0, 0, 0.85, 1.0), (-0.85, -0.10, 0.05, 0.58, 0.95), (0.88, -0.08, -0.02, 0.62, 1.05), (0.36, 0.42, 0, 0.55, 1.08), (-0.40, 0.34, 0.02, 0.50, 1.04))]
    for s in (-1, 1): ms += [Sp(0.085, 0.13, 0.05, s * 0.24, 0.06, 0.74, 0, H("#2A2545"), 10, 7), Tu([(s * 0.40, 0.30, 0.70), (s * 0.14, 0.20, 0.78)], 0.030, 0, H("#2A2545"), 6, n=2)]
    ms += [Tu([(-0.15, -0.22, 0.76), (0, -0.16, 0.78), (0.15, -0.22, 0.76)], 0.026, 0, H("#2A2545"), 6)]
    for x in (-0.5, 0.42): ms.append(Ex([(0.10, 0), (-0.12, -0.42), (0.02, -0.40), (-0.08, -0.82), (0.24, -0.30), (0.08, -0.32), (0.24, 0)], 0.05, x, -0.60, 0, 0, MIEL, 0.01, glow=1.0))
    return ms


def colis():
    ms = [B(0.52, 0.42, 0.46, 0, -0.21, 0, 0, H("#D9A066"), r=0.03), B(0.53, 0.43, 0.10, 0, -0.215, 0, 1, None, r=0.01), B(0.10, 0.43, 0.47, 0, -0.215, 0, 1, None, r=0.01)]
    for s in (-1, 1): ms.append(Tu([(0, 0.21, 0), (s * 0.13, 0.32, 0), (s * 0.17, 0.24, 0), (0, 0.21, 0)], 0.022, 1, None, 6))
    # le parachute
    ms += [La([(1.02, 0), (0.98, 0.18), (0.80, 0.42), (0.46, 0.60), (0, 0.66), (0, 0.62), (0.44, 0.56), (0.76, 0.38), (0.94, 0.16), (0.97, 0)], 0, 1.35, 0, 1, None, 8)] + [La([(1.03, -0.01), (0.99, 0.19), (0.81, 0.43), (0.80, 0.42), (0.98, 0.18), (1.02, -0.01)], 0, 1.35, 0, 0, WHITE, 8)]
    return ms + [Tu([(np.sin(a) * 0.99, 1.36, np.cos(a) * 0.99), (np.sin(a) * 0.12, 0.24, np.cos(a) * 0.12)], 0.009, 0, WHITE, 4, n=2) for a in np.linspace(0, 2 * PI, 9)[:-1]]


def cible():
    """Un radeau rond, peint comme une cible, et son fanion."""
    ms = [La([(0, -0.22), (2.55, -0.22), (2.62, -0.02), (2.55, 0.10), (0, 0.10)], 0, 0, 0, 0, WOOD, 34)]
    for r0, r1, c in ((1.75, 2.45, CORAIL), (0.95, 1.75, WHITE), (0.0, 0.95, CORAIL)): ms.append(disque(r0, r1, 0, 0.10, 0, c, 34))
    ms.append(disque(0, 0.30, 0, 0.116, 0, MIEL, 20))
    for k in range(12): a0, a1 = k / 12 * 2 * PI, (k + 1) / 12 * 2 * PI; ms.append(Tu([(np.cos(t) * 2.62, 0.02, np.sin(t) * 2.62) for t in np.linspace(a0, a1, 4)], 0.20, 0, WHITE if k % 2 else CORAIL, 9, caps=False))
    ms += [Cy(0.05, 0.045, 2.5, 0, 0.10, -2.40, 0, WHITE, 8), Sp(0.08, 0.08, 0.08, 0, 2.64, -2.40, 0, GOLD, 9, 7)]
    for d in (1, -1): q = Ex([(0.03, 0), (1.05, -0.30), (0.03, -0.60)][::d], 0.02, 0, 2.55, -2.40, 1, None, 0.004); ms.append(q); break
    return ms


# ------------------------------------------------------------------------------------------------ le hall
def salle():
    """Le hall : 13 m sur 8, trois grandes baies sur la piste, des poutres comme des ailes."""
    W, D = 6.6, 4.4; ms = []
    for i in range(14):
        for j in range(10):
            if (i + j) % 2 == 0: ms.append(B(0.955, 0.03, 0.955, -W + 0.5 + i * 0.955 - 0.05, -0.03, -D + 0.45 + j * 0.955, 0, H("#F7EFE2"), r=0.0, seg=1))
            else: ms.append(B(0.955, 0.03, 0.955, -W + 0.5 + i * 0.955 - 0.05, -0.03, -D + 0.45 + j * 0.955, 0, H("#BFD9F2"), r=0.0, seg=1))
    # le mur du fond et ses baies arrondies
    def mur(x0, x1, y0, y1, z, c=H("#FFF4E0"), ep=0.18): return B(x1 - x0, y1 - y0, ep, (x0 + x1) / 2, y0, z, 0, c, r=0.02, seg=1)
    zf = -D - 0.05; bays = (-4.1, 0.0, 4.1); lw = 1.55
    ms += [mur(-W - 0.1, W + 0.1, 0, 0.72, zf), mur(-W - 0.1, W + 0.1, 3.05, 3.9, zf), B(2 * W + 0.3, 0.16, 0.34, 0, 0.70, zf + 0.05, 0, WOOD_L, r=0.03), B(2 * W + 0.3, 0.26, 0.26, 0, 3.80, zf + 0.04, 0, H("#5B9BE0"), r=0.04), B(2 * W + 0.3, 0.20, 0.24, 0, 0.0, zf + 0.06, 0, WOOD, r=0.03)]
    xs = [-W - 0.1] + sum(([c - lw, c + lw] for c in bays), []) + [W + 0.1]
    ms += [mur(xs[2 * i], xs[2 * i + 1], 0.7, 3.1, zf) for i in range(4)]
    for c in bays:
        ms += [Tu([(c - lw, 0.86, zf + 0.10), (c - lw, 3.02, zf + 0.10), (c + lw, 3.02, zf + 0.10), (c + lw, 0.86, zf + 0.10)], 0.055, 0, WOOD, 7)] + [B(0.07, 2.2, 0.08, c + k * lw / 2, 0.86, zf, 0, WOOD, r=0.01, seg=1) for k in (-1, 0, 1)] + [B(2 * lw, 0.07, 0.08, c, 2.28, zf, 0, WOOD, r=0.01, seg=1)]
    # les cotes, plus bas vers la camera
    for s in (-1, 1):
        ms += [B(0.18, 3.6, 3.4, s * (W + 0.10), 0, -D + 1.65, 0, H("#FFF4E0"), r=0.02, seg=1), B(0.18, 1.05, 4.6, s * (W + 0.10), 0, D - 2.5, 0, H("#FFF4E0"), r=0.02, seg=1), B(0.30, 0.10, 4.7, s * (W + 0.10), 1.03, D - 2.5, 0, WOOD_L, r=0.03, seg=1), B(0.24, 0.18, 2 * D, s * (W + 0.06), 0.0, 0, 0, WOOD, r=0.02, seg=1), B(0.28, 0.14, 3.5, s * (W + 0.10), 3.56, -D + 1.65, 0, H("#5B9BE0"), r=0.03, seg=1)]
    return ms


def comptoir_vol():
    """Le comptoir du pilote : une aile d'avion posee sur deux tonneaux, un globe, la cloche et les billets."""
    ms = aile(3.3, 0.94, 0.94, 0, 2, ep=0.09) + sum((tonneau_(s * 0.98, 0, 0, "#A8653E", 0.34, 0.94) for s in (-1, 1)), []) + [St(0.20, 0, 0, 0, 3, None, 0.02, M=T(s * 1.16, 1.046, 0.02) @ Rx(-90)) for s in (-1, 1)]
    ms += incline([Cy(0.10, 0.12, 0.04, 0, 0, 0, 0, WOOD_D, 14), Cy(0.015, 0.015, 0.08, 0, 0.04, 0, 0, GOLD, 7), Sp(0.17, 0.17, 0.17, 0, 0.27, 0, 0, BLEU, 18, 12), Tu([(np.cos(a) * 0.195, 0.27 + np.sin(a) * 0.195, 0) for a in np.linspace(-1.9, 1.9, 17)], 0.012, 0, GOLD, 5)] + [Sp(0.08, 0.06, 0.05, np.sin(a) * 0.14, 0.27 + yy, np.cos(a) * 0.14, 0, H("#7CC98A"), 9, 6) for a, yy in ((0.3, 0.05), (2.2, -0.04), (4.0, 0.06))], T(0.72, 1.03, -0.12))
    ms += incline([La([(0.10, 0.0), (0.104, 0.01), (0.092, 0.055), (0.055, 0.088), (0, 0.098)], 0, 0, 0, 0, GOLD, 18), Sp(0.02, 0.018, 0.02, 0, 0.112, 0, 0, CORAIL, 8, 6)], T(-0.12, 1.045, 0.18)) + [B(0.34, 0.012, 0.16, -0.72 + 0.02 * k, 1.04 + 0.013 * k, 0.12, 0, H(c), r=0.004, seg=1, M=T(-0.72, 0, 0.12) @ Ry(8 * k - 8) @ T(0.72, 0, -0.12)) for k, c in enumerate(("#F6B84A", "#8CC4F4", "#F58FA8"))]
    return ms


def etabli_meca():
    """L'etabli de Boulonne : un moteur en etoile sur son chevalet, des outils au mur, une helice a reparer."""
    ms = [B(2.3, 0.09, 0.80, 0, 0.82, 0, 0, WOOD_L, r=0.02)] + [B(0.12, 0.82, 0.12, sx * 1.02, 0, sz * 0.30, 0, WOOD_D, r=0.02, seg=1) for sx in (-1, 1) for sz in (-1, 1)] + [B(2.1, 0.06, 0.66, 0, 0.24, 0, 0, WOOD, r=0.02, seg=1), B(2.3, 1.25, 0.07, 0, 0.90, -0.40, 0, H("#7CC7B6"), r=0.03)]
    mo = [Cy(0.17, 0.17, 0.22, 0, 0, 0, 0, FER, 16, M=Rx(90)), Sp(0.10, 0.10, 0.07, 0, 0, 0.24, 0, GOLD, 12, 8)]
    for k in range(7): mo += incline([Cy(0.075, 0.085, 0.20, 0, 0.15, 0.11, 0, H("#B9B4CE"), 11), Cy(0.085, 0.085, 0.03, 0, 0.22, 0.11, 0, FER, 11), Cy(0.085, 0.085, 0.03, 0, 0.29, 0.11, 0, FER, 11), Sp(0.065, 0.035, 0.065, 0, 0.36, 0.11, 0, CORAIL, 9, 6)], Rz(k * 360 / 7))
    ms += incline(mo, T(-0.55, 1.34, -0.06)) + [B(0.40, 0.10, 0.34, -0.55, 0.91, 0, 0, WOOD_D, r=0.02)]
    ms += incline(helice(), T(0.62, 1.0, 0.10) @ Rx(-90) @ Rz(70) @ S(0.8))
    for x, c, k in ((0.10, "#E8566A", 0), (0.32, "#FFC94D", 1), (0.54, "#5B9BE0", 0), (0.76, "#6CC9AD", 1), (0.96, "#E9803A", 0)): ms += incline([B(0.05, 0.30, 0.03, 0, 0, 0, 0, H(c), r=0.015), (B(0.17, 0.08, 0.04, 0, 0.28, 0, 0, FER, r=0.015) if k == 0 else La([(0.035, -0.015), (0.075, -0.015), (0.075, 0.015), (0.035, 0.015)], 0, 0, 0, 0, FER, 12, M=T(0, 0.35, 0) @ Rx(90)))], T(x, 1.52, -0.35))
    ms += tonneau_(-0.72, 0.30, 0.0, "#F0705E", 0.17, 0.42) + incline([B(0.52, 0.24, 0.30, 0, 0, 0, 0, H("#E5484D"), r=0.03), B(0.54, 0.04, 0.32, 0, 0.21, 0, 0, H("#C9C6D6"), r=0.015), Tu([(-0.14, 0.25, 0), (-0.12, 0.34, 0), (0.12, 0.34, 0), (0.14, 0.25, 0)], 0.018, 0, FER, 6)], T(0.55, 0.30, 0.05) @ Ry(12))
    return ms


def console():
    """La console de Nuagine : cadrans, boutons, micro, et une carte du ciel qui tourne."""
    ms = [B(2.2, 0.82, 0.66, 0, 0, 0, 0, H("#5B9BE0"), r=0.05), B(2.3, 0.07, 0.78, 0, 0.82, 0.02, 0, CREAM, r=0.03)]
    p = [B(2.16, 0.68, 0.10, 0, 0, 0, 0, H("#3E4F8F"), r=0.04), La([(0, 0), (0.25, 0), (0, 0.02)], 0, 0, 0, 0, H("#BDF5DF"), 26, glow=0.8, M=T(-0.66, 0.35, 0.05) @ Rx(90)), La([(0.25, 0), (0.29, 0), (0.29, 0.04), (0.25, 0.04)], 0, 0, 0, 0, GOLD, 26, M=T(-0.66, 0.35, 0.05) @ Rx(90)), Tu([(-0.66, 0.35, 0.085), (-0.50, 0.50, 0.085)], 0.012, 0, CORAIL, 5, n=2)]
    p += [La([(0, 0), (0.11, 0), (0, 0.015)], 0, 0, 0, 0, WHITE, 16, glow=0.6, M=T(x, 0.46, 0.05) @ Rx(90)) for x in (-0.18, 0.12, 0.42)] + [Tu([(x, 0.46, 0.075), (x + 0.06 * np.cos(q), 0.46 + 0.07 * np.sin(q), 0.075)], 0.010, 0, CORAIL, 5, n=2) for x, q in ((-0.18, 0.7), (0.12, 2.0), (0.42, 1.2))]
    p += [Sp(0.045, 0.045, 0.025, -0.24 + 0.15 * k, 0.18, 0.06, 0, H(c), 9, 6, glow=0.9) for k, c in enumerate(("#FF7A6B", "#FFD35C", "#7CE0A8", "#8CC4F4", "#D8A8FF", "#FF9EC0"))] + [B(0.36, 0.42, 0.03, 0.82, 0.14, 0.05, 0, H("#FFF4DF"), r=0.03)] + [B(0.28, 0.025, 0.02, 0.82, 0.22 + 0.075 * k, 0.075, 0, H("#8F88C0"), r=0.004, seg=1) for k in range(4)]
    ms += incline(p, T(0, 0.88, -0.12) @ Rx(-24))
    ms += incline([Cy(0.10, 0.12, 0.05, 0, 0, 0, 0, FER, 14), Tu([(0, 0.05, 0), (0.02, 0.24, 0.02), (0, 0.38, 0.14)], 0.018, 0, FER, 7), Sp(0.07, 0.07, 0.09, 0, 0.42, 0.18, 0, GOLD, 12, 8)], T(-0.20, 0.89, 0.28)) + incline([La([(0, 0), (0.07, 0), (0.09, 0.14), (0.08, 0.14), (0.06, 0.02), (0, 0.02)], 0, 0, 0, 0, CORAIL, 14), Tu([(0.085, 0.11, 0), (0.135, 0.10, 0), (0.13, 0.04, 0), (0.075, 0.035, 0)], 0.012, 0, CORAIL, 5)], T(0.62, 0.89, 0.24))
    return ms


def sieges():
    ms = [B(2.5, 0.08, 0.12, 0, 0.26, 0, 0, FER, r=0.02, seg=1)] + [B(0.09, 0.28, 0.44, s * 1.05, 0, 0, 0, FER, r=0.02, seg=1) for s in (-1, 1)]
    for k, c in enumerate(("#5B9BE0", "#F0705E", "#5B9BE0", "#F0705E")): x = -0.93 + 0.62 * k; ms += [B(0.55, 0.11, 0.50, x, 0.32, 0.02, 0, H(c), r=0.05), B(0.55, 0.52, 0.10, x, 0.42, -0.24, 0, H(c), r=0.05, M=T(x, 0.42, -0.24) @ Rx(-10) @ T(-x, -0.42, 0.24))]
    return ms


def tableau():
    """Le tableau des departs : trois lignes, trois jeux. Les mots s'ecrivent dans le jeu."""
    ms = [B(3.4, 1.62, 0.12, 0, 0, 0, 0, H("#2E2A4F"), r=0.05), Tu([(-1.7, 0, 0.05), (-1.7, 1.62, 0.05), (1.7, 1.62, 0.05), (1.7, 0, 0.05), (-1.7, 0, 0.05)], 0.06, 0, GOLD, 7)] + [B(3.12, 0.30, 0.02, 0, 0.16 + 0.38 * k, 0.06, 0, H("#403B6B"), r=0.02, seg=1) for k in range(3)]
    return ms + [Tu([(s * 1.2, 1.62, 0), (s * 1.2, 2.3, 0)], 0.018, 0, FER, 5, n=2) for s in (-1, 1)] + incline(avion(), T(0, 1.90, 0.10) @ Ry(90) @ Rx(0) @ S(0.17))


def valises():
    ms = []
    for x, y, z, w, hh, d, c, r in ((0, 0, 0, 0.62, 0.46, 0.24, "#E8566A", 4), (0.05, 0.46, 0, 0.50, 0.34, 0.22, "#F6B84A", -7), (-0.55, 0, 0.10, 0.36, 0.58, 0.22, "#5B9BE0", 14), (0.52, 0, 0.16, 0.34, 0.30, 0.20, "#6CC9AD", -20)): ms += incline([B(w, hh, d, 0, 0, 0, 0, H(c), r=0.05), B(w * 1.01, 0.03, d * 1.01, 0, hh * 0.28, 0, 0, H(c) * 0.75, r=0.01, seg=1), B(w * 1.01, 0.03, d * 1.01, 0, hh * 0.68, 0, 0, H(c) * 0.75, r=0.01, seg=1), Tu([(-0.09, hh, 0), (-0.08, hh + 0.08, 0), (0.08, hh + 0.08, 0), (0.09, hh, 0)], 0.018, 0, CUIR_F, 6)], T(x, y, z) @ Ry(r))
    return ms


b.LISTE.clear(); b.LISTE["aeroport"] = aeroport
b.COULEURS["aeroport"] = [["#A8653E", "#FFF4E2", "#5B9BE0"], ["#6E4B8C", "#F3EFFC", "#F0705E"], ["#4F6B58", "#FFF6E0", "#F6B84A"]]


def ecrire(nom, G, sol=()):
    out = {}
    for k, f in G.items():
        m = merge(f(), "objet"); vertex_ao([m], 18, 0.8, 0.70, ground=0.0 if k in sol else None); g = m.uv2[:, 1] > 0.4; m.c[g, 3] = 1; out[k] = m
    st = save_static(os.path.join(ROOT, "assets/models/%s.glb" % nom), out); print(nom, st, flush=True)


if __name__ == "__main__":
    quoi = sys.argv[1:] or ["dehors", "vol", "salle"]
    if "dehors" in quoi: b.main(["aeroport"]); fiche()
    if "vol" in quoi: ecrire("vol", {"avion": avion, "helice": helice, "helico": helico, "rotor": rotor, "rotor_queue": rotor_queue, "anneau": anneau, "ballon": ballon, "ballon_or": lambda: ballon(True), "nuage_gris": nuage_gris, "colis": colis, "cible": cible})
    if "salle" in quoi: ecrire("aeroport_salle", {"salle": salle, "comptoir": comptoir_vol, "etabli": etabli_meca, "console": console, "sieges": sieges, "tableau": tableau, "valises": valises}, ("comptoir", "etabli", "console", "sieges", "valises"))
