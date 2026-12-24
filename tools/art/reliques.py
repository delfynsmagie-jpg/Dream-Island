"""Objets uniques : reliques des iles revees, statue d'or du niveau 30, souvenirs des fetes de l'annee.

Ils ne s'achetent pas et ne se fabriquent pas (fiche « exclu »).
Sorties : assets/models/meubles_reliques.glb et leurs fiches dans data/meubles.json.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meubles import *  # noqa: E402,F403
import meubles as M_  # noqa: E402
from meubles import finish, measure, PI, Rz, hexc as H  # noqa: E402


def _z(zone, c):
    """0, 1, 2 = couleurs de la variante ; une couleur donnee reste fixe."""
    return 0 if c is not None else zone + 1


def B(w, h, d, x=0, y=0, z=0, zone=2, c=None, **k): return M_.B(w, h, d, x, y, z, _z(zone, c), c, **k)
def Cy(r0, r1, h, x=0, y=0, z=0, zone=2, c=None, seg=12, **k): return M_.Cy(r0, r1, h, x, y, z, _z(zone, c), c, seg, **k)
def Sp(rx, ry, rz, x=0, y=0, z=0, zone=2, c=None, seg=12, rings=8, **k): return M_.Sp(rx, ry, rz, x, y, z, _z(zone, c), c, seg, rings, **k)
def Tu(path, r, zone=2, c=None, **k): return M_.Tu(path, r, _z(zone, c), c, **k)
def La(prof, x=0, y=0, z=0, zone=2, c=None, **k): return M_.La(prof, x, y, z, _z(zone, c), c, **k)
def St(R, x, y, z, zone=0, c=None, depth=0.03, M=None, glow=0.0): return M_.St(R, x, y, z, _z(zone, c), c, depth, M, glow)

OR = H("#F2B73A"); ORC = H("#FFD977"); IV = H("#F6EAD2"); BOIS = H("#9A6B45")


def pied(r=0.26, h=0.16, zone=2):
    return La([(0, 0), (r, 0), (r, h * 0.35), (r * 0.80, h * 0.5), (r * 0.74, h * 0.8), (r * 0.86, h), (0, h)], 0, 0, 0, zone, seg=18)


def conque():
    """Conque du Reveur : une spirale nacree, posee sur un socle de corail."""
    ms = [pied(0.30, 0.18)]; n = 46; t = np.linspace(0, 1, n); a = t * 2 * PI * 2.6; R = 0.30 * (1 - t) ** 1.25 + 0.012
    p = [(np.cos(x) * r_ * 0.62, 0.46 + np.sin(x) * r_ * 0.55, -0.20 + 0.62 * q) for x, r_, q in zip(a, R, t)]; ms.append(Tu(p, list(0.185 * (1 - t) ** 1.1 + 0.012), 0, seg=12, glow=0.12))
    ms += [Sp(0.17, 0.13, 0.05, 0.17, 0.50, -0.26, 1, None, 14, 8, glow=0.35)] + [Sp(0.030, 0.030, 0.030, np.cos(k) * 0.24, 0.20, np.sin(k) * 0.24, 1, None, 8, 6) for k in np.linspace(0, 2 * PI, 9)[:-1]]
    return ms


def flocon():
    """Flocon eternel : six branches de cristal qui ne fondent jamais."""
    ms = [pied(0.27, 0.16), Cy(0.03, 0.03, 0.22, 0, 0.15, 0, 2)]; c = np.array([0, 0.78, 0])
    for k in range(6):
        a = k * PI / 3 + PI / 2; d = np.array([np.cos(a), np.sin(a), 0]); ms.append(Tu([tuple(c), tuple(c + d * 0.42)], [0.036, 0.020], 0, seg=6, n=3, glow=0.45))
        for f in (0.45, 0.70):
            for s in (-1, 1): b = a + s * PI / 3; q = c + d * 0.42 * f; ms.append(Tu([tuple(q), tuple(q + np.array([np.cos(b), np.sin(b), 0]) * 0.15 * (1.25 - f))], [0.020, 0.010], 0, seg=5, n=2, glow=0.45))
        ms.append(Sp(0.034, 0.034, 0.034, *(c + d * 0.44), 1, None, 8, 6, glow=0.6))
    return ms + [Sp(0.075, 0.075, 0.050, 0, 0.78, 0, 1, None, 12, 8, glow=0.6)]


def feuille_ambre():
    """Feuille d'ambre : une feuille prise dans une goutte de miel vieille de mille ans."""
    ms = [pied(0.28, 0.17), Sp(0.27, 0.36, 0.17, 0, 0.55, 0, 0, None, 18, 14, glow=0.30)]; L = lambda x, y, r, s: Tu([(0, 0.40, 0.175), (x, y, 0.180)], [r, r * 0.4], 1, seg=6, n=3, glow=0.35)
    ms += [L(0.0, 0.76, 0.030, 1), L(0.13, 0.66, 0.024, 1), L(-0.13, 0.66, 0.024, 1), L(0.14, 0.50, 0.020, 1), L(-0.14, 0.50, 0.020, 1)]; ms.append(Tu([(0, 0.41, 0.178), (0.02, 0.30, 0.165)], [0.014, 0.010], 1, seg=5, n=3))
    return ms


