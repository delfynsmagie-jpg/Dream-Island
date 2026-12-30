"""Les compagnons de la Galerie des Merveilles : quatre petits animaux, et quatre creatures que l'on ne croise nulle part ailleurs.

python3 tools/art/galerie_betes.py [noms]   -> assets/models/bete_*.glb, data/betes_points.json
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from compagnons import *  # noqa: E402,F403
from compagnons import H, P, Bete, quatre, corps_quatre, queue, forme, zone, teinte, bille, oeil, oreille, collier, et, ou, ROOT, NOIR, BLANC, ROSE  # noqa: E402
from meshlib import *  # noqa: E402,F403

sin, cos, PI = np.sin, np.cos, np.pi


def pointe(a, b, r, z=1, seg=5, c=(1, 1, 1), glow=0.0, n=2):
    a, b = np.array(a, float), np.array(b, float); q = sweep(np.array([a + (b - a) * t for t in np.linspace(0, 1, n + 1)]), np.linspace(r, r * 0.06, n + 1), seg, "objet", c); q.c[:, 3] = 1; return zone(q, z, glow)


def ruban_(pts, r, z=3, seg=6, n=14, glow=0.0, c=(1, 1, 1)):
    q = sweep(np.array(pts, float), r, seg, "objet", c, n=n); teinte(q); q.c[:, 3] = 1; return zone(q, z, glow)


def plume(L, w, M, z=1, glow=0.0, ep=0.006, courbe=0.0):
    a = [(0, -w * 0.30), (L * 0.35, -w * 0.62), (L * 0.75, -w * 0.45), (L, 0.0), (L * 0.75, w * 0.50), (L * 0.35, w * 0.62), (0, w * 0.30)]; q = extrude([(x, y) for x, y in a], ep, "objet", (1, 1, 1), 0.0016); q.v[:, 1] += courbe * (q.v[:, 0] / L) ** 2; q.recompute_normals(); q.transform(M); teinte(q); q.c[:, 3] = 1; return zone(q, z, glow)


def herisson():
    c, hr = (0, 0.150, 0.108), 0.066; b = quatre("herisson", 0.112, None, c, hr, 0.044, 0.055, 0.0185, 0.062, dict(genre="m"), ((0, 0.085, -0.115), (0, 0.082, -0.128)), (0, 0.158, 0.156), [("OreilleG", "Tete", (0.046, 0.200, 0.098)), ("OreilleD", "Tete", (-0.046, 0.200, 0.098))])
    corps_quatre(b, 0.112, (0.092, 0.082, 0.112), 0.044, 0.055, 0.0185, 0.062, None, 1000, pattes=0.9, ventre=-0.9, toute=lambda v, n: np.full(len(v), 1.0))
    def tete(p): return smin(sd_ellipsoid(p, c, (0.074, 0.062, 0.066)), sd_ellipsoid(p, (0, 0.136, 0.166), (0.028, 0.023, 0.036)), 0.034)
    b.dur("Tete", forme(tete, (-0.10, 0.07, 0.02), (0.10, 0.24, 0.22), 700, 2), bille((0.0125, 0.011, 0.011), (0, 0.143, 0.203), NOIR)); b.dur("Yeux", *[oeil(0.037 * s, 0.164, 0.156, 0.0140, (0.46, 0.05, 1), 1.18) for s in (1, -1)])
    for s in (1, -1): b.dur("Tete", bille((0.013, 0.008, 0.005), (0.052 * s, 0.137, 0.150), H("#F7A8B4"), seg=9, rings=6)); b.dur("OreilleG" if s > 0 else "OreilleD", oreille((0.046 * s, 0.194, 0.098), (0.068 * s, 0.226, 0.094), 0.020, 2.2, "ronde", True, 140))
    # les piquants : une spirale reguliere sur le dos, couches vers l'arriere
    N = 210
    for k in range(N):
        y = 1 - 1.22 * (k + 0.5) / N; r = np.sqrt(max(0, 1 - y * y)); a = k * 2.39996; n = np.array([cos(a) * r, y, sin(a) * r])
        if y < -0.02 or n[2] > 0.70 or (n[2] > 0.45 and y < 0.45): continue
        o = np.array([0, 0.116, -0.004]) + n * np.array([0.090, 0.082, 0.112]); u = n * np.array([1, 1, 1]) + np.array([0, 0.10, -0.55]); u /= np.linalg.norm(u); L = 0.044 + 0.010 * sin(k * 3.1); b.dur("Racine", pointe(o - u * 0.010, o + u * L, 0.0100, 1 if k % 3 else 3, 5))
    for k in range(26): a = -1.35 + 2.7 * k / 25; j = k % 2; o = np.array([sin(a) * 0.070, 0.158 + cos(a) * 0.052, 0.098 - 0.020 * j]); u = np.array([sin(a) * 0.75, cos(a) * 0.80, -0.42]); u /= np.linalg.norm(u); b.dur("Tete", pointe(o - u * 0.006, o + u * 0.040, 0.0090, 1 if j else 3, 5))
    b.dur("Queue1", bille((0.016, 0.014, 0.018), (0, 0.082, -0.118), (1, 1, 1), 2)); return b.dur("Collier", collier((0, 0.116, 0.058), 0.0690, 0.040, -1.15))


def renardeau():
    c, hr = (0, 0.302, 0.124), 0.098; b = quatre("renardeau", 0.168, None, c, hr, 0.043, 0.080, 0.0225, 0.114, dict(genre="m"), ((0, 0.182, -0.112), (0, 0.225, -0.205)), (0, 0.310, 0.196), [("OreilleG", "Tete", (0.060, 0.374, 0.112)), ("OreilleD", "Tete", (-0.060, 0.374, 0.112))])
    corps_quatre(b, 0.168, (0.071, 0.069, 0.124), 0.043, 0.080, 0.0225, 0.114, ((0, 0.242, 0.098), 0.054, 0.050), pattes=0.0)
    def tete(p):
        d = sd_ellipsoid(p, c, (0.106, 0.086, 0.090)); d = smin(d, sd_ellipsoid(p, (0, 0.274, 0.210), (0.034, 0.027, 0.054)), 0.040)
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.074 * s, 0.276, 0.130), (0.046, 0.036, 0.048)), 0.03)
        return d
    m = forme(tete, (-0.14, 0.18, 0.0), (0.14, 0.41, 0.29), 1050, lambda v, n: et(0.292 - 0.42 * np.clip(np.abs(v[:, 0]) - 0.040, 0, 1) + 0.18 * np.clip(0.215 - v[:, 2], -1, 0) - v[:, 1] + 0.55 * np.clip(np.abs(v[:, 0]) - 0.055, 0, 1), v[:, 2] - 0.075)); b.dur("Tete", m, bille((0.0140, 0.0115, 0.011), (0, 0.283, 0.263), NOIR))
    b.dur("Yeux", *[oeil(0.049 * s, 0.316, 0.194, 0.0195, (0.40, 0.03, 1), 1.20, "#D99A3E") for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")): b.dur(n, oreille((0.060 * s, 0.360, 0.110), (0.106 * s, 0.482, 0.102), 0.042, 2.3, "pointue", True, 300), pointe((0.100 * s, 0.462, 0.098), (0.108 * s, 0.492, 0.100), 0.0130, 0, 7, NOIR))
    for sx in (1, -1):
        for sz, nom in ((1, "PatteAvG" if sx > 0 else "PatteAvD"), (-1, "PatteArG" if sx > 0 else "PatteArD")): b.dur(nom, bille((0.0290, 0.0215, 0.0365), (0.045 * sx, 0.0190, 0.080 * sz + 0.011), H("#4A2E3A"), 0, 16, 11), bille((0.0276, 0.034, 0.0276), (0.0445 * sx, 0.036, 0.080 * sz + 0.001), H("#4A2E3A"), 0, 16, 11))
    queue(b, [(0, 0.180, -0.104), (0, 0.196, -0.170), (0, 0.246, -0.236), (0, 0.322, -0.262), (0, 0.376, -0.244)], [0.018, 0.038, 0.052, 0.045, 0.010], 520, bout=0.088); return b.dur("Collier", collier((0, 0.216, 0.090), 0.058, 0.056, -0.28))


def panda_roux():
    c, hr = (0, 0.290, 0.118), 0.100; b = quatre("panda_roux", 0.166, None, c, hr, 0.048, 0.076, 0.0265, 0.106, dict(genre="m"), ((0, 0.176, -0.118), (0, 0.206, -0.215)), (0, 0.296, 0.196), [("OreilleG", "Tete", (0.072, 0.358, 0.106)), ("OreilleD", "Tete", (-0.072, 0.358, 0.106))])
    corps_quatre(b, 0.166, (0.084, 0.078, 0.122), 0.048, 0.076, 0.0265, 0.106, ((0, 0.234, 0.092), 0.062, 0.056), pattes=0.076, ventre=0.02)
    def tete(p):
        d = sd_ellipsoid(p, c, (0.114, 0.092, 0.092)); d = smin(d, sd_ellipsoid(p, (0, 0.262, 0.200), (0.040, 0.030, 0.036)), 0.034)
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.078 * s, 0.264, 0.126), (0.050, 0.042, 0.050)), 0.03)
        return d
    b.dur("Tete", forme(tete, (-0.15, 0.17, 0.0), (0.15, 0.41, 0.26), 1050, 1), bille((0.0155, 0.0115, 0.010), (0, 0.276, 0.234), NOIR))
    for s in (1, -1):                                                    # le masque clair : joues, museau, sourcils
        for r_, q, t in (((0.036, 0.026, 0.012), (0.070 * s, 0.252, 0.176), (0.52 * s, -0.25, 1)), ((0.022, 0.014, 0.010), (0.050 * s, 0.340, 0.183), (0.36 * s, 0.42, 1)), ((0.024, 0.019, 0.016), (0.018 * s, 0.256, 0.222), (0.2 * s, -0.1, 1))): e = ellipsoid(r_, (0, 0, 0), 14, 9, "objet", H("#FFF6EA")); e.transform(T(*q) @ _tour(t)); e.c[:, 3] = 1; b.dur("Tete", zone(e, 0))
        e = ellipsoid((0.011, 0.030, 0.007), (0, 0, 0), 11, 8, "objet", H("#7A3A2E")); e.transform(T(0.060 * s, 0.270, 0.190) @ _tour((0.45 * s, -0.1, 1)) @ Rz(24 * s)); e.c[:, 3] = 1; b.dur("Tete", zone(e, 0))
    b.dur("Yeux", *[oeil(0.047 * s, 0.301, 0.201, 0.0185, (0.36, 0.03, 1), 1.16) for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")): b.dur(n, oreille((0.070 * s, 0.350, 0.104), (0.104 * s, 0.418, 0.098), 0.036, 2.3, "ronde", True, 240))
    q0 = np.array([0, 0.176, -0.110]); pts = [(0, 0.176, -0.110), (0, 0.178, -0.185), (0, 0.206, -0.262), (0, 0.268, -0.318), (0, 0.338, -0.322)]; rr = [0.026, 0.044, 0.050, 0.046, 0.020]
    def fn(p): return sd_tube(p, pts, rr, 16)
    a = np.array(pts); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(a, axis=0), axis=1))]
    def abscisse(v): D = np.stack([np.linalg.norm(v - (a[k] + (a[k + 1] - a[k]) * t), axis=1) for k in range(4) for t in np.linspace(0, 1, 40)], 1); S_ = np.array([L[k] + (L[k + 1] - L[k]) * t for k in range(4) for t in np.linspace(0, 1, 40)]); W = np.exp(-((D - D.min(1, keepdims=True)) / 0.004) ** 2); return (W * S_).sum(1) / W.sum(1)
    m = forme(fn, a.min(0) - 0.06, a.max(0) + 0.06, 2600, lambda v, n: 0.040 * sin(abscisse(v) * 2 * PI / 0.066), 0.0046, 0.02); q1, q2 = b.rig.pos[b.rig.idx["Queue1"]], b.rig.pos[b.rig.idx["Queue2"]]; b.souple(m, {"Queue1": (q1, q2, 0.04), "Queue2": (q2, np.array(pts[-1]), 0.04)}, 3.0)
    return b.dur("Collier", collier((0, 0.214, 0.086), 0.066, 0.062, -0.28))


def _tour(n):
    n = np.asarray(n, float); n = n / np.linalg.norm(n); s = np.cross([0, 1.0, 0], n); s /= np.linalg.norm(s); u = np.cross(n, s); M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2] = s, u, n; return M


def axolotl():
    """Il flotte dans l'air comme dans l'eau, et il sourit tout le temps."""
    y0 = 0.330; o = [("Racine", None, (0, y0, 0)), ("Tete", "Racine", (0, y0 + 0.006, 0.050)), ("Yeux", "Tete", (0, y0 + 0.030, 0.150)), ("AileG", "Tete", (0.086, y0 + 0.030, 0.056)), ("AileD", "Tete", (-0.086, y0 + 0.030, 0.056)), ("Queue1", "Racine", (0, y0 + 0.004, -0.105)), ("Queue2", "Queue1", (0, y0 + 0.016, -0.205)), ("Collier", "Racine", (0, y0, 0.030))]
    b = Bete("axolotl", o, dict(genre="m", nage=1, hb=y0, ry=0.082))
    def corps(p):
        d = sd_ellipsoid(p, (0, y0 - 0.006, -0.030), (0.066, 0.060, 0.108)); d = smin(d, sd_ellipsoid(p, (0, y0 + 0.012, 0.092), (0.116, 0.078, 0.086)), 0.045); d = smin(d, sd_tube(p, [(0, y0, -0.100), (0, y0 + 0.012, -0.200), (0, y0 + 0.028, -0.290)], [0.042, 0.022, 0.010], 9), 0.04)
        q = p * P(3.4, 1, 1); f = sd_tube(q, [(0, y0 + 0.012, -0.120), (0, y0 + 0.026, -0.210), (0, y0 + 0.036, -0.300)], [0.036, 0.056, 0.016], 9) / 3.4; d = smin(d, f, 0.012)
        for s in (1, -1):
            for z, yy in ((0.022, 0.0), (-0.092, 0.0)): d = smin(d, sd_tube(p, [(0.050 * s, y0 - 0.034, z), (0.086 * s, y0 - 0.066, z + 0.010), (0.104 * s, y0 - 0.078, z + 0.030)], [0.019, 0.015, 0.013], 7), 0.016)
        return d
    b.souple(forme(corps, (-0.16, 0.20, -0.36), (0.16, 0.46, 0.22), 1700, lambda v, n: et(y0 - 0.026 - v[:, 1], v[:, 2] + 0.13)), {"Racine": ((0, y0, -0.080), (0, y0, 0.020), 0.090), "Tete": ((0, y0, 0.090), (0, y0, 0.160), 0.090), "Queue1": ((0, y0 + 0.006, -0.120), (0, y0 + 0.012, -0.190), 0.040), "Queue2": ((0, y0 + 0.022, -0.225), (0, y0 + 0.030, -0.310), 0.045)}, 4.0)
    for s, n in ((1, "AileG"), (-1, "AileD")):                                      # trois branchies de chaque cote, plumeuses
        for k, (dy, dz, up) in enumerate(((0.036, 0.004, 0.66), (0.012, -0.006, 0.20), (-0.014, -0.008, -0.22))):
            A = np.array([0.090 * s, y0 + 0.018 + dy, 0.062 + dz]); u = np.array([0.88 * s, up, -0.42]); u /= np.linalg.norm(u); L = 0.094 - 0.012 * k; b.dur(n, ruban_([A, A + u * L * 0.5 + np.array([0, 0.008, 0]), A + u * L], [0.0105, 0.0085, 0.0035], 3, 7, 9))
            for t in np.linspace(0.25, 0.92, 6):
                for q in (1, -1): v = np.cross(u, [0, 0, 1.0]); v /= np.linalg.norm(v); B = A + u * L * t + np.array([0, 0.008 * sin(t * PI), 0]); b.dur(n, pointe(B, B + v * q * 0.022 * (1.1 - 0.5 * t) + u * 0.012, 0.0052, 3, 5, glow=0.15))
    w = sweep([(0.056 * t, y0 - 0.010 - 0.016 * (1 - t * t), 0.092 + 0.0872 * np.sqrt(max(0.05, 1 - (0.056 * t / 0.116) ** 2 - ((0.022 + 0.016 * (1 - t * t)) / 0.078) ** 2))) for t in np.linspace(-1, 1, 13)], 0.0028, 5, "objet", H("#B4506E"), n=22); w.c[:, 3] = 1; b.dur("Tete", zone(w, 0))
    for s in (1, -1): b.dur("Tete", bille((0.015, 0.009, 0.005), (0.078 * s, y0 - 0.006, 0.150), H("#FF9FB4"), seg=10, rings=6))
    b.dur("Yeux", *[oeil(0.066 * s, y0 + 0.026, 0.160, 0.0155, (0.55, 0.12, 1), 1.10) for s in (1, -1)]); b.dur("Racine", *[bille((0.007, 0.003, 0.007), (x, y0 + 0.052 - 6.5 * x * x, z), (1, 1, 1), 3, 8, 5) for x, z in ((0.018, -0.010), (-0.020, -0.034), (0.010, -0.066), (-0.012, 0.012))])
    return b.dur("Collier", collier((0, y0 - 0.002, 0.012), 0.0700, 0.0, -0.93))


def licorne():
    """Un poulain de lait, sa corne qui brille et sa criniere de sucre."""
    c, hr = (0, 0.412, 0.158), 0.086; b = quatre("licorne", 0.232, None, c, hr, 0.042, 0.082, 0.0200, 0.176, dict(genre="f"), ((0, 0.262, -0.118), (0, 0.222, -0.182)), (0, 0.424, 0.218), [("OreilleG", "Tete", (0.044, 0.478, 0.138)), ("OreilleD", "Tete", (-0.044, 0.478, 0.138))])
    corps_quatre(b, 0.232, (0.070, 0.070, 0.118), 0.042, 0.082, 0.0200, 0.176, ((0, 0.352, 0.130), 0.052, 0.044), 1500, pattes=0.034, ventre=-0.9)
    def tete(p):
        d = sd_ellipsoid(p, c, (0.080, 0.080, 0.080)); d = smin(d, sd_ellipsoid(p, (0, 0.376, 0.222), (0.044, 0.040, 0.050)), 0.042)
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.050 * s, 0.392, 0.168), (0.036, 0.036, 0.042)), 0.03)
        return d
    b.dur("Tete", forme(tete, (-0.12, 0.30, 0.03), (0.12, 0.52, 0.30), 950, lambda v, n: 0.050 - np.linalg.norm((v - [0, 0.366, 0.240]) * [0.90, 1.0, 0.95], axis=1)), *[bille((0.0045, 0.0060, 0.0035), (0.017 * s, 0.380, 0.268), H("#A56A86"), seg=8, rings=5) for s in (1, -1)])
    w = sweep([(0.020 * t, 0.358 - 0.005 * (1 - t * t), 0.2655 - 0.004 * t * t) for t in np.linspace(-1, 1, 7)], 0.0020, 5, "objet", H("#A56A86"), n=12); w.c[:, 3] = 1; b.dur("Tete", zone(w, 0)); b.dur("Yeux", *[oeil(0.052 * s, 0.422, 0.216, 0.0205, (0.56, 0.03, 1), 1.26, "#8F7EE6") for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")): b.dur(n, oreille((0.042 * s, 0.472, 0.136), (0.066 * s, 0.552, 0.124), 0.022, 2.2, "pointue", True, 220))
    # la corne : torsade d'or et de lumiere
    b0, b1 = np.array([0, 0.484, 0.186]), np.array([0, 0.612, 0.246]); b.dur("Tete", pointe(b0, b1, 0.0165, 0, 10, H("#FFF0B8"), 0.75, 5)); u = (b1 - b0) / np.linalg.norm(b1 - b0); e1 = np.array([1.0, 0, 0]); e2 = np.cross(u, e1); L = np.linalg.norm(b1 - b0); t = np.linspace(0, 0.94, 44); q = t * 2 * PI * 4.5
    s_ = sweep(np.array([b0 + u * L * t_ + (e1 * cos(q_) + e2 * sin(q_)) * 0.0165 * (1 - t_) for t_, q_ in zip(t, q)]), np.linspace(0.0044, 0.0014, 44), 5, "objet", H("#FFD36B")); s_.c[:, 3] = 1; b.dur("Tete", zone(s_, 0, 0.9))
    # la criniere : des meches en trois nuances, et la meche du front
    for k in range(11):
        t = k / 10; A = np.array([0.0, 0.500 - 0.150 * t, 0.128 - 0.078 * t]); z = (3, 0, 3, 2)[k % 4]; col = (1, 1, 1) if z else H("#BFE3F7")
        for s in ((1, -1) if k % 2 == 0 else (0.45, -0.45)): L = 0.120 - 0.020 * abs(t - 0.5); b.dur("Tete" if t < 0.45 else "Racine", ruban_([A, A + np.array([0.034 * s, 0.022, -0.026]), A + np.array([0.066 * s, -0.030, -0.042]), A + np.array([0.058 * s, -L, -0.030])], [0.014, 0.018, 0.014, 0.003], z, 7, 13, 0.12, col))
    for x, L, z in ((0.0, 0.075, 3), (0.026, 0.066, 2), (-0.026, 0.066, 3)): b.dur("Tete", ruban_([(x * 0.4, 0.494, 0.150), (x, 0.512, 0.196), (x * 1.5, 0.512 - L * 0.55, 0.224), (x * 1.3, 0.512 - L, 0.220)], [0.012, 0.014, 0.011, 0.003], z, 7, 11, 0.12))
    for k, (x, z, col) in enumerate(((0.0, 3, None), (0.022, 0, "#BFE3F7"), (-0.022, 2, None), (0.012, 3, None), (-0.012, 0, "#D9C2F7"))): b.dur("Queue1", ruban_([(0, 0.262, -0.112), (x * 0.8, 0.290, -0.150), (x * 1.6, 0.250, -0.196), (x * 2.0, 0.165 - 0.010 * (k % 3), -0.206)], [0.013, 0.021, 0.019, 0.004], z, 7, 14, 0.12, (1, 1, 1) if col is None else H(col)))
    st = extrude([(sin(k * PI / 5) * (0.021 if k % 2 == 0 else 0.0095), cos(k * PI / 5) * (0.021 if k % 2 == 0 else 0.0095)) for k in range(10)], 0.006, "objet", H("#FFE08A"), 0.0015); 
    for s in (1, -1): q = st.copy(); q.transform(T(0.0690 * s, 0.250, -0.060) @ Ry(90 * s)); q.c[:, 3] = 1; b.dur("Racine", zone(q, 0, 0.7))
    return b.dur("Collier", collier((0, 0.312, 0.112), 0.054, 0.050, -0.34))


def meduse():
    """Une cloche de lumiere, deux yeux ronds, et des rubans qui trainent derriere."""
    y0 = 0.440; o = [("Racine", None, (0, y0, 0)), ("Tete", "Racine", (0, y0 + 0.010, 0)), ("Yeux", "Tete", (0, y0 + 0.020, 0.118)), ("AileG", "Racine", (0.070, y0 - 0.044, 0.030)), ("AileD", "Racine", (-0.070, y0 - 0.044, 0.030)), ("Queue1", "Racine", (0, y0 - 0.040, 0)), ("Queue2", "Queue1", (0, y0 - 0.140, 0)), ("Collier", "Racine", (0, y0 - 0.040, 0))]
    b = Bete("meduse", o, dict(genre="f", nage=1, hb=y0, ry=0.150))
    def cloche(p):
        a = np.arctan2(p[:, 0], p[:, 2]); d = sd_ellipsoid(p, (0, y0, 0), (0.130, 0.118, 0.130)); d = smax(d, (y0 - 0.046 + 0.010 * cos(a * 9)).astype(F32) - p[:, 1], 0.012); return smax(d, -sd_ellipsoid(p, (0, y0 - 0.060, 0), (0.108, 0.070, 0.108)), 0.012)
    m = forme(cloche, (-0.16, y0 - 0.08, -0.16), (0.16, y0 + 0.15, 0.16), 1500, lambda v, n: (y0 - 0.026 + 0.006 * cos(np.arctan2(v[:, 0], v[:, 2]) * 9)) - v[:, 1]); m.uv2[:, 1] = 0.42; b.dur("Tete", m)
    for k in range(14): a = 2.4 * k; q = np.array([sin(a) * cos(0.5 + 0.06 * k), sin(0.5 + 0.06 * k), cos(a) * cos(0.5 + 0.06 * k)]); b.dur("Tete", bille((0.0085, 0.0085, 0.0085), tuple(np.array([0, y0, 0]) + q * np.array([0.130, 0.118, 0.130])), H("#FFFFFF"), 0, 8, 6, 0.85))
    b.dur("Yeux", *[oeil(0.046 * s, y0 + 0.022, 0.121, 0.0195, (0.40, 0.05, 1), 1.14) for s in (1, -1)]); w = sweep([(0.017 * t, y0 - 0.004 - 0.006 * (1 - t * t), 0.1285) for t in np.linspace(-1, 1, 7)], 0.0026, 5, "objet", H("#7A4A9A"), n=12); w.c[:, 3] = 1; b.dur("Tete", zone(w, 0), *[bille((0.014, 0.009, 0.005), (0.076 * s, y0 - 0.004, 0.106), H("#FF9FD0"), seg=10, rings=6) for s in (1, -1)])
    for k in range(9):                                                             # les filaments, souples
        a = 2 * PI * k / 9; R = 0.092 if k % 2 == 0 else 0.056; L = 0.235 if k % 2 == 0 else 0.290; pts = [(sin(a) * R * (1 - 0.35 * t) + 0.012 * sin(9 * t + k), y0 - 0.034 - L * t, cos(a) * R * (1 - 0.35 * t) + 0.012 * cos(8 * t + k)) for t in np.linspace(0, 1, 8)]; q = ruban_(pts, [0.0105, 0.0100, 0.0092, 0.0084, 0.0074, 0.0062, 0.0048, 0.0028], 3 if k % 2 == 0 else 2, 6, 15, 0.70); b.souple(q, {"Queue1": ((0, y0 - 0.04, 0), (0, y0 - 0.12, 0), 0.05), "Queue2": ((0, y0 - 0.18, 0), (0, y0 - 0.32, 0), 0.05)}, 3.0)
    for s, n in ((1, "AileG"), (-1, "AileD")): b.dur(n, ruban_([(0.066 * s, y0 - 0.040, 0.034), (0.112 * s, y0 - 0.066, 0.050), (0.146 * s, y0 - 0.050, 0.040), (0.162 * s, y0 - 0.074, 0.030)], [0.013, 0.012, 0.010, 0.004], 1, 7, 12, 0.35))
    return b.dur("Collier", collier((0, y0 - 0.030, 0), 0.122, 0.122, 0.0))


def faon_etoile():
    """Un faon ne sous une pluie d'etoiles. Ses bois sont en cristal, ses taches brillent."""
    c, hr = (0, 0.418, 0.150), 0.086; b = quatre("faon_etoile", 0.238, None, c, hr, 0.038, 0.080, 0.0175, 0.190, dict(genre="m"), ((0, 0.274, -0.118), (0, 0.292, -0.142)), (0, 0.428, 0.212), [("OreilleG", "Tete", (0.066, 0.462, 0.128)), ("OreilleD", "Tete", (-0.066, 0.462, 0.128))])
    corps_quatre(b, 0.238, (0.064, 0.066, 0.118), 0.038, 0.080, 0.0175, 0.190, ((0, 0.356, 0.124), 0.047, 0.041), 1500, pattes=0.0, ventre=0.06)
    def tete(p):
        d = sd_ellipsoid(p, c, (0.082, 0.080, 0.080)); d = smin(d, sd_ellipsoid(p, (0, 0.384, 0.214), (0.036, 0.031, 0.044)), 0.038)
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.052 * s, 0.396, 0.160), (0.036, 0.034, 0.042)), 0.03)
        return d
    b.dur("Tete", forme(tete, (-0.12, 0.30, 0.03), (0.12, 0.52, 0.29), 950, lambda v, n: ou(0.046 - np.linalg.norm((v - [0, 0.372, 0.226]) * [0.90, 1.05, 0.90], axis=1), 0.352 - v[:, 1])), bille((0.0135, 0.0100, 0.0090), (0, 0.394, 0.256), H("#4A3560"))); b.dur("Yeux", *[oeil(0.052 * s, 0.427, 0.206, 0.0215, (0.54, 0.03, 1), 1.24, "#6FC8F0") for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")): b.dur(n, oreille((0.062 * s, 0.458, 0.126), (0.152 * s, 0.492, 0.104), 0.030, 2.4, "longue", True, 280))
    # les bois : des branches de cristal qui eclairent
    for s in (1, -1):
        A = [np.array(q) * np.array([s, 1, 1]) for q in ((0.030, 0.490, 0.140), (0.050, 0.560, 0.118), (0.092, 0.620, 0.108), (0.106, 0.690, 0.126))]; b.dur("Tete", ruban_(A, [0.0125, 0.0105, 0.0085, 0.0020], 3, 6, 9, 0.85))
        for i, (d, L) in ((1, ((0.10 * s, 0.55, 0.85), 0.075)), (1, ((0.95 * s, 0.35, -0.2), 0.062)), (2, ((-0.55 * s, 0.85, 0.15), 0.070)), (2, ((0.95 * s, 0.55, 0.35), 0.056))): u = np.array(d, float); u /= np.linalg.norm(u); b.dur("Tete", pointe(A[i], A[i] + u * L, 0.0088, 3, 6, glow=0.9))
        b.dur("Tete", bille((0.0085, 0.0085, 0.0085), tuple(A[3] + np.array([0, 0.006, 0])), H("#FFFFFF"), 0, 9, 7, 1.0))
    # les taches : des etoiles sur le dos et les flancs, une au front
    def etoile_(r): q = extrude([(sin(k * PI / 5) * (r if k % 2 == 0 else r * 0.46), cos(k * PI / 5) * (r if k % 2 == 0 else r * 0.46)) for k in range(10)], 0.0045, "objet", H("#FFF3B8"), 0.001); q.c[:, 3] = 1; return zone(q, 0, 0.95)
    for x, z, r in ((0.0, 0.040, 0.0150), (0.028, -0.004, 0.0120), (-0.026, -0.020, 0.0135), (0.010, -0.054, 0.0115), (0.052, 0.034, 0.0120), (-0.052, 0.020, 0.0115), (0.048, -0.046, 0.0135), (-0.046, -0.064, 0.0110), (0.060, -0.010, 0.0095), (-0.060, -0.028, 0.0095)):
        q = np.array([x / 0.064, 0, z / 0.118]); h = np.sqrt(max(0.03, 1 - q[0] ** 2 - q[2] ** 2)); n = np.array([q[0] / 0.064, h / 0.066, q[2] / 0.118]); n /= np.linalg.norm(n); e = etoile_(r); e.transform(T(x + n[0] * 0.002, 0.238 + 0.066 * h + n[1] * 0.002, z + n[2] * 0.002) @ frame_from(n) @ Rx(-90)); b.dur("Racine", e)
    e = etoile_(0.0135); e.transform(T(0, 0.470, 0.2105) @ Rx(-34)); b.dur("Tete", e); b.dur("Queue1", forme(lambda p: sd_ellipsoid(p, (0, 0.288, -0.134), (0.024, 0.032, 0.020)), (-0.05, 0.23, -0.18), (0.05, 0.34, -0.09), 150, 2)); return b.dur("Collier", collier((0, 0.318, 0.106), 0.049, 0.046, -0.34))


def phenix():
    """Un oiselet de feu. Il vole a hauteur d'epaule, et laisse des braises derriere lui."""
    y0 = 0.420; o = [("Racine", None, (0, y0, 0)), ("Tete", "Racine", (0, y0 + 0.040, 0.060)), ("Yeux", "Tete", (0, y0 + 0.098, 0.128)), ("AileG", "Racine", (0.056, y0 + 0.024, 0.006)), ("AileD", "Racine", (-0.056, y0 + 0.024, 0.006)), ("Queue1", "Racine", (0, y0 - 0.004, -0.096)), ("Queue2", "Queue1", (0, y0 - 0.030, -0.206)), ("Collier", "Racine", (0, y0 + 0.030, 0.050))]
    b = Bete("phenix", o, dict(genre="m", nage=1, hb=y0, ry=0.104))
    def corps(p): d = sd_ellipsoid(p, (0, y0, -0.006), (0.072, 0.076, 0.104)); return smin(d, sd_tube(p, [(0, y0 + 0.016, 0.046), (0, y0 + 0.064, 0.072)], [0.052, 0.046], 5), 0.03)
    b.dur("Racine", forme(corps, (-0.11, y0 - 0.11, -0.15), (0.11, y0 + 0.14, 0.14), 900, lambda v, n: et(v[:, 2] - 0.010, y0 + 0.030 + 0.55 * (v[:, 2] - 0.04) - v[:, 1], 0.052 - np.abs(v[:, 0]))))
    t0 = (0, y0 + 0.092, 0.084); b.dur("Tete", forme(lambda p: sd_ellipsoid(p, t0, (0.072, 0.068, 0.068)), (-0.10, y0, 0.0), (0.10, y0 + 0.18, 0.17), 520, 1))
    bec = sweep(np.array([(0, y0 + 0.086, 0.140), (0, y0 + 0.084, 0.170), (0, y0 + 0.068, 0.190)]), np.array([0.0190, 0.0130, 0.0020]), 9, "objet", H("#FFC23A"), n=8); bec.c[:, 3] = 1; b.dur("Tete", zone(bec, 0, 0.2)); b.dur("Yeux", *[oeil(0.040 * s, y0 + 0.102, 0.136, 0.0185, (0.56, 0.05, 1), 1.18, "#FF8A2A") for s in (1, -1)]); b.dur("Tete", *[bille((0.011, 0.007, 0.004), (0.056 * s, y0 + 0.078, 0.128), H("#FF7A5A"), seg=9, rings=6) for s in (1, -1)])
    for k, (x, L, up, z) in enumerate(((0.0, 0.098, 74, 3), (0.014, 0.084, 60, 2), (-0.014, 0.084, 60, 2), (0.0, 0.074, 42, 1))): b.dur("Tete", plume(L, 0.024, T(x, y0 + 0.146, 0.072 - 0.012 * k) @ Rz(-x * 900) @ Ry(90) @ Rz(180 - up), z, 0.75, 0.005, 0.012))
    # les ailes : trois rangs de plumes, du rouge a l'or
    for s, n in ((1, "AileG"), (-1, "AileD")):
        for rang, (m_, L0, L1, w, z, g) in enumerate(((8, 0.205, 0.105, 0.040, 1, 0.30), (6, 0.140, 0.078, 0.036, 2, 0.55), (4, 0.086, 0.054, 0.032, 3, 0.80))):
            for k in range(m_):
                t = k / (m_ - 1); a = 34 - 92 * t; L = L0 + (L1 - L0) * t; O = np.array([(0.052 + 0.046 * (1 - t)) * 1.0, y0 + 0.030 - 0.004 * rang, 0.030 - 0.070 * t]); M = T(O[0], O[1], O[2]) @ Rx(-62) @ Rz(a) @ T(0, 0, 0.006 * rang); q = plume(L, w, M, z, g, 0.005, -0.010)
                if s < 0: q.v[:, 0] *= -1; q.n[:, 0] *= -1; q.f = q.f[:, ::-1]
                b.dur(n, q)
        b.dur(n, ruban_([(0.040 * s, y0 + 0.024, 0.026), (0.086 * s, y0 + 0.036, 0.036), (0.128 * s, y0 + 0.030, 0.022)], [0.020, 0.018, 0.008], 1, 8, 9, 0.2))
    # la traine : cinq longues plumes, un oeil d'or au bout
    for k, x in enumerate((0.0, 0.032, -0.032, 0.062, -0.062)):
        L = 0.300 - 0.030 * abs(k - 0) ** 0.5 * (k > 0) - 0.040 * (k > 2); pts = [(x * 0.35, y0 - 0.004, -0.090), (x * 0.8, y0 + 0.004, -0.170), (x * 1.3, y0 - 0.030, -0.250), (x * 1.7, y0 - 0.060, -0.090 - L)]; q = ruban_(pts, [0.0130, 0.0120, 0.0085, 0.0050], 1 if k == 0 else 2, 6, 14, 0.45); b.souple(q, {"Queue1": ((0, y0, -0.10), (0, y0, -0.19), 0.05), "Queue2": ((0, y0 - 0.03, -0.23), (0, y0 - 0.06, -0.38), 0.05)}, 3.0)
        e = plume(0.074, 0.050, T(x * 1.7, y0 - 0.060, -0.080 - L) @ Ry(90) @ Rx(90), 2, 0.65, 0.005); b.dur("Queue2", e, bille((0.013, 0.005, 0.017), (x * 1.7, y0 - 0.058, -0.118 - L), (1, 1, 1), 3, 10, 6, 0.95))
    for s in (1, -1): b.dur("Racine", bille((0.014, 0.012, 0.026), (0.026 * s, y0 - 0.070, -0.030), H("#E8892A"), 0, 10, 7))
    return b.dur("Collier", collier((0, y0 + 0.040, 0.058), 0.0560, 0.048, -0.50))


LISTE = {"herisson": herisson, "renardeau": renardeau, "panda_roux": panda_roux, "axolotl": axolotl, "licorne": licorne, "meduse": meduse, "faon_etoile": faon_etoile, "phenix": phenix}


def main(only=()):
    p = os.path.join(ROOT, "data", "betes_points.json"); pts = json.load(open(p))
    for n, fn in LISTE.items():
        if not only or n in only: pts[n] = fn().ecrire()
    json.dump(pts, open(p, "w"), ensure_ascii=False, indent=1)


if __name__ == "__main__":
    main(sys.argv[1:])
