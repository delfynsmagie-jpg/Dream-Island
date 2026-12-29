"""L'interieur des trois maisons de defis de Belle-Etoile : l'arene Boum, le manoir des Ombres et le Grand Parcours.

python3 tools/art/defis.py        ecrit assets/models/defis.glb
Les maisons elles-memes (dehors) sont dans ville_batiments.py ; les prix a gagner dans defis_objets.py.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from aventures import *  # noqa: E402,F401,F403
from aventures import B, Cy, Sp, Tu, Ex, St, La, plat, semer, rnd, OUT, INK, ROSE, CYAN, MIEL, CORAIL, MENTHE, CIEL  # noqa: E402,F401
from aventures_cage import peau, oeil, OMBRE  # noqa: E402

BOIS = H("#C99566"); BOIS_F = H("#8E6244"); CREME = H("#FFF4DF"); NUIT_ = H("#2E2657"); PRUNE = H("#5A4590"); LILAS_ = H("#8C79C8"); OR = H("#F2BE4E"); GRIS = H("#B9B3D6")
cercle = lambda r, y, n=49, a0=0.0, a1=2 * PI: [(np.sin(a) * r, y, np.cos(a) * r) for a in np.linspace(a0, a1, n)]


def arc_plein(r0, r1, y0, y1, a0, a1, zone, c, n=28):
    """Une marche ou un mur en arc de cercle : dessus, devant, dos et bouts."""
    A = np.linspace(a0, a1, n); V, F_ = [], []
    P = [(r0, y0), (r0, y1), (r1, y1), (r1, y0)]
    for q in range(3):
        b = len(V)
        for a in A: V += [(np.sin(a) * P[q][0], P[q][1], np.cos(a) * P[q][0]), (np.sin(a) * P[q + 1][0], P[q + 1][1], np.cos(a) * P[q + 1][0])]
        for i in range(n - 1): k = b + 2 * i; F_ += [(k, k + 1, k + 3), (k, k + 3, k + 2)]
    for a, s in ((a0, 1), (a1, -1)):
        b = len(V); V += [(np.sin(a) * r, y, np.cos(a) * r) for r, y in P]; F_ += [(b, b + 1, b + 2), (b, b + 2, b + 3)] if s > 0 else [(b, b + 2, b + 1), (b, b + 3, b + 2)]
    m = Mesh(np.array(V), np.array(F_)); m.recompute_normals(); mid = np.array([np.sin((a0 + a1) / 2) * (r0 + r1) / 2, (y0 + y1) / 2, np.cos((a0 + a1) / 2) * (r0 + r1) / 2])
    c_ = np.array([(np.sin(np.arctan2(v[0], v[2])) * (r0 + r1) / 2, (y0 + y1) / 2, np.cos(np.arctan2(v[0], v[2])) * (r0 + r1) / 2) for v in m.v])
    if np.mean(np.sum(m.n * (m.v - c_), 1)) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.c[:, :3] = np.asarray(col(zone, c), float)[:3]; m.mat = "objet"; return z2(m, zone, 0.0)


# ------------------------------------------------------------------------------------------------ communs
def comptoir():
    """Le comptoir de l'accueil : bois clair, panneau de couleur, clochette."""
    ms = [B(2.50, 0.86, 0.62, 0, 0, 0, 0, BOIS, 0.04), B(2.70, 0.09, 0.84, 0, 0.86, 0, 0, CREME, 0.035), B(2.24, 0.56, 0.05, 0, 0.16, 0.315, 1, None, 0.03), B(2.58, 0.10, 0.70, 0, 0, 0, 0, BOIS_F, 0.02)]
    ms += [St(0.17, x, 0.44, 0.35, 0, OR, 0.035) for x in (-0.72, 0.0, 0.72)] + [La([(0, 0), (0.11, 0), (0.11, 0.02), (0.085, 0.05), (0.03, 0.09), (0, 0.095)], 0.92, 0.95, 0.10, 0, OR, 18), Sp(0.018, 0.018, 0.018, 0.92, 1.052, 0.10, 0, INK, 8, 6)]
    return ms


def etagere():
    """L'etagere aux recompenses."""
    ms = [B(2.10, 2.05, 0.06, 0, 0, -0.22, 0, BOIS_F, 0.02)] + [B(0.08, 2.10, 0.46, s * 1.04, 0, 0, 0, BOIS, 0.02) for s in (-1, 1)] + [B(2.02, 0.06, 0.44, 0, y, 0, 0, BOIS, 0.015) for y in (0.30, 0.88, 1.46)] + [B(2.30, 0.14, 0.54, 0, 2.05, 0, 1, None, 0.04)]
    r = np.random.default_rng(5); cs = [CORAIL, CIEL, MIEL, MENTHE, ROSE, LILAS_]
    for i, y in enumerate((0.36, 0.94, 1.52)):
        for j in range(4):
            x = -0.74 + 0.49 * j; c = cs[(i * 4 + j) % 6]; k = (i + j) % 4
            if k == 0: ms += [La([(0, 0), (0.09, 0), (0.09, 0.03), (0.03, 0.06), (0.03, 0.14), (0.12, 0.24), (0.13, 0.36), (0.11, 0.36), (0, 0.22)], x, y, 0, 0, OR, 16)]
            elif k == 1: ms += [B(0.28, 0.22, 0.24, x, y, 0, 0, c, 0.03), B(0.06, 0.225, 0.25, x, y, 0, 0, CREME, 0.01), Sp(0.06, 0.04, 0.04, x - 0.05, y + 0.245, 0, 0, CREME, 8, 6), Sp(0.06, 0.04, 0.04, x + 0.05, y + 0.245, 0, 0, CREME, 8, 6)]
            elif k == 2: ms += [Sp(0.13, 0.13, 0.13, x, y + 0.13, 0, 0, c, 16, 11), St(0.07, x, y + 0.14, 0.125, 0, CREME, 0.02)]
            else: ms += [Cy(0.10, 0.12, 0.16, x, y, 0, 0, c, 14), Sp(0.15, 0.10, 0.15, x, y + 0.20, 0, 0, H("#7CC27A"), 12, 8)]
    return ms