def statue_or():
    """Statue d'or : l'etoile du niveau 30, sur trois marches, entouree de lauriers."""
    ms = [Cy(0.46, 0.46, 0.10, 0, 0, 0, 2, None, 24), Cy(0.36, 0.36, 0.10, 0, 0.10, 0, 2, None, 24), La([(0, 0), (0.24, 0), (0.17, 0.08), (0.14, 0.42), (0.22, 0.50), (0.22, 0.56), (0, 0.56)], 0, 0.20, 0, 0, None, seg=20)]
    ms += [St(0.40, 0, 1.18, 0, 0, None, 0.20, Rz(0), glow=0.45), St(0.20, 0, 1.18, 0.10, 1, None, 0.10, Rz(0), glow=0.55)]
    for s in (-1, 1): ms.append(Tu([(s * 0.10, 0.74, -0.04)] + [(s * (0.30 + 0.17 * np.cos(a)), 1.06 + 0.42 * np.sin(a), -0.045) for a in np.linspace(-1.1, 0.95, 9)], 0.016, 0, seg=6))
    for s in (-1, 1):
        for k in range(6): a = -0.9 + k * 0.36; x, y = s * (0.30 + 0.17 * np.cos(a)), 0.96 + 0.42 * np.sin(a) + 0.10; ms.append(Sp(0.050, 0.095, 0.022, x, y, -0.03, 0, None, 8, 6, glow=0.2))
    return ms + [Sp(0.05, 0.05, 0.05, np.cos(k) * 0.40, 0.14, np.sin(k) * 0.40, 1, None, 8, 6, glow=0.4) for k in np.linspace(0, 2 * PI, 9)[:-1]]


def s_fleurs():
    ms = [Cy(0.17, 0.21, 0.22, 0, 0, 0, 2, None, 18), Cy(0.225, 0.225, 0.035, 0, 0.21, 0, 0, None, 18)]; cs = ("#FF8FA6", "#FFFFFF", "#FFC24A", "#B98CF2", "#FF9CCB")
    for k in range(9): a = k * 2 * PI / 9; ms += blossom(np.cos(a) * 0.17, 0.33 + 0.05 * (k % 2), np.sin(a) * 0.17, 0.085, H(cs[k % 5]))
    return ms + blossom(0, 0.44, 0, 0.12, H("#FFD166")) + [Sp(0.16, 0.09, 0.16, 0, 0.27, 0, 0, H("#6DB071"), 12, 8)]


def s_peche():
    ms = [pied(0.24, 0.12), Cy(0.035, 0.035, 0.14, 0, 0.11, 0, 0), La([(0, 0), (0.07, 0.01), (0.19, 0.16), (0.21, 0.32), (0.19, 0.32), (0.15, 0.17), (0, 0.06)], 0, 0.24, 0, 0, None, seg=20)]
    ms += [Tu([(s * 0.18, 0.52, 0), (s * 0.31, 0.48, 0), (s * 0.27, 0.34, 0), (s * 0.12, 0.31, 0)], 0.018, 0, seg=7, n=12) for s in (-1, 1)]
    return ms + [Sp(0.16, 0.075, 0.050, 0.0, 0.66, 0, 1, None, 14, 8), Sp(0.055, 0.075, 0.018, -0.18, 0.67, 0, 1, None, 8, 6), Sp(0.016, 0.016, 0.016, 0.10, 0.68, 0.046, 0, H("#3B3560"), 6, 5)]


def s_musique():
    ms = [B(0.42, 0.20, 0.30, 0, 0, 0, 2, r=0.03, seg=2), B(0.44, 0.03, 0.32, 0, 0.20, 0, 0, r=0.01), Tu([(0.21, 0.10, 0), (0.30, 0.10, 0), (0.30, 0.18, 0)], 0.012, 0, seg=6, n=8), Sp(0.024, 0.024, 0.024, 0.30, 0.20, 0, 1, None, 8, 6)]
    ms += [Cy(0.12, 0.12, 0.03, 0, 0.23, 0, 0, None, 18), Tu([(-0.05, 0.27, 0), (-0.05, 0.56, 0), (0.09, 0.60, 0), (0.09, 0.33, 0)], 0.017, 1, seg=7, n=4), Sp(0.060, 0.042, 0.035, -0.09, 0.28, 0, 1, None, 10, 7), Sp(0.060, 0.042, 0.035, 0.05, 0.33, 0, 1, None, 10, 7)]
    return ms


def s_recoltes():
    ms = [Sp(0.105, 0.17, 0.135, np.cos(a) * 0.13, 0.20, np.sin(a) * 0.13, 0, None, 12, 9) for a in np.linspace(0, 2 * PI, 9)[:-1]] + [Tu([(0, 0.35, 0), (0.02, 0.44, 0), (0.09, 0.49, 0)], [0.035, 0.022], 2, seg=7, n=6)]
    ms += [Sp(0.032, 0.042, 0.02, s * 0.085, 0.24, 0.255, 1, None, 8, 6, glow=0.9) for s in (-1, 1)] + [Tu([(-0.09, 0.15, 0.255), (-0.04, 0.12, 0.27), (0.04, 0.12, 0.27), (0.09, 0.15, 0.255)], 0.014, 1, seg=6, n=8, glow=0.9)]
    return ms


def s_lanternes():
    ms = [B(0.30, 0.04, 0.30, 0, 0, 0, 2, r=0.01), B(0.30, 0.04, 0.30, 0, 0.42, 0, 2, r=0.01), Cy(0.16, 0.05, 0.10, 0, 0.46, 0, 2, None, 4), Cy(0.105, 0.105, 0.34, 0, 0.06, 0, 1, None, 14, glow=0.85)] + [B(0.028, 0.40, 0.028, sx * 0.13, 0.03, sz * 0.13, 2, r=0.004) for sx in (-1, 1) for sz in (-1, 1)]
    return ms + [Tu([(np.cos(t) * 0.06, 0.60 + np.sin(t) * 0.06, 0) for t in np.linspace(0, 2 * PI, 15)], 0.010, 0, seg=6), St(0.055, 0, 0.24, 0.152, 0, None, 0.02, glow=0.4)]


def s_neige():
    ms = [Cy(0.20, 0.17, 0.12, 0, 0, 0, 2, None, 20), Cy(0.18, 0.18, 0.02, 0, 0.115, 0, 0, None, 20), Sp(0.165, 0.045, 0.165, 0, 0.14, 0, 0, H("#FFFFFF"), 16, 6)]
    ms += [Cy(0.075, 0.0, 0.13, 0, 0.17 + 0.075 * k, 0, 0, H("#4F9D77"), 9) for k in range(3)] + [St(0.032, 0, 0.47, 0, 1, None, 0.014, glow=0.8)]
    return ms + [Sp(0.012, 0.012, 0.012, np.cos(a) * r, 0.22 + 0.055 * (k % 5), np.sin(a) * r, 0, H("#FFFFFF"), 6, 4, glow=0.5) for k, (a, r) in enumerate(zip(np.linspace(0, 12, 14), [0.10, 0.13, 0.12] * 5))] + [Tu([(np.cos(t) * 0.205, 0.30 + np.sin(t) * 0.205, 0) for t in np.linspace(-0.95, PI + 0.95, 30)], 0.012, 1, seg=6, glow=0.3), Tu([(0, 0.30 + np.sin(t) * 0.205, np.cos(t) * 0.205) for t in np.linspace(-0.95, PI + 0.95, 30)], 0.012, 1, seg=6, glow=0.3)]


def s_voeux():
    ms = [Cy(0.15, 0.15, 0.03, 0, 0, 0, 2, None, 18), Cy(0.10, 0.10, 0.06, 0, 0.42, 0, 2, None, 14)] + [Tu([(np.cos(a) * 0.14, 0.03, np.sin(a) * 0.14), (np.cos(a) * 0.155, 0.20, np.sin(a) * 0.155), (np.cos(a) * 0.14, 0.36, np.sin(a) * 0.14), (np.cos(a) * 0.095, 0.42, np.sin(a) * 0.095)], 0.009, 0, seg=5, n=10, glow=0.2) for a in np.linspace(0, 2 * PI, 9)[:-1]]
    return ms + [St(0.10, 0, 0.22, 0, 1, None, 0.05, Rz(12), glow=1.0)] + [Sp(0.014, 0.014, 0.014, np.cos(a) * 0.09, y, np.sin(a) * 0.09, 1, None, 6, 4, glow=1.0) for a, y in ((0.4, 0.12), (2.2, 0.31), (4.1, 0.15), (5.2, 0.29))]


# ------------------------------------------------------------------------------------------------ trophees du musee
def socle_t(rang):
    """Deux marches de bois et une plaque ; l'or ajoute des lauriers."""
    r = 0.17 + 0.02 * rang; ms = [Cy(r, r * 0.96, 0.07, 0, 0, 0, 2, None, 22), Cy(r * 0.82, r * 0.78, 0.06, 0, 0.07, 0, 2, None, 22), Cy(r * 0.70, r * 0.70, 0.022, 0, 0.128, 0, 0, None, 22)]
    pl = B(0.13, 0.036, 0.012, 0, 0.018, r * 0.965, 0, r=0.004); ms.append(pl); ms.append(St(0.013, 0, 0.036, r * 0.99, 1, None, 0.006))
    if rang == 3:
        for s in (-1, 1):
            q = [(s * (0.05 + 0.155 * np.sin(a)), 0.17 + 0.20 - 0.20 * np.cos(a), -0.075) for a in np.linspace(0.05, 2.1, 9)]; ms.append(Tu(q, 0.0085, 0, seg=6))
            for k in range(1, 8): x, y, z = q[k]; ms += [Sp(0.016, 0.034, 0.010, x + s * 0.018, y + 0.016, z, 0, None, 7, 5), Sp(0.014, 0.028, 0.009, x - s * 0.018, y + 0.014, z, 1, None, 7, 5)]
    return ms, 0.15