# ------------------------------------------------------------------------------------------------ l'arene
RING = 6.0
def ring_sol():
    """Le plancher de la salle, et au milieu le grand rond de toile : une moitie par equipe."""
    ms = []; r = np.random.default_rng(3)
    for k in range(-17, 18):                                                # les lattes
        x = k * 0.80; L = np.sqrt(max(0.0, 10.7 ** 2 - x * x)); a, b = -L, 15.0        # devant, le plancher continue jusque sous la camera
        ms.append(plat_rect(x, (a + b) / 2, 0.775, b - a, 0.0, mixc(H("#D9A877"), H("#C48F62"), np.array([r.uniform()]))[0]))
    for s, zone in ((1, 1), (-1, 3)):
        V = [(0, 0.022, 0)] + [(s * np.sin(a) * RING, 0.022, np.cos(a) * RING) for a in np.linspace(0, PI, 40)]; m = Mesh(np.array(V), np.array([(0, k + 1, k) if s < 0 else (0, k, k + 1) for k in range(1, 40)])); m.recompute_normals()
        if m.n[0, 1] < 0: m.f = m.f[:, ::-1]; m.n = -m.n
        c = np.asarray(col(zone, None), float)[:3]; m.c[:, :3] = c; m.mat = "objet"; ms.append(z2(m, zone))
    ms += [couronne(RING - 0.42, RING + 0.16, 0.030, CREME), couronne(0.0, 1.55, 0.026, CREME), rectangle_plat(0.16, 2 * RING, 0.028, CREME)] + [z2(Ex([(np.cos(q) * r_, np.sin(q) * r_) for q, r_ in ((PI / 2 + k * PI / 5, 1.18 if k % 2 == 0 else 0.56) for k in range(10))], 0.012, 0, 0, 0, 0, OR, 0.003, M=T(0, 0.028, 0) @ Rx(-90)))]
    return ms


def plat_rect(x, z, w, d, y, c):
    m = Mesh(np.array([(x - w / 2, y, z - d / 2), (x + w / 2, y, z - d / 2), (x + w / 2, y, z + d / 2), (x - w / 2, y, z + d / 2)]), np.array([(0, 2, 1), (0, 3, 2)])); m.n = np.tile(np.array([0, 1, 0], np.float32), (4, 1)); m.c[:, :3] = c; m.mat = "objet"; return z2(m)


def rectangle_plat(w, d, y, c): return plat_rect(0, 0, w, d, y, c)


def couronne(r0, r1, y, c, n=64):
    A = np.linspace(0, 2 * PI, n + 1); V = [p for a in A for p in ((np.sin(a) * r0, y, np.cos(a) * r0), (np.sin(a) * r1, y, np.cos(a) * r1))]; F_ = [t for k in range(n) for t in ((2 * k, 2 * k + 1, 2 * k + 3), (2 * k, 2 * k + 3, 2 * k + 2))]
    m = Mesh(np.array(V), np.array(F_)); m.recompute_normals()
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.n[:] = (0, 1, 0); m.c[:, :3] = c; m.mat = "objet"; return z2(m)


def cordes():
    """Huit poteaux et trois cordes, ouverts devant : on entre par la."""
    ms = []; o = np.radians(34)
    for k in range(9): a = o + k * (2 * PI - 2 * o) / 8; x, z = np.sin(a) * (RING + 0.24), np.cos(a) * (RING + 0.24); ms += [Cy(0.13, 0.12, 1.22, x, 0, z, 0, CREME, 14), Sp(0.19, 0.19, 0.19, x, 1.30, z, 0, OR, 14, 10), Cy(0.24, 0.20, 0.10, x, 0, z, 0, BOIS_F, 14)]
    for y, zone in ((0.42, 1), (0.76, 0), (1.10, 3)): ms.append(Tu(cercle(RING + 0.24, y, 57, o, 2 * PI - o), 0.045, zone, None if zone else CREME, 6))
    return ms


def gradins():
    a0, a1 = np.radians(98), np.radians(262); ms = [arc_plein(7.35, 8.55, 0, 0.42, a0, a1, 0, BOIS), arc_plein(8.55, 9.95, 0, 0.92, a0, a1, 0, BOIS_F)]
    return ms + [arc_plein(7.50, 8.40, 0.42, 0.50, a0 + 0.03, a1 - 0.03, 1, None), arc_plein(8.70, 9.80, 0.92, 1.00, a0 + 0.03, a1 - 0.03, 3, None)]


def mur_arene():
    """La salle : un mur rond, raye en bas, des fanions, des projecteurs."""
    a0, a1 = np.radians(66), np.radians(294); ms = [arc_plein(10.35, 10.55, 0, 4.6, a0, a1, 2, None, 48), arc_plein(10.28, 10.36, 0, 1.25, a0, a1, 1, None, 48), arc_plein(10.24, 10.36, 1.25, 1.36, a0, a1, 0, CREME, 48), arc_plein(10.22, 10.60, 4.6, 4.80, a0, a1, 3, None, 48)]
    n = 40; g = [PRUNE, OR, CORAIL, MENTHE, CIEL]
    for k in range(n):
        a = a0 + (k + 0.5) * (a1 - a0) / n; y = 3.75 - 0.30 * abs(np.sin(k * PI / 5)); ms.append(Ex([(-0.24, 0), (0.24, 0), (0, -0.44)], 0.012, 0, 0, 0, 0, g[k % 5], 0.002, M=T(np.sin(a) * 10.18, y, np.cos(a) * 10.18) @ Ry(np.degrees(a) + 180)))
    ms.append(Tu([(np.sin(a) * 10.18, 3.76 - 0.30 * abs(np.sin((a - a0) / (a1 - a0) * 8 * PI)), np.cos(a) * 10.18) for a in np.linspace(a0, a1, 160)], 0.016, 0, CREME, 4))
    for d in (112, 146, 180, 214, 248): a = np.radians(d); x, z = np.sin(a) * 9.9, np.cos(a) * 9.9; ms += [Cy(0.26, 0.17, 0.42, 0, 0, 0, 0, NUIT_, 14, M=T(x, 4.35, z) @ Ry(d + 180) @ Rx(128)), Sp(0.22, 0.22, 0.07, 0, 0, 0, 0, H("#FFF3C4"), 14, 8, glow=1.0).transform(T(x, 4.35, z) @ Ry(d + 180) @ Rx(38) @ T(0, 0, 0.02))]
    return ms