def t_poisson(rang):
    """Un poisson bondit au-dessus d'une vague."""
    ms, y = socle_t(rang); k = 0.80 + 0.14 * rang; a = np.linspace(-1.05, 1.0, 13); P = np.array([(np.sin(t) * 0.165 * k, y + (0.075 + np.cos(t) * 0.165) * k, 0) for t in a]); e = np.sin(np.linspace(0.12, PI - 0.05, 13)) ** 0.7
    c = Tu([tuple(p) for p in P], list(0.012 + 0.052 * k * e), 0, seg=12); c.v[:, 2] *= 0.62; c.recompute_normals(); ms.append(c); q = P[0]; d = np.array([-np.cos(a[0]), np.sin(a[0]) * -1 * -1, 0]); 
    for s in (0.55, -0.55): b = np.arctan2(-0.62, -0.78) + s; ms.append(Tu([tuple(q), tuple(q + np.array([np.cos(b), np.sin(b), 0]) * 0.045 * k), tuple(q + np.array([np.cos(b), np.sin(b), 0]) * 0.095 * k)], [0.010, 0.022 * k, 0.006], 1, seg=8, n=6))
    top = P[6]; ms += [M_.Ex([(-0.066 * k, 0.034 * k), (-0.052 * k, 0.098 * k), (-0.020 * k, 0.092 * k), (0.020 * k, 0.066 * k), (0.052 * k, 0.032 * k), (0.0, 0.020 * k)], 0.014, top[0], top[1], 0, 2, bevel=0.004), Tu([(P[5][0], y - 0.01, -0.004), (P[5][0] - 0.010, y + 0.07 * k, -0.004), (P[5][0], P[5][1] - 0.030 * k, 0)], 0.0085, 0, seg=7, n=7)] + [Sp(0.011 * k, 0.011 * k, 0.007, P[10][0] + 0.006, P[10][1] + 0.014 * k, s * 0.031 * k, 0, H("#3B3560"), 7, 5) for s in (-1, 1)] + [Sp(0.030 * k, 0.016 * k, 0.008, P[7][0], P[7][1] - 0.010 * k, s * 0.040 * k, 1, None, 8, 5) for s in (-1, 1)]
    for j in range(5): b = -1.9 + j * 0.95; ms.append(Tu([(np.cos(b) * 0.075 * k, y - 0.012, np.sin(b) * 0.055 * k), (np.cos(b) * 0.088 * k, y + 0.042 * k, np.sin(b) * 0.066 * k), (np.cos(b) * 0.056 * k, y + 0.070 * k, np.sin(b) * 0.040 * k)], [0.024 * k, 0.017 * k, 0.005], 1, seg=8, n=7))
    return ms


def t_insecte(rang):
    """Un papillon s'envole d'une tige."""
    ms, y = socle_t(rang); k = 0.80 + 0.14 * rang; c = np.array([0, y + 0.235 * k, 0.012]); ms += [Tu([(0, y - 0.01, 0), (0.024, y + 0.09 * k, 0.0), tuple(c - (0, 0.055 * k, 0))], 0.0085, 0, seg=7, n=8), Sp(0.012 * k, 0.060 * k, 0.012 * k, *c, 0, None, 9, 8), Sp(0.017 * k, 0.017 * k, 0.017 * k, c[0], c[1] + 0.068 * k, c[2], 0, None, 9, 7)]
    ms += [Tu([(0.004 * s, c[1] + 0.078 * k, c[2]), (0.026 * s * k, c[1] + 0.120 * k, c[2] + 0.004), (0.050 * s * k, c[1] + 0.128 * k, c[2] + 0.008)], 0.0036, 0, seg=5, n=6) for s in (-1, 1)] + [Sp(0.0075, 0.0075, 0.0075, 0.050 * s * k, c[1] + 0.128 * k, c[2] + 0.008, 1, None, 6, 4) for s in (-1, 1)]
    up = [(0.006, 0.000), (0.050, 0.110), (0.110, 0.150), (0.160, 0.140), (0.168, 0.090), (0.140, 0.030), (0.080, -0.008), (0.020, -0.016)]; dn = [(0.008, -0.006), (0.070, -0.012), (0.120, -0.034), (0.128, -0.080), (0.100, -0.118), (0.062, -0.110), (0.030, -0.070)]
    for s in (-1, 1):
        for poly, z in ((up, 0), (dn, 1)):
            w = M_.Ex([(x * k, v * k) for x, v in poly][::1], 0.013, 0, 0, 0, z + 1, bevel=0.004); w.transform(T(*c) @ Ry(-20 * s) @ (np.diag([s, 1, 1, 1]).astype(float)))
            ms.append(w)
        for x, v, r in ((0.112, 0.098, 0.021), (0.084, -0.066, 0.017)): b = Sp(r * k, r * k, 0.011, 0, 0, 0, 1 if v > 0 else 0, None, 10, 6); b.transform(T(*c) @ Ry(-20 * s) @ T(s * x * k, v * k, 0)); ms.append(b)
    return ms


def t_fossile(rang):
    """Une ammonite dressee, aux cotes bien marquees."""
    ms, y = socle_t(rang); k = 0.80 + 0.14 * rang; n = 60; t = np.linspace(0, 1, n); a = 1.0 - t * 2 * PI * 2.35; R = (0.118 * np.exp(-1.55 * t) + 0.004) * k; w = 0.052 * np.exp(-1.45 * t) * k * (1 + 0.10 * np.cos(t * 2 * PI * 26)); c = np.array([0, y + 0.150 * k, 0])
    ms.append(Tu([tuple(c + (np.cos(x) * r, np.sin(x) * r, 0)) for x, r in zip(a, R)], list(w), 0, seg=11)); ms += [Sp(0.020 * k, 0.020 * k, 0.030 * k, *c, 1, None, 9, 7), Tu([(-0.05, y - 0.01, 0), (0, y + 0.018, 0), (0.05, y - 0.01, 0)], 0.022, 0, seg=8, n=7)]; p = c + (np.cos(1.0) * R[0], np.sin(1.0) * R[0], 0); ms.append(Sp(0.040 * k, 0.040 * k, 0.050 * k, *p, 1, None, 11, 8)); return ms


def t_musee():
    """La grande coupe du conservateur : tout le musee reuni."""
    ms = [Cy(0.27, 0.26, 0.09, 0, 0, 0, 2, None, 26), Cy(0.22, 0.21, 0.08, 0, 0.09, 0, 2, None, 26), Cy(0.185, 0.185, 0.03, 0, 0.165, 0, 0, None, 26), La([(0, 0), (0.090, 0), (0.040, 0.05), (0.034, 0.12), (0.070, 0.16), (0.190, 0.27), (0.232, 0.42), (0.238, 0.52), (0.252, 0.545), (0.222, 0.545), (0.205, 0.42), (0, 0.24)], 0, 0.19, 0, 0, None, seg=28)]
    ms += [Tu([(s * 0.222, 0.66, 0), (s * 0.350, 0.68, 0), (s * 0.345, 0.50, 0), (s * 0.165, 0.45, 0)], 0.018, 0, seg=8, n=14) for s in (-1, 1)] + [St(0.105, 0, 0.555, 0.222, 1, None, 0.04, glow=0.5), St(0.15, 0, 0.90, 0, 0, None, 0.08, glow=0.6), Sp(0.200, 0.030, 0.200, 0, 0.700, 0, 1, None, 20, 6, glow=0.4)]
    return ms + [Sp(0.020, 0.020, 0.020, np.cos(b) * 0.215, 0.105, np.sin(b) * 0.215, 1, None, 7, 5) for b in np.linspace(0, 2 * PI, 11)[:-1]]


# ------------------------------------------------------------------------------------------------ niveaux eleves et souvenirs de la ville
def comete(rang):
    """Une comete qui s'eleve de son socle, sa traine encore accrochee ; une petite etoile de plus a chaque rang."""
    ms, y = socle_t(2); t = np.linspace(0, 1, 24)
    def traine(dx, dz, x0, r0, r1, zone, glow): return Tu([(x0 + (0.075 + dx - x0) * q ** 1.7, y + 0.002 + 0.300 * np.sin(q * PI / 2) ** 0.95, 0.055 * np.sin(q * PI) + dz * (1 - q * 0.6)) for q in t], list(r0 + (r1 - r0) * t ** 1.2), zone, seg=10, glow=glow)
    ms += [traine(0.0, 0.0, -0.105, 0.006, 0.046, 1, 0.35), traine(-0.030, -0.018, -0.130, 0.004, 0.024, 0, 0.2), traine(0.036, 0.016, -0.070, 0.004, 0.022, 0, 0.2)]
    ms += [La([(0, 0), (0.060, 0), (0.044, 0.014), (0.020, 0.026), (0, 0.028)], -0.100, y - 0.004, 0, 0, None, seg=14), St(0.118, 0.092, y + 0.338, 0, 0, None, 0.062, Rz(-16), glow=0.7), St(0.066, 0.092, y + 0.338, 0.034, 1, None, 0.016, Rz(-16), glow=0.9)]
    for j in range(rang): a = 2.55 - j * 0.52; ms.append(St(0.027, 0.02 + np.cos(a) * 0.185, y + 0.175 + np.sin(a) * 0.150, 0.03, 1, None, 0.013, Rz(20 * j), glow=0.9))
    return ms


def mini_tour():
    """La grande tour de Belle-Etoile, haut-de-forme compris, a poser sur une commode."""
    ms = [Cy(0.165, 0.160, 0.035, 0, 0, 0, 2, None, 22), Cy(0.140, 0.135, 0.020, 0, 0.035, 0, 0, None, 22)]
    for y, r, h, z in ((0.055, 0.088, 0.125, 2), (0.185, 0.074, 0.105, 0), (0.295, 0.060, 0.090, 0)):
        ms += [Cy(r, r * 0.955, h, 0, y, 0, z, H("#FFF3DE") if z == 2 else None, 18), Cy(r * 1.10, r * 1.10, 0.012, 0, y + h - 0.004, 0, 1, None, 18)]
        ms += [B(0.017, 0.032, 0.012, np.sin(b) * r * 0.985, y + h * f, np.cos(b) * r * 0.985, 0, H("#FFD98A"), r=0.003, glow=1.0, M=Ry(np.degrees(b))) for b in np.linspace(0, 2 * PI, 7)[:-1] for f in ((0.22, 0.60) if h > 0.1 else (0.35,))]
    for s in range(4): b = s * PI / 2; ms.append(M_.Cy(0.030, 0.030, 0.010, 0, 0, 0, 0, H("#FFF8E6"), 14, 0.6, T(np.sin(b) * 0.060, 0.345, np.cos(b) * 0.060) @ Ry(np.degrees(b)) @ Rx(90)))
    return ms + [La([(0, 0), (0.098, 0.004), (0.104, 0.014), (0.060, 0.016), (0.052, 0.030), (0.054, 0.085), (0, 0.088)], 0, 0.386, 0, 0, None, seg=22), La([(0.0535, 0), (0.0565, 0.004), (0.0565, 0.018), (0.0535, 0.022)], 0, 0.405, 0, 1, None, seg=22), St(0.036, 0, 0.515, 0, 1, None, 0.016, glow=1.0), Tu([(0, 0.47, 0), (0, 0.50, 0)], 0.005, 1, seg=5, n=2)]