def gant():
    """Un gant de mousse, poing ferme, manchette blanche. L'origine est au poignet, il pointe vers +y."""
    ms = [Sp(0.105, 0.118, 0.100, 0, 0.145, 0.006, 1, None, 18, 12), Sp(0.046, 0.074, 0.050, 0.086, 0.110, 0.046, 1, None, 12, 9), Cy(0.066, 0.074, 0.075, 0, 0.000, 0, 0, WHITE, 16, b=0.012), Tu([(-0.070, 0.128, 0.078), (0.0, 0.118, 0.106), (0.062, 0.130, 0.080)], 0.0065, 0, H("#FFFFFF"), 5)]
    return ms + [St(0.036, -0.012, 0.185, 0.094, 0, OR, 0.012, glow=0.25)]


def gong():
    ms = [Cy(0.07, 0.06, 1.75, s * 0.68, 0, 0, 0, BOIS_F, 12) for s in (-1, 1)] + [Tu([(-0.86, 1.76, 0), (0, 1.88, 0), (0.86, 1.76, 0)], 0.065, 0, BOIS_F, 8), B(1.70, 0.09, 0.50, 0, 0, 0, 0, BOIS, 0.03)]
    return ms + [Cy(0.50, 0.50, 0.05, 0, 0, 0, 0, OR, 34, M=T(0, 1.10, -0.025) @ Rx(90)), Tu([(np.cos(q) * 0.50, 1.10 + np.sin(q) * 0.50, 0) for q in np.linspace(0, 2 * PI, 37)], 0.045, 0, H("#D99A2E"), 7), Sp(0.13, 0.13, 0.06, 0, 1.10, 0.03, 0, H("#FFE08A"), 16, 9)] + [Tu([(s * 0.30, 1.50, 0), (s * 0.34, 1.80, 0)], 0.012, 0, CREME, 4) for s in (-1, 1)]


# ------------------------------------------------------------------------------------------------ le manoir
MUR = H("#6A57A6"); MUR_F = H("#4A3B80"); LAMBRIS = H("#4B3A5E"); LAMBRIS_C = H("#6B5480")
def panneau(w, h=3.0, trous=()):
    """Un pan de mur : lambris de bois sombre, papier peint, corniche."""
    e = 0.16; ms = []
    X = [-w / 2] + sorted(x for t in trous for x in (t[0] - t[1] / 2, t[0] + t[1] / 2)) + [w / 2]
    pleins = [(X[i], X[i + 1]) for i in range(0, len(X), 2)]
    for a, b in pleins:
        c, l = (a + b) / 2, b - a; ms += [B(l, h, e, c, 0, 0, 0, MUR, 0.004), B(l, 0.92, e + 0.05, c, 0, 0, 0, LAMBRIS, 0.008), B(l, 0.07, e + 0.11, c, 0.92, 0, 0, LAMBRIS_C, 0.012), B(l, 0.13, e + 0.08, c, 0, 0, 0, LAMBRIS_C, 0.012), B(l, 0.15, e + 0.14, c, h - 0.15, 0, 0, LAMBRIS_C, 0.02)]
        n = max(1, int(round(l / 0.5)))
        for k in range(n):
            x = a + (k + 0.5) * l / n; ms.append(B(l / n - 0.13, 0.52, 0.03, x, 0.24, e / 2 + 0.022, 0, LAMBRIS_C, 0.012))
            for y in (1.36, 2.02, 2.62): ms.append(Ex(lune_pts(0.075), 0.006, x + (0.12 if int(y * 10) % 4 else -0.12) * (1 if l / n > 0.4 else 0), y, e / 2 + 0.003, 0, LILAS_, 0.001))
    return ms


def lune_pts(r): return [(np.cos(a) * r, np.sin(a) * r) for a in np.linspace(0.9, 2 * PI - 0.9, 14)] + [(r * 0.42 + np.cos(a) * r * 0.80, np.sin(a) * r * 0.80) for a in np.linspace(2 * PI - 1.35, 1.35, 10)]


def pan(): return panneau(2.0)
def pan_fenetre():
    """Une haute fenetre : la lune passe au travers."""
    ms = panneau(2.0); f = arch_poly(1.02, 1.72); g = arch_poly(0.86, 1.58)
    ms += [Ex(f, 0.10, 0, 0.98, 0.05, 0, LAMBRIS_C, 0.0), Ex(g, 0.03, 0, 1.04, 0.145, 0, H("#8FB6FF"), 0.0, glow=0.85), B(0.045, 1.54, 0.04, 0, 1.04, 0.165, 0, LAMBRIS, 0.006), B(0.84, 0.045, 0.04, 0, 1.62, 0.165, 0, LAMBRIS, 0.006), B(0.84, 0.045, 0.04, 0, 2.10, 0.165, 0, LAMBRIS, 0.006), Sp(0.17, 0.17, 0.02, 0.18, 2.24, 0.158, 0, H("#FFF6D8"), 16, 8, glow=1.0)]
    for s in (-1, 1): ms.append(Tu([(s * 0.60, 2.72, 0.16), (s * 0.66, 2.1, 0.19), (s * 0.58, 1.55, 0.18), (s * 0.70, 1.02, 0.17)], [0.13, 0.12, 0.07, 0.12], 1, None, 8, n=14))
    return ms + [Cy(0.028, 0.028, 1.62, 0, 0, 0, 0, OR, 8, M=T(0.81, 2.78, 0.17) @ Rz(90))] + [Sp(0.055, 0.055, 0.055, s * 0.82, 2.78, 0.17, 0, OR, 9, 7) for s in (-1, 1)]


def pan_portrait():
    """Un ancetre dans son cadre. Ses yeux suivent, evidemment."""
    ms = panneau(2.0) + [B(0.98, 1.22, 0.07, 0, 1.24, 0.10, 0, OR, 0.03), B(0.80, 1.04, 0.05, 0, 1.33, 0.13, 0, H("#3E5E68"), 0.01)]
    ms += [Sp(0.27, 0.30, 0.03, 0, 1.78, 0.185, 0, H("#4A3D8F"), 20, 12), Sp(0.36, 0.24, 0.025, 0, 1.42, 0.180, 0, H("#7A2F55"), 18, 8), B(0.40, 0.045, 0.02, 0, 2.00, 0.21, 0, INK, 0.008), B(0.26, 0.20, 0.02, 0, 2.03, 0.21, 0, INK, 0.012)]
    ms += [Sp(0.050, 0.062, 0.02, s * 0.105, 1.80, 0.212, 0, MIEL, 12, 8, glow=1.0) for s in (-1, 1)] + [Sp(0.018, 0.030, 0.012, s * 0.100, 1.79, 0.232, 0, INK, 8, 6) for s in (-1, 1)]
    return ms + [Tu([(s * 0.02, 1.66, 0.214), (s * 0.12, 1.62, 0.214), (s * 0.20, 1.70, 0.210)], 0.020, 0, CREME, 6) for s in (-1, 1)]


def pan_porte():
    """Le mur de la porte : quatre metres, une ouverture de deux au milieu, un fronton."""
    ms = panneau(4.0, 3.0, ((0.0, 2.0),)) + [B(2.0, 0.50, 0.16, 0, 2.50, 0, 0, MUR, 0.004), B(2.0, 0.15, 0.30, 0, 2.85, 0, 0, LAMBRIS_C, 0.02)]
    ms += [B(0.20, 2.56, 0.34, s * 1.06, 0, 0, 0, LAMBRIS_C, 0.03) for s in (-1, 1)] + [B(2.40, 0.20, 0.38, 0, 2.46, 0, 0, LAMBRIS_C, 0.04), Ex([(-1.10, 0), (1.10, 0), (0, 0.42)], 0.16, 0, 2.66, 0, 0, LAMBRIS, 0.02), St(0.13, 0, 2.80, 0.10, 0, OR, 0.03, glow=0.6)]
    return ms


def battant():
    """Un battant : la charniere est a l'origine, il s'etend vers +x. Un oeil ferme, un anneau."""
    ms = [B(0.97, 2.42, 0.09, 0.485, 0.02, 0, 0, H("#7A4E3A"), 0.02)] + [B(0.60, 0.70, 0.12, 0.485, y, 0, 0, H("#94634A"), 0.03) for y in (0.26, 1.36)] + [B(0.99, 0.07, 0.115, 0.485, y, 0, 0, H("#4A4470"), 0.01) for y in (0.14, 1.14, 2.26)]
    return ms + [Sp(0.045, 0.045, 0.045, 0.86, 1.10, s * 0.07, 0, OR, 10, 8) for s in (-1, 1)] + [Tu([(0.86 + np.sin(q) * 0.07, 1.02 + np.cos(q) * 0.07, 0.085) for q in np.linspace(0, 2 * PI, 17)], 0.014, 0, OR, 5), Sp(0.13, 0.085, 0.03, 0.485, 1.74, 0.062, 0, CREME, 16, 8), Sp(0.050, 0.060, 0.02, 0.485, 1.73, 0.088, 0, H("#7B5CE0"), 12, 8, glow=0.5)]


def pan_bas(w=2.0, trous=()):
    X = [-w / 2] + [x for t in trous for x in (t[0] - t[1] / 2, t[0] + t[1] / 2)] + [w / 2]; ms = []
    for i in range(0, len(X), 2): a, b = X[i], X[i + 1]; ms += [B(b - a, 0.34, 0.18, (a + b) / 2, 0, 0, 0, LAMBRIS, 0.01), B(b - a, 0.08, 0.28, (a + b) / 2, 0.34, 0, 0, LAMBRIS_C, 0.025)]
    return ms
def pan_bas_porte(): return pan_bas(4.0, ((0.0, 2.0),)) + [Sp(0.13, 0.13, 0.13, s * 1.06, 0.50, 0, 0, OR, 12, 9) for s in (-1, 1)]


def dalle():
    """Deux metres de parquet sombre, un losange au milieu."""
    r = np.random.default_rng(11); ms = []
    for i in range(5):
        for j in range(2): ms.append(plat_rect(-0.8 + 0.4 * i, -0.5 + j + (0.25 if i % 2 else 0) * (1 if j == 0 else 1) - (0.25 if i % 2 else 0), 0.385, 0.985, 0.0, mixc(H("#7C5E86"), H("#654B73"), np.array([r.uniform()]))[0]))
    m = Ex([(-0.30, 0), (0, -0.30), (0.30, 0), (0, 0.30)], 0.004, 0, 0, 0, 0, H("#9A7FB0"), 0.001, M=T(0, 0.002, 0) @ Rx(-90)); return ms + [m]