def mini_roue():
    """La Grande Roue en modele reduit ; les nacelles se balancent quand on souffle dessus."""
    c = np.array([0, 0.335, 0]); R = 0.215; ms = [B(0.36, 0.035, 0.20, 0, 0, 0, 2, r=0.012), B(0.32, 0.018, 0.16, 0, 0.035, 0, 0, r=0.008)]
    for z in (-0.062, 0.062): ms += [Tu([(s * 0.115, 0.05, z * 1.15), (0, c[1], z)], 0.010, 0, seg=7, n=2) for s in (-1, 1)] + [Tu([(np.cos(t) * R, c[1] + np.sin(t) * R, z * 0.66) for t in np.linspace(0, 2 * PI, 37)], 0.0075, 1, seg=6, caps=False)] + [Tu([(np.cos(t) * 0.02, c[1] + np.sin(t) * 0.02, z * 0.66), (np.cos(t) * R, c[1] + np.sin(t) * R, z * 0.66)], 0.004, 1, seg=5, n=2) for t in np.linspace(0, 2 * PI, 11)[:-1]]
    cs = ("#FF8D78", "#FFD35C", "#7CC7E8", "#A6D98A", "#C9A2F5")
    for i, t in enumerate(np.linspace(0, 2 * PI, 11)[:-1]): x, y = np.cos(t) * R, c[1] + np.sin(t) * R; ms += [Tu([(x, y, -0.044), (x, y, 0.044)], 0.004, 0, seg=5, n=2), La([(0, 0), (0.024, 0.004), (0.030, 0.020), (0.026, 0.030), (0, 0.028)], x, y - 0.050, 0, 0, H(cs[i % 5]), seg=10), La([(0.028, 0), (0.020, 0.010), (0, 0.016)], x, y - 0.010, 0, 0, H("#FFFFFF"), seg=10)]
    return ms + [Tu([(0, c[1], -0.075), (0, c[1], 0.075)], 0.016, 0, seg=9, n=2), St(0.052, 0, c[1], 0.080, 1, None, 0.016, glow=0.9)]


def mini_paquebot():
    """L'Etoile des Mers, sur son berceau de bois."""
    n = 21; xs = np.linspace(-0.30, 0.32, n); demi = 0.072 * np.clip(1 - np.clip((xs - 0.10) / 0.225, 0, 1) ** 2.2, 0, 1) ** 0.72; ms = [B(0.44, 0.028, 0.14, 0, 0, 0, 2, r=0.010)] + [B(0.030, 0.050, 0.11, x, 0.025, 0, 2, r=0.008) for x in (-0.15, 0.13)]
    def coque(k0, k1, zone, c=None):
        for s in (-1, 1):
            V = [(x + 0.030 * k * (x > 0.25), 0.070 + 0.105 * k + 0.028 * k * np.clip((x - 0.05) / 0.27, 0, 1) ** 2, s * d * (0.70 + 0.30 * k ** 0.6)) for k in np.linspace(k0, k1, 4) for x, d in zip(xs, demi)]; m = M_.Mesh(V, M_.grid_faces(4, n)); m.recompute_normals(); m.smooth_normals_by_position()
            if np.mean(m.n[:, 2] * s) < 0: m.f = m.f[:, ::-1]; m.n = -m.n
            m.color(M_.col(_z(zone, c), c)); ms.append(M_.z2(m, _z(zone, c)))
    coque(0, 0.34, 1); coque(0.34, 0.42, 0, H("#FFFFFF")); coque(0.42, 1.0, 0); ms.append(B(0.012, 0.100, 0.105, -0.298, 0.072, 0, 0, r=0.004))
    ms += [B(0.50, 0.010, 0.120, -0.035, 0.164, 0, 0, H("#D9B58A"), r=0.004), B(0.33, 0.045, 0.092, -0.045, 0.174, 0, 0, H("#FFFFFF"), r=0.010), B(0.35, 0.006, 0.106, -0.045, 0.218, 0, 0, H("#F1E8EA"), r=0.002), B(0.25, 0.040, 0.076, -0.045, 0.224, 0, 0, H("#FFFFFF"), r=0.010), B(0.06, 0.040, 0.080, 0.055, 0.262, 0, 0, H("#FFFFFF"), r=0.008)]
    ms += [Sp(0.008, 0.009, 0.004, x, 0.197, s * 0.047, 0, H("#FFD98A"), 7, 5, glow=1.0) for x in np.linspace(-0.18, 0.09, 8) for s in (-1, 1)] + [Sp(0.007, 0.007, 0.004, x, 0.142, s * 0.071, 1, None, 7, 5) for x in np.linspace(-0.24, 0.09, 9) for s in (-1, 1)]
    for x, k in ((-0.05, 1.0), (-0.12, 0.86)): ms += [Cy(0.024 * k, 0.022 * k, 0.062 * k, x, 0.262, 0, 0, None, 14), Cy(0.036 * k, 0.036 * k, 0.005, x, 0.262, 0, 0, None, 14), Cy(0.0252 * k, 0.0248 * k, 0.012, x, 0.272, 0, 1, None, 14)]
    return ms + [Tu([(0.20, 0.17, 0), (0.195, 0.36, 0)], 0.0035, 2, seg=5, n=2), Tu([(-0.25, 0.17, 0), (-0.255, 0.30, 0)], 0.003, 2, seg=5, n=2), Tu([(0.33, 0.205, 0), (0.195, 0.355, 0), (-0.05, 0.325, 0), (-0.255, 0.298, 0)], 0.0022, 1, seg=4, n=20), St(0.016, 0.262, 0.150, 0.062, 1, None, 0.006, glow=0.6)]