def tapis_long():
    """Deux metres de tapis rouge a bords dores."""
    ms = [plat_rect(0, 0, 1.60, 2.0, 0.012, H("#A83A5E")), plat_rect(-0.72, 0, 0.08, 2.0, 0.014, OR), plat_rect(0.72, 0, 0.08, 2.0, 0.014, OR)]
    return ms + [Ex([(-0.26, 0), (0, -0.34), (0.26, 0), (0, 0.34)], 0.003, 0, 0, 0, 0, H("#C9557A"), 0.001, M=T(0, 0.013, z) @ Rx(-90)) for z in (-0.5, 0.5)]


def flamme(x, y, z, s=1.0, c="#C9A2FF"): return [La([(0, -0.02), (0.045, 0.02), (0.055, 0.07), (0.030, 0.14), (0.004, 0.22)], x, y, z, 0, H(c), 9, glow=1.0).transform(T(x, y, z) @ S(s) @ T(-x, -y, -z)), Sp(0.022 * s, 0.045 * s, 0.022 * s, x, y + 0.055 * s, z, 0, H("#FFF6FF"), 8, 6, glow=1.0)]


def bougies():
    """Un grand chandelier sur pied, trois flammes violettes."""
    ms = [La([(0, 0), (0.24, 0), (0.24, 0.03), (0.09, 0.09), (0.035, 0.16), (0.030, 1.10), (0.05, 1.14), (0, 1.16)], 0, 0, 0, 0, H("#4A4470"), 16), Tu([(-0.36, 1.32, 0), (-0.32, 1.12, 0), (0, 1.04, 0), (0.32, 1.12, 0), (0.36, 1.32, 0)], 0.022, 0, H("#4A4470"), 7, n=18)]
    for x, y in ((-0.36, 1.32), (0, 1.16), (0.36, 1.32)): ms += [La([(0, 0), (0.075, 0.01), (0.085, 0.035), (0, 0.03)], x, y, 0, 0, H("#6B5CA0"), 12), Cy(0.036, 0.034, 0.17, x, y + 0.02, 0, 0, CREME, 10)] + flamme(x, y + 0.20, 0)
    return ms


def lustre():
    ms = [Tu([(0, 0, 0), (0, 1.5, 0)], 0.018, 0, OR, 5), Tu([(np.cos(q) * 0.62, 0, np.sin(q) * 0.62) for q in np.linspace(0, 2 * PI, 29)], 0.035, 0, OR, 6), Sp(0.10, 0.13, 0.10, 0, -0.03, 0, 0, OR, 12, 9)]
    for k in range(6): a = k * PI / 3; x, z = np.cos(a) * 0.62, np.sin(a) * 0.62; ms += [Tu([(0, 0.55, 0), (x, 0.02, z)], 0.010, 0, OR, 4), Cy(0.032, 0.030, 0.15, x, 0.02, z, 0, CREME, 9)] + flamme(x, 0.18, z, 0.9)
    return ms


def armure():
    """Une armure en peluche, un peu bancale, avec sa hallebarde en mousse."""
    A = H("#A9B2D8"); A2 = H("#7F88B8"); ms = [Cy(0.42, 0.38, 0.12, 0, 0, 0, 0, LAMBRIS_C, 22)]
    for s in (-1, 1): ms += [Sp(0.11, 0.08, 0.17, s * 0.14, 0.19, 0.04, 0, A2, 12, 8), Cy(0.10, 0.08, 0.44, s * 0.13, 0.20, 0, 0, A, 12), Sp(0.13, 0.12, 0.13, s * 0.33, 1.18, 0, 0, A2, 14, 9), Tu([(s * 0.35, 1.14, 0), (s * 0.42, 0.90, 0.06), (s * 0.38, 0.72, 0.16)], 0.065, 0, A, 9), Sp(0.080, 0.080, 0.080, s * 0.38, 0.70, 0.18, 0, A2, 10, 8)]
    ms += [La([(0, 0), (0.20, 0), (0.27, 0.14), (0.30, 0.38), (0.22, 0.56), (0, 0.60)], 0, 0.62, 0, 0, A, 22), Cy(0.29, 0.29, 0.06, 0, 0.72, 0, 0, OR, 22), Sp(0.23, 0.25, 0.23, 0, 1.42, 0, 0, A, 20, 14), B(0.30, 0.055, 0.10, 0, 1.40, 0.165, 0, INK, 0.02), B(0.05, 0.22, 0.04, 0, 1.30, 0.215, 0, A2, 0.012)]
    ms += [Sp(0.026, 0.026, 0.02, s * 0.075, 1.428, 0.222, 0, MIEL, 8, 6, glow=1.0) for s in (-1, 1)] + [Tu([(0, 1.66, -0.02), (0.02, 1.82, -0.05), (-0.05, 1.90, -0.20), (-0.10, 1.80, -0.34)], [0.05, 0.075, 0.065, 0.02], 1, None, 9, n=12)]
    return ms + [Tu([(0.40, 0.12, 0.22), (0.38, 1.95, 0.20)], 0.024, 0, BOIS_F, 7), Ex([(0, -0.18), (0.24, -0.24), (0.30, 0.0), (0.24, 0.24), (0, 0.18)], 0.05, 0.385, 1.66, 0.20, 0, A2, 0.015), Ex([(-0.05, 0), (0.05, 0), (0, 0.22)], 0.05, 0.38, 1.94, 0.20, 0, A2, 0.01)]


def coffre():
    ms = [B(0.98, 0.46, 0.64, 0, 0, 0, 0, H("#8A5A3E"), 0.03)] + [B(0.09, 0.48, 0.67, x, 0, 0, 0, OR, 0.012) for x in (-0.40, 0.40)] + [B(1.00, 0.07, 0.67, 0, 0.41, 0, 0, OR, 0.012), B(0.86, 0.03, 0.52, 0, 0.435, 0, 0, H("#FFE7A6"), 0.01, glow=0.9)]
    return ms + [Sp(0.055, 0.055, 0.055, x, 0.47, z, 0, c, 9, 7, glow=0.5) for x, z, c in ((-0.22, 0.05, MIEL), (0.05, -0.08, CYAN), (0.24, 0.07, ROSE), (-0.02, 0.12, MIEL))]


def couvercle():
    """Le couvercle : charniere a l'arriere, a l'origine ; il s'etend vers +z."""
    n = 11; V = []; ms = []; pts = [(np.cos(a) * 0.33 + 0.33, np.sin(a) * 0.24) for a in np.linspace(PI, 0, n)]
    c = Ex(pts, 0.98, 0, 0, 0, 0, H("#8A5A3E"), 0.01, M=Ry(-90) @ T(0, 0, 0)); ms.append(c)
    for x in (-0.40, 0.40): ms.append(Ex([(np.cos(a) * 0.345 + 0.33, np.sin(a) * 0.255) for a in np.linspace(PI, 0, n)], 0.09, 0, 0, 0, 0, OR, 0.004, M=T(x, 0, 0) @ Ry(-90)))
    return ms + [B(0.16, 0.20, 0.05, 0, -0.08, 0.67, 0, OR, 0.015), Sp(0.028, 0.034, 0.02, 0, 0.03, 0.70, 0, INK, 8, 6)]


def fontaine():
    """La fontaine aux coeurs : on y reprend des forces."""
    ms = [La([(0, 0), (0.62, 0), (0.62, 0.10), (0.50, 0.16), (0.50, 0.34), (0.66, 0.44), (0.66, 0.54), (0.56, 0.54), (0.54, 0.44), (0, 0.42)], 0, 0, 0, 0, GRIS, 30), Cy(0.54, 0.54, 0.02, 0, 0.47, 0, 0, H("#FF9EC0"), 30, glow=0.65), La([(0, 0.42), (0.12, 0.42), (0.08, 0.60), (0.08, 0.92), (0.26, 1.00), (0.28, 1.06), (0.22, 1.06), (0, 0.98)], 0, 0, 0, 0, GRIS, 20), Cy(0.22, 0.22, 0.015, 0, 1.03, 0, 0, H("#FF9EC0"), 20, glow=0.65)]
    q = np.linspace(0, 2 * PI, 41)[:-1]; coeur = [(0.0165 * 16 * np.sin(a) ** 3, 0.0165 * (13 * np.cos(a) - 5 * np.cos(2 * a) - 2 * np.cos(3 * a) - np.cos(4 * a))) for a in q]
    ms.append(Ex(coeur, 0.14, 0, 1.44, 0, 0, H("#FF6F91"), 0.04, glow=0.55))
    return ms + [Tu([(np.cos(a) * 0.05, 1.05, np.sin(a) * 0.05), (np.cos(a) * 0.24, 1.12, np.sin(a) * 0.24), (np.cos(a) * 0.40, 0.50, np.sin(a) * 0.40)], 0.020, 0, H("#FFC2D6"), 5, n=12, glow=0.6) for a in np.arange(6) * PI / 3]


def buse():
    """Une grille au sol : la flamme froide en sort."""
    return [Cy(0.36, 0.34, 0.03, 0, 0, 0, 0, H("#4A4470"), 24), couronne(0.24, 0.30, 0.034, H("#8FE8FF"))] + [plat_rect(x, 0, 0.035, 0.42, 0.033, INK) for x in (-0.12, 0.0, 0.12)]


def feu_froid(): return [La([(0, 0), (0.24, 0.05), (0.30, 0.35), (0.22, 0.80), (0.12, 1.20), (0.01, 1.65)], 0, 0, 0, 0, H("#7FD8FF"), 14, glow=1.0), La([(0, 0.02), (0.13, 0.08), (0.17, 0.35), (0.10, 0.80), (0.01, 1.15)], 0, 0, 0.02, 0, H("#F2FDFF"), 12, glow=1.0)]


def trone():
    ms = [B(1.30, 0.42, 1.0, 0, 0, 0, 0, LAMBRIS, 0.04), B(1.06, 0.16, 0.84, 0, 0.42, 0.04, 0, H("#A83A5E"), 0.07), B(1.30, 1.90, 0.20, 0, 0.30, -0.44, 0, LAMBRIS_C, 0.05), B(0.94, 1.36, 0.10, 0, 0.62, -0.32, 0, H("#A83A5E"), 0.06), Ex([(-0.65, 0), (0.65, 0), (0.42, 0.34), (0.20, 0.22), (0, 0.52), (-0.20, 0.22), (-0.42, 0.34)], 0.18, 0, 2.18, -0.44, 0, OR, 0.03)]
    return ms + [B(0.18, 0.34, 0.86, s * 0.60, 0.42, 0.02, 0, LAMBRIS_C, 0.04) for s in (-1, 1)] + [Sp(0.13, 0.13, 0.13, s * 0.60, 0.82, 0.44, 0, OR, 13, 9) for s in (-1, 1)] + [Sp(0.028, 0.028, 0.02, x, y, -0.262, 0, OR, 8, 6) for x in (-0.24, 0.0, 0.24) for y in (0.95, 1.30, 1.65)]