METAUX = [("bronze", "de bronze", ["#C98652", "#F2C9A0", "#6E4B3A"]), ("argent", "d'argent", ["#C9CEDA", "#FFFFFF", "#4B4A6C"]), ("or", "d'or", ["#F2B73A", "#FFE9A8", "#6E3F4E"])]
TROPHEES = {"poisson": (t_poisson, "Trophée %s du pêcheur", "Le poisson a posé sans bouger. Enfin, presque."), "insecte": (t_insecte, "Trophée %s de l'entomologiste", "Il bat des ailes dès que tu regardes ailleurs."), "fossile": (t_fossile, "Trophée %s du chercheur d'os", "Il a attendu ce moment pendant cent millions d'années.")}


L = lambda y, e, d, c: dict(lum=[0, y, 0, e, d, c])
OBJETS = {
    "relique_conque": (conque, "Conque du Rêveur", "f", "deco", "partout", [["#F6C9D6", "#FFF3E6", "#E9927E"], ["#BFE3F2", "#FFFFFF", "#7FB9D9"], ["#E3D4FF", "#FFF6FF", "#A48AD6"]], 13, "Colle ton oreille : ce n'est pas la mer. C'est quelqu'un qui dort bien.", dict(rond=True, **L(0.5, 0.4, 2.6, "#ffd9e4"))),
    "relique_flocon": (flocon, "Flocon éternel", "m", "deco", "partout", [["#CFEFFF", "#FFFFFF", "#8FA6D6"], ["#E6DCFF", "#FFFFFF", "#A48AD6"], ["#D3F7EC", "#FFFFFF", "#7FBFB0"]], 13, "Il a refusé de fondre. Par principe.", dict(rond=True, **L(0.78, 0.8, 3.4, "#cfeaff"))),
    "relique_feuille": (feuille_ambre, "Feuille d'ambre", "f", "deco", "partout", [["#F2A540", "#FFE3A0", "#9A6B45"], ["#E98B5A", "#FFE0B0", "#7A4F36"], ["#D9B64A", "#FFF1C0", "#6E8A54"]], 25, "Mille automnes dans une goutte de miel.", dict(rond=True, **L(0.55, 0.7, 3.0, "#ffc873"))),
    "statue_or": (statue_or, "Statue d'or", "f", "deco", "dehors", [["#F2B73A", "#FFE9A8", "#F1E6D6"], ["#F2B73A", "#FFFFFF", "#6E5FA8"]], 30, "Elle te ressemble un peu. Surtout le soir.", dict(rond=True, **L(1.2, 1.1, 4.6, "#ffe0a0"))),
    "souvenir_fleurs": (s_fleurs, "Corbeille de mai", "f", "deco", "partout", [["#FF9FB2", "#FFFFFF", "#C99A6B"], ["#8CC4F4", "#FFFFFF", "#D9CEBE"]], 1, "Souvenir de la fête des fleurs. Elle sent encore bon.", {}),
    "souvenir_peche": (s_peche, "Coupe du pêcheur", "f", "deco", "partout", [["#F2C24E", "#7FB9D9", "#8A5A3B"], ["#C9CEDA", "#FF9E7A", "#4B4A6C"]], 1, "Souvenir du concours de pêche. Le poisson a signé.", {}),
    "souvenir_musique": (s_musique, "Boîte à refrains", "f", "deco", "partout", [["#F2C24E", "#8F7EE6", "#E58A72"], ["#FFFFFF", "#FF8D78", "#6CC9AD"]], 1, "Souvenir de la fête de la musique. Elle fredonne quand il pleut.", {}),
    "souvenir_recoltes": (s_recoltes, "Citrouille rieuse", "f", "deco", "partout", [["#F0955A", "#FFE08A", "#6E8A54"], ["#F6E7CD", "#FFD166", "#8A6A48"]], 1, "Souvenir de la fête des récoltes. Elle rit de ses propres blagues.", L(0.22, 0.8, 2.8, "#ffc46a")),
    "souvenir_lanternes": (s_lanternes, "Lanterne des vœux", "f", "deco", "partout", [["#F2C24E", "#FFE3A0", "#8A4F6B"], ["#C9CEDA", "#D9F2FF", "#4A5A8E"]], 1, "Souvenir de la nuit des lanternes. Un vœu y dort encore.", L(0.24, 1.2, 4.0, "#ffd590")),
    "souvenir_neige": (s_neige, "Boule à neige", "f", "deco", "partout", [["#F2C24E", "#E6F4FF", "#C0605A"], ["#C9CEDA", "#E6F4FF", "#4A6E8E"]], 1, "Souvenir de la fête d'hiver. Il y neige même en août.", {}),
    "souvenir_voeux": (s_voeux, "Étoile en bocal", "f", "deco", "partout", [["#E6F4FF", "#FFE08A", "#C99A6B"], ["#E6DCFF", "#FFC9DC", "#6E5FA8"]], 1, "Souvenir de la nuit des vœux. Elle est là de son plein gré.", L(0.24, 1.0, 3.4, "#ffe9a0")),
}


for _k, (_f, _n, _d) in TROPHEES.items():
    for _r, (_m, _de, _v) in enumerate(METAUX): OBJETS["trophee_%s_%d" % (_k, _r + 1)] = ((lambda f=_f, r=_r + 1: f(r)), _n % _de, "m", "deco", "partout", [_v, [_v[0], _v[1], "#8A5A3B"]], 1, _d, dict(rond=True))
OBJETS["trophee_musee"] = (t_musee, "Grande coupe du musée", "f", "deco", "partout", [["#F2B73A", "#FFE9A8", "#6E5FA8"], ["#F2B73A", "#FFFFFF", "#8A5A3B"]], 1, "Quasar l'a fait graver. Il a pleuré sur le graveur.", dict(rond=True, **L(0.7, 0.8, 3.2, "#ffe0a0")))


for _r, (_n, _v, _d) in enumerate([
        ("Comète de cuivre", ["#C98652", "#F6CFA8", "#6E4B3A"], "Niveau 40. Elle passe tous les soixante-seize ans, sauf ici : elle est restée."),
        ("Comète d'argent", ["#C9CEDA", "#FFFFFF", "#4B4A6C"], "Niveau 50. La lune l'a trouvée un peu voyante."),
        ("Comète d'or", ["#F2B73A", "#FFE9A8", "#6E3F4E"], "Niveau 60. Elle laisse des paillettes sur la commode."),
        ("Comète de cristal", ["#8FD8EE", "#E9FBFF", "#4A5A8E"], "Niveau 80. On voit au travers, et de l'autre côté il y a encore du ciel."),
        ("Comète d'aurore", ["#F58FC2", "#C9F2E4", "#5A3FA0"], "Niveau 100. Personne n'avait prévu que tu irais jusque-là.")]):
    OBJETS["comete_%d" % (_r + 1)] = ((lambda r=_r + 1: comete(r)), _n, "f", "deco", "partout", [_v, [_v[0], _v[1], "#8A5A3B"]], 1, _d, dict(rond=True, **L(0.45, 0.5 + 0.12 * _r, 3.0 + 0.3 * _r, "#ffe6b8")))
OBJETS["mini_tour"] = (mini_tour, "Grande tour miniature", "f", "deco", "partout", [["#3F4C8C", "#F2B73A", "#8A5A3B"], ["#C9485B", "#FFE08A", "#5A4A6E"], ["#3E8E86", "#FFE9A8", "#8A6A48"]], 1, "Souvenir de Belle-Étoile. À minuit, si l'on tend l'oreille, elle sonne tout bas.", dict(rond=True, **L(0.35, 0.8, 3.0, "#ffdc9a")))
OBJETS["mini_roue"] = (mini_roue, "Grande Roue miniature", "f", "deco", "partout", [["#F08A7A", "#FFF3DE", "#8A5A3B"], ["#6CC9AD", "#FFFFFF", "#5A4A6E"], ["#8F7EE6", "#FFE08A", "#6E4B3A"]], 1, "Souvenir de Belle-Étoile. Les fourmis font la queue.", dict(**L(0.35, 0.6, 2.8, "#ffe6b8")))
OBJETS["mini_paquebot"] = (mini_paquebot, "Maquette du paquebot", "f", "deco", "partout", [["#3F5E9E", "#D9584F", "#A8744C"], ["#2F7F7A", "#F2B33D", "#8A5A3B"], ["#5A4A8E", "#FF9F8E", "#6E4B3A"]], 1, "L'Étoile des Mers, en plus petit. La corne marche, mais il faut avoir de très petites lèvres.", {})


def main():
    sys.path.insert(0, os.path.join(ROOT, "tools", "contenu")); from progression import tot        # catalogue deja au rythme du jeu
    p = os.path.join(ROOT, "data/meubles.json"); base = json.load(open(p)); out = base["objets"]; ms = {}
    # la palette du moteur est comptee (224 couleurs) : les derniers venus prennent la couleur existante la plus proche
    neufs = [k for k in OBJETS if k.startswith(("comete_", "mini_"))]; connues = sorted({c.lower() for k, o in out.items() if k not in neufs for v in o.get("var", []) for c in v}); rvb = np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in connues], float)
    proche = lambda c: connues[int(np.argmin(np.sum((rvb - [int(c[i:i + 2], 16) for i in (1, 3, 5)]) ** 2 * [0.30, 0.59, 0.11], 1)))].upper()
    for iid, (fn, nom, gen, cat, lieu, var, niv, desc, ex) in OBJETS.items():
        if iid in neufs: var = [[proche(c) for c in v] for v in var]; ex = {k: ([*v[:5], "#ffe0a0"] if k == "lum" else v) for k, v in ex.items()}
        m = finish(fn()); size, h = measure(m); ms[iid] = m; size = [max(s, 0.3) for s in size]
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="reliques", taille=size, h=h, prix=0, niv=tot(niv) if base.get("rythme") else niv, recette={}, var=var, desc=desc, exclu=True); d.update(ex); out[iid] = d
    print(save_static(os.path.join(ROOT, "assets/models/meubles_reliques.glb"), ms)); json.dump(base, open(p, "w"), ensure_ascii=False, indent=1); print(len(out), "objets")


if __name__ == "__main__":
    main()