def baron():
    """Le Baron Courant-d'Air : un haut-de-forme, un monocle, une moustache en guidon, et rien sous la cape."""
    fn = lambda p: smin(smin(sd_ellipsoid(p, (0, 1.30, 0), (0.84, 0.92, 0.72)), sd_ellipsoid(p, (0, 2.16, 0.04), (0.64, 0.56, 0.56)), 0.30), np.minimum.reduce([sd_tube(p, [(s * 0.72, 1.62, 0.05), (s * 1.18, 1.42, 0.28), (s * 1.24, 1.06, 0.56)], [0.22, 0.18, 0.22], 7) for s in (-1, 1)] + [sd_tube(p, [(0, 0.72, 0), (0.10, 0.36, -0.04), (-0.06, 0.05, -0.30)], [0.62, 0.36, 0.05], 8)]), 0.16)
    m = peau(sdf_mesh(fn, (-1.55, -0.1, -0.95), (1.55, 2.85, 0.95), 0.055, 2200, "ombre", OMBRE, ao=0.24), 2.7, H("#241B52"), H("#7A55D0")); ms = [m]
    V = []
    for i in range(13):
        a = np.radians(-118 + 236 * i / 12)
        for j in range(7): t = j / 6; r_ = 0.74 + 0.58 * t ** 1.2 + 0.07 * np.sin(i * 2.4) * t; V.append((np.sin(a) * r_ * 1.05, 2.02 - 1.72 * t + 0.10 * np.cos(i * 2.4) * t, -np.cos(a) * r_ * 0.98))
    k = Mesh(np.array(V), grid_faces(13, 7)); k.recompute_normals()
    if np.mean(np.sum(k.n * (k.v - [0, 1, 0]), 1)) < 0: k.f = k.f[:, ::-1]; k.n = -k.n
    k.c[:, :3] = mixc(H("#33306E"), H("#1E1A48"), np.clip(1 - k.v[:, 1] / 2, 0, 1)); q = k.copy(); q.f = q.f[:, ::-1]; q.n = -q.n; q.v = q.v * [0.985, 1, 0.985]; q.c[:, :3] = H("#E58A3C"); k.mat = q.mat = "objet"; ms += [z2(k), z2(q)]
    ms += [Ex([(0.10, 0), (0.62, -0.10), (0.98, 0.52), (0.42, 0.30)], 0.05, 0, 0, 0, 0, H("#E58A3C"), 0.015, M=T(0, 1.86, -0.30) @ Ry(-18)), Ex([(-0.10, 0), (-0.62, -0.10), (-0.98, 0.52), (-0.42, 0.30)], 0.05, 0, 0, 0, 0, H("#E58A3C"), 0.015, M=T(0, 1.86, -0.30) @ Ry(18))]      # le col
    CH = T(0.10, 2.60, 0.0) @ Rz(-9)
    ms += [x.transform(CH) for x in (Cy(0.80, 0.80, 0.07, 0, 0, 0, 0, NUIT_, 36, b=0.03), La([(0, 0.05), (0.50, 0.05), (0.47, 0.35), (0.50, 0.82), (0.55, 0.98), (0, 1.00)], 0, 0, 0, 0, NUIT_, 30), Cy(0.505, 0.495, 0.17, 0, 0.09, 0, 0, H("#E58A3C"), 30), St(0.15, 0.0, 0.20, 0.52, 0, OR, 0.04, glow=0.6))]
    ms += oeil(0.24, 2.18, 0.525, 0.130, H("#FFD45E"), 1.1, 14) + oeil(-0.24, 2.18, 0.525, 0.130, H("#FFD45E"), 1.1, 14)
    ms += [Tu([(0.24 + np.cos(a) * 0.205, 2.18 + np.sin(a) * 0.205, 0.61) for a in np.linspace(0, 2 * PI, 25)], 0.026, 0, OR, 6), Tu([(0.43, 2.10, 0.60), (0.56, 1.84, 0.56), (0.50, 1.56, 0.66)], 0.012, 0, OR, 5, n=12)]
    for s in (-1, 1): ms.append(Tu([(0.0, 1.87, 0.66), (s * 0.20, 1.80, 0.665), (s * 0.44, 1.86, 0.60), (s * 0.58, 2.04, 0.54), (s * 0.48, 2.12, 0.55)], [0.075, 0.085, 0.060, 0.036, 0.018], 0, CREME, 8, n=18))
    ms += [Ex([(0, 0), (s * 0.30, 0.15), (s * 0.30, -0.15)], 0.07, 0, 1.58, 0.68, 0, H("#E58A3C"), 0.02) for s in (-1, 1)] + [Sp(0.07, 0.07, 0.05, 0, 1.58, 0.72, 0, OR, 10, 8)] + [Sp(0.05, 0.05, 0.03, 0, y, z, 0, OR, 10, 7) for y, z in ((1.30, 0.725), (1.04, 0.70))]
    return ms


# ------------------------------------------------------------------------------------------------ le parcours
def cube_mousse(): return [B(0.62, 0.62, 0.62, 0, 0, 0, 1, None, 0.10)]
def fanion_etape():
    """Le drapeau d'une etape : il se leve quand on y arrive (le mat reste)."""
    return [La([(0, 0), (0.22, 0), (0.22, 0.05), (0.06, 0.10), (0, 0.10)], 0, 0, 0, 0, CREME, 18), Cy(0.032, 0.028, 1.75, 0, 0.05, 0, 0, WHITE, 10), Sp(0.055, 0.055, 0.055, 0, 1.83, 0, 0, OR, 10, 8)]
def fanion_toile(): return [Ex([(0.02, 0), (0.74, 0.20), (0.02, 0.46)], 0.03, 0, 0, 0, 1, None, 0.008), St(0.09, 0.24, 0.22, 0.02, 0, CREME, 0.012)]


def arche(zone=1):
    """Une grande arche gonflable, a rayures."""
    ms = []; n = 18
    for k in range(n):
        a0, a1 = PI * k / n, PI * (k + 1) / n; P = [(np.cos(a) * 2.35, 0.30 + np.sin(a) * 2.60, 0) for a in np.linspace(a0, a1, 4)]; z = zone if k % 2 else 0; ms.append(Tu(P, 0.30, z, None if z else WHITE, 12))
    return ms + [Cy(0.36, 0.33, 0.34, s * 2.35, 0, 0, 0, NUIT_, 18) for s in (-1, 1)]


def bras():
    """Le tourniquet : un moyeu, deux longs boudins raye."""
    ms = [Cy(0.34, 0.30, 0.86, 0, 0, 0, 0, NUIT_, 22, b=0.04), Sp(0.32, 0.18, 0.32, 0, 0.88, 0, 0, OR, 18, 10)]
    for s in (-1, 1): ms += [Cy(0.17, 0.17, 0.46, 0, 0, 0, 1 if k % 2 == 0 else 0, None if k % 2 == 0 else WHITE, 14, M=T(s * (0.30 + 0.46 * k), 0.36, 0) @ Rz(-90 * s)) for k in range(6)] + [Sp(0.20, 0.20, 0.20, s * 3.10, 0.36, 0, 1, None, 14, 10)]
    return ms


def pendule():
    """Un gros coussin rond au bout d'une corde ; l'attache est a l'origine, il pend vers le bas."""
    ms = [Tu([(0, 0, 0), (0, -2.65, 0)], 0.045, 0, CREME, 7), Sp(0.62, 0.62, 0.62, 0, -3.15, 0, 1, None, 24, 16), Sp(0.13, 0.13, 0.13, 0, 0, 0, 0, OR, 10, 8)]
    return ms + [Tu([(np.cos(a) * 0.628, -3.15, np.sin(a) * 0.628) for a in np.linspace(0, 2 * PI, 33)], 0.05, 0, WHITE, 6), St(0.24, 0, -3.15, 0.60, 0, WHITE, 0.05)]


def tremplin():
    ms = [Tu(cercle(0.84, 0.30, 33), 0.095, 1, None, 9), Cy(0.80, 0.80, 0.03, 0, 0.27, 0, 0, NUIT_, 32), couronne(0.26, 0.40, 0.302, CREME)]
    return ms + [Cy(0.06, 0.05, 0.30, np.sin(a) * 0.84, 0, np.cos(a) * 0.84, 0, WHITE, 9) for a in np.arange(6) * PI / 3]


def souffleur():
    """Un gros ventilateur sur pied ; il souffle vers +x."""
    ms = [B(0.70, 0.12, 0.80, 0, 0, 0, 0, NUIT_, 0.04), Cy(0.09, 0.08, 0.50, 0, 0.10, 0, 0, WHITE, 12)] + [Tu([(0.10, 1.18 + np.sin(a) * 0.62, np.cos(a) * 0.62) for a in np.linspace(0, 2 * PI, 33)], 0.075, 3, None, 8)] + [Tu([(0.16, 1.18 + np.sin(a) * r, np.cos(a) * r) for a in np.linspace(0, 2 * PI, 29)], 0.012, 0, WHITE, 4) for r in (0.2, 0.42)]
    return ms + [Sp(0.16, 0.14, 0.14, 0.02, 1.18, 0, 0, OR, 14, 10)]
def helice_souffle(): return [Ex([(0.05, -0.07), (0.32, -0.17), (0.56, -0.12), (0.58, 0.06), (0.30, 0.10), (0.05, 0.05)], 0.02, 0, 0, 0, 1, None, 0.006, M=Ry(90) @ Rz(k * 120) @ Rx(24)) for k in range(3)]


def cloche_or():
    """La cloche de l'arrivee, sous son portique."""
    ms = [Cy(0.09, 0.07, 2.10, s * 0.75, 0, 0, 0, WHITE, 12) for s in (-1, 1)] + [Tu([(-0.95, 2.10, 0), (0, 2.24, 0), (0.95, 2.10, 0)], 0.085, 1, None, 9)]
    return ms + [La([(0, 0.62), (0.10, 0.62), (0.18, 0.56), (0.24, 0.34), (0.30, 0.12), (0.42, 0.0), (0.42, -0.04), (0.36, -0.04), (0, 0.10)], 0, 1.42, 0, 0, OR, 28), Sp(0.085, 0.085, 0.085, 0, 1.36, 0, 0, H("#C9862E"), 12, 9), Tu([(0, 1.30, 0), (0.02, 1.05, 0.02), (0, 0.92, 0)], 0.022, 0, CREME, 6, n=8), Sp(0.055, 0.07, 0.055, 0, 0.88, 0, 1, None, 10, 8)]


def boule_mousse(): return [Sp(0.50, 0.50, 0.50, 0, 0, 0, 1, None, 24, 16), Tu([(np.cos(a) * 0.505, np.sin(a) * 0.505, 0) for a in np.linspace(0, 2 * PI, 33)], 0.04, 0, WHITE, 6), Tu([(0, np.sin(a) * 0.505, np.cos(a) * 0.505) for a in np.linspace(0, 2 * PI, 33)], 0.04, 0, WHITE, 6)]


PIECES = dict(comptoir=comptoir, etagere=etagere, ring_sol=ring_sol, cordes=cordes, gradins=gradins, mur_arene=mur_arene, gant=gant, gong=gong, pan=pan, pan_fenetre=pan_fenetre, pan_portrait=pan_portrait, pan_porte=pan_porte, battant=battant,
              pan_bas=pan_bas, pan_bas_porte=pan_bas_porte, dalle=dalle, tapis_long=tapis_long, bougies=bougies, lustre=lustre, armure=armure, coffre=coffre, couvercle=couvercle, fontaine=fontaine, buse=buse, feu_froid=feu_froid, trone=trone,
              cube_mousse=cube_mousse, fanion_etape=fanion_etape, fanion_toile=fanion_toile, arche=arche, bras=bras, pendule=pendule, tremplin=tremplin, souffleur=souffleur, helice_souffle=helice_souffle, cloche_or=cloche_or, boule_mousse=boule_mousse)
NUS = ("ring_sol", "gradins", "mur_arene", "dalle", "tapis_long", "feu_froid", "buse")      # de grandes surfaces : pas d'ombres calculees dans les coins


def main():
    semer(12); ms = {}
    for n, f in PIECES.items(): l = [m for m in f() if m is not None]; ms[n] = merge(l, "objet") if n in NUS else finish(l)
    l = baron(); ms["baron"] = [merge([m for m in l if m.mat == "ombre"], "ombre"), merge([m for m in l if m.mat != "ombre"], "objet")]
    st = save_static(os.path.join(OUT, "defis.glb"), ms); print("defis", sum(st.values()), "triangles", st)


if __name__ == "__main__":
    main()
