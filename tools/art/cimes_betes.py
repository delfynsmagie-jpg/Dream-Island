"""Les familiers du bout du monde : le petit dragon de feu et le yeti de neige. Et les dragons devenus grands, que l'on peut monter.

python3 tools/art/cimes_betes.py [noms]   -> assets/models/bete_*.glb, data/betes_points.json
Les grands dragons sont modeles a la taille d'un compagnon, avec des proportions d'adulte : le jeu les agrandit.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from galerie_betes import *  # noqa: E402,F403
from galerie_betes import H, P, Bete, quatre, corps_quatre, queue, forme, zone, teinte, bille, oeil, oreille, collier, et, ou, pointe, ruban_, ROOT, BLANC, sin, cos  # noqa: E402
from meshlib import *  # noqa: E402,F403


def flamme(base, h, r, z=3, glow=0.75, penche=(0, 0, -0.35), tris=90):
    """Une petite flamme pleine, qui se couche vers l'arriere."""
    b = np.array(base, float); d = np.array(penche, float); pts = [tuple(b), tuple(b + np.array([0, h * 0.45, 0]) + d * h * 0.18), tuple(b + np.array([0, h, 0]) + d * h)]
    m = forme(lambda p: sd_tube(p, pts, [r, r * 0.92, r * 0.10], 8), np.minimum.reduce(pts) - r - 0.01, np.maximum.reduce(pts) + r + 0.01, tris, z, 0.0048, 0.0); m.uv2[:, 1] = glow * np.clip((m.v[:, 1] - b[1]) / h, 0.25, 1); m.c[:, 3] = 1; return m


def aile_dragon(b, s, o, pts, doigts, ep=0.007, angle=18, r=1.0, glow=0.0):
    """Une aile : la peau tendue (zone 3) entre des doigts (zone 1)."""
    n = "AileG" if s > 0 else "AileD"; w = extrude(pts, ep, "objet", (1, 1, 1), ep * 0.28); M = T(*o) @ Ry(0 if s > 0 else 180) @ Ry(angle); w.transform(M); teinte(w); w.c[:, 3] = 1; b.dur(n, zone(w, 3, glow))
    for q in doigts:
        t = sweep([(0.002, 0.004, 0), (q[0] * 0.55, q[1] * 0.62 + 0.024 * r, 0), (q[0], q[1], 0)], [0.0078 * r, 0.0058 * r, 0.0034 * r], 7, "objet", (1, 1, 1), n=8); t.transform(M); t.c[:, 3] = 1; b.dur(n, zone(t, 1))


def dragon_feu():
    """Il sort du coffre de Sire Fournaise : un petit dragon rouge, une houppe de flammes, et une braise au bout de la queue."""
    c, hr = (0, 0.322, 0.128), 0.102; b = quatre("dragon_feu", 0.172, None, c, hr, 0.050, 0.074, 0.028, 0.108, dict(genre="m", vole=1), ((0, 0.160, -0.112), (0, 0.176, -0.205)), (0, 0.334, 0.204), [("OreilleG", "Tete", (0.060, 0.388, 0.092)), ("OreilleD", "Tete", (-0.060, 0.388, 0.092)), ("AileG", "Racine", (0.050, 0.238, -0.018)), ("AileD", "Racine", (-0.050, 0.238, -0.018))])
    corps_quatre(b, 0.172, (0.086, 0.084, 0.118), 0.050, 0.074, 0.028, 0.108, ((0, 0.260, 0.096), 0.062, 0.054), pattes=0.0, ventre=0.12)
    def tete(p):
        d = sd_ellipsoid(p, c, (0.104, 0.090, 0.094)); d = smin(d, sd_ellipsoid(p, (0, 0.290, 0.212), (0.064, 0.044, 0.050)), 0.045)
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.024 * s, 0.314, 0.250), (0.013, 0.011, 0.012)), 0.010); d = smin(d, sd_ellipsoid(p, (0.078 * s, 0.292, 0.120), (0.038, 0.036, 0.046)), 0.03); d = smin(d, sd_ellipsoid(p, (0.056 * s, 0.376, 0.176), (0.030, 0.014, 0.026)), 0.016)
        return d
    b.dur("Tete", forme(tete, (-0.14, 0.20, 0.0), (0.14, 0.43, 0.29), 1050, lambda v, n: 0.275 + 0.10 * np.maximum(0, v[:, 2] - 0.20) - v[:, 1]))
    for s in (1, -1): b.dur("Tete", bille((0.0046, 0.0052, 0.0040), (0.024 * s, 0.317, 0.2605), H("#6A1F2A"), seg=8, rings=5), pointe((0.040 * s, 0.276, 0.236), (0.041 * s, 0.260, 0.243), 0.0060, 0, 6, H("#FFF6E4")))
    b.dur("Yeux", *[oeil(0.054 * s, 0.336, 0.203, 0.0205, (0.44, 0.03, 1), 1.16, "#FFC23A") for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")):                                     # deux cornes de charbon, la pointe encore rouge
        cn = sweep([(0.056 * s, 0.382, 0.086), (0.090 * s, 0.424, 0.064), (0.104 * s, 0.470, 0.062), (0.094 * s, 0.504, 0.078)], [0.0170, 0.0140, 0.0090, 0.0024], 9, "objet", H("#4A3040"), n=13); k = np.clip((cn.v[:, 1:2] - 0.45) / 0.05, 0, 1); cn.c[:, :3] = cn.c[:, :3] * (1 - k) + np.asarray(H("#FF8A3A"), float)[:3] * k; cn.c[:, 3] = 1; cn = zone(cn, 0); cn.uv2[:, 1] = 0.7 * k[:, 0]
        nag = oreille((0.086 * s, 0.330, 0.082), (0.158 * s, 0.364, 0.036), 0.032, 3.2, "pointue", False, 160); nag.uv2[:, 0] = 3; b.dur(n, cn, nag)
    for x, y, z, h, r in ((0, 0.404, 0.116, 0.074, 0.021), (0.022, 0.400, 0.092, 0.056, 0.017), (-0.022, 0.400, 0.092, 0.056, 0.017), (0, 0.398, 0.062, 0.066, 0.019)): b.dur("Tete", flamme((x, y, z), h, r))
    for y, z, h, r in ((0.286, 0.036, 0.046, 0.0150), (0.258, -0.012, 0.050, 0.0160), (0.246, -0.058, 0.044, 0.0145), (0.220, -0.100, 0.034, 0.0120)): b.dur("Racine", flamme((0, y - 0.012, z), h, r, tris=64))
    for k, (x, y, z, r) in enumerate(((0.074, 0.205, 0.036, 0.010), (0.080, 0.176, -0.012, 0.0085), (0.074, 0.206, -0.054, 0.0095))):      # des braises sous les ecailles
        for s in (1, -1): b.dur("Racine", bille((0.0045, r, r), (x * s * 1.04, y, z), (1, 1, 1), 2, 9, 6, 0.85))
    for s in (1, -1): aile_dragon(b, s, (0.046 * s, 0.236, -0.018), [(0, 0), (0.060, 0.096), (0.166, 0.136), (0.192, 0.052), (0.142, 0.046), (0.120, -0.010), (0.074, 0.010), (0.038, -0.022)], ((0.166, 0.136), (0.142, 0.046), (0.074, 0.010)), glow=0.18)
    queue(b, [(0, 0.158, -0.104), (0, 0.126, -0.165), (0, 0.140, -0.225), (0, 0.200, -0.262)], [0.035, 0.025, 0.018, 0.011], 320)
    for x, h, r in ((0, 0.082, 0.024), (0.016, 0.056, 0.016), (-0.016, 0.056, 0.016)): b.dur("Queue2", flamme((x, 0.186, -0.262), h, r, 3 if x else 2, 0.95, (x * 6, 0, -0.30)))
    return b.dur("Collier", collier((0, 0.244, 0.090), 0.064, 0.060, -0.30))


def yeti():
    """Une boule de neige avec des bras. Il fait tres peur, mais il ne sait pas a qui."""
    o = [("Racine", None, (0, 0.200, 0)), ("Tete", "Racine", (0, 0.285, 0.010)), ("Yeux", "Tete", (0, 0.352, 0.094)), ("PatteAvG", "Racine", (0.052, 0.098, 0.004)), ("PatteAvD", "Racine", (-0.052, 0.098, 0.004)), ("AileG", "Racine", (0.112, 0.262, 0.006)), ("AileD", "Racine", (-0.112, 0.262, 0.006)), ("OreilleG", "Tete", (0.074, 0.424, 0.004)), ("OreilleD", "Tete", (-0.074, 0.424, 0.004)), ("Collier", "Racine", (0, 0.262, 0.010))]
    b = Bete("yeti", o, dict(genre="m", deux=1)); r = np.random.default_rng(11)
    def poil(p, f=78.0, a=0.0042): return F32(a) * np.sin(p[:, 0] * f + 2.0 * np.sin(p[:, 1] * 31)) * np.sin(p[:, 1] * f * 0.72 + 1.3) * np.sin(p[:, 2] * f + 0.7)
    b.dur("Racine", forme(lambda p: smin(sd_ellipsoid(p, (0, 0.186, -0.004), (0.128, 0.118, 0.110)), sd_ellipsoid(p, (0, 0.262, 0.0), (0.108, 0.084, 0.092)), 0.05) - poil(p), (-0.16, 0.05, -0.14), (0.16, 0.36, 0.14), 1300, lambda v, n: 0.070 - np.linalg.norm((v - [0, 0.166, 0.108]) * [0.92, 0.86, 0.6], axis=1), 0.0062, 0.05))
    def tete(p):
        d = sd_ellipsoid(p, (0, 0.350, 0.002), (0.118, 0.100, 0.098)); d = smin(d, sd_ellipsoid(p, (0, 0.424, -0.006), (0.062, 0.042, 0.054)), 0.045)
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.080 * s, 0.312, 0.034), (0.048, 0.042, 0.050)), 0.03)
        return d - poil(p) * (p[:, 2] < 0.062)
    visage = lambda v, n: et(0.080 - np.linalg.norm((v - [0, 0.336, 0.088]) * [0.92, 1.12, 0.35], axis=1), v[:, 2] - 0.030)
    b.dur("Tete", forme(tete, (-0.15, 0.22, -0.13), (0.15, 0.50, 0.13), 1300, visage, 0.0060, 0.05))
    b.dur("Yeux", *[oeil(0.042 * s, 0.354, 0.098, 0.0205, (0.34, 0.03, 1), 1.20, "#4FA8E0") for s in (1, -1)])
    b.dur("Tete", bille((0.0150, 0.0100, 0.0090), (0, 0.334, 0.110), H("#3F6FA8")))
    w = sweep(np.array([(0.030 * t, 0.306 - 0.012 * (1 - t * t), 0.1055 - 0.006 * abs(t)) for t in np.linspace(-1, 1, 9)]), 0.0033, 5, "objet", H("#2F4A78"), n=14); w.c[:, 3] = 1; b.dur("Tete", zone(w, 0))
    for s in (1, -1): b.dur("Tete", pointe((0.017 * s, 0.296, 0.1060), (0.018 * s, 0.316, 0.1130), 0.0062, 0, 7, H("#FFFDF4")), bille((0.0150, 0.0090, 0.0050), (0.070 * s, 0.324, 0.083), H("#FF9AB8")))
    for s in (1, -1): b.dur("Tete", ruban_([(0.024 * s, 0.396, 0.092), (0.046 * s, 0.404, 0.084), (0.068 * s, 0.396, 0.070)], [0.0060, 0.0085, 0.0040], 1, 7, 7))
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")): cn = sweep([(0.074 * s, 0.418, 0.004), (0.104 * s, 0.448, 0.006), (0.110 * s, 0.486, 0.014)], [0.0165, 0.0125, 0.0026], 9, "objet", H("#F2E2C0"), n=11); cn.c[:, :3] *= 1 - 0.10 * (np.sin(cn.v[:, 1:2] * 420) > 0.4); cn.c[:, 3] = 1; b.dur(n, zone(cn, 0))
    for x, h, a in ((0.0, 0.056, 0.0), (0.018, 0.042, 0.5), (-0.018, 0.044, -0.5)): b.dur("Tete", forme(lambda p, x=x, h=h, a=a: sd_tube(p, [(x, 0.448, 0.0), (x + a * 0.016, 0.448 + h * 0.6, 0.004), (x + a * 0.034, 0.448 + h, 0.018)], [0.017, 0.013, 0.003], 7), (-0.06, 0.42, -0.04), (0.06, 0.53, 0.05), 90, 1, 0.0050, 0.0))
    for s, n in ((1, "AileG"), (-1, "AileD")):                                           # de longs bras, et des moufles bleues
        A = [(0.108 * s, 0.262, 0.006), (0.158 * s, 0.200, 0.018), (0.166 * s, 0.128, 0.036)]
        b.dur(n, forme(lambda p, A=A: smin(sd_tube(p, A, [0.040, 0.043, 0.036], 10) - poil(p, 90, 0.0032), sd_ellipsoid(p, (0.166 * s, 0.108, 0.040), (0.034, 0.036, 0.034)), 0.006), (min(0.05 * s, 0.22 * s), 0.05, -0.06), (max(0.05 * s, 0.22 * s), 0.32, 0.10), 480, lambda v, k: 0.122 - v[:, 1] + 0.006 * np.sin(v[:, 0] * 160), 0.0062, 0.03))
        for k in range(3): b.dur(n, bille((0.0105, 0.0150, 0.0105), ((0.150 + 0.016 * k) * s, 0.080 - 0.003 * (k == 1), 0.052 - 0.004 * abs(k - 1)), (1, 1, 1), 2, 8, 6))
    for s, n in ((1, "PatteAvG"), (-1, "PatteAvD")):
        b.dur(n, forme(lambda p, s=s: smin(sd_capsule(p, (0.052 * s, 0.100, 0.0), (0.054 * s, 0.040, 0.004), 0.050, 0.044) - poil(p, 90, 0.0030), sd_ellipsoid(p, (0.055 * s, 0.022, 0.026), (0.046, 0.024, 0.058)), 0.010), (min(0.0, 0.115 * s), 0.0, -0.07), (max(0.0, 0.115 * s), 0.16, 0.10), 380, lambda v, k: 0.036 - v[:, 1] + 0.004 * np.sin(v[:, 0] * 200), 0.0062, 0.03))
        for k in (-1, 0, 1): b.dur(n, bille((0.0135, 0.0125, 0.0135), (0.055 * s + 0.024 * k, 0.016, 0.078 - 0.007 * abs(k)), (1, 1, 1), 2, 8, 6))
    return b.dur("Collier", collier((0, 0.276, 0.004), 0.110, 0.100, -0.10))


def grand(nom, feu=False):
    """Un dragon adulte : le cou long, de vraies ailes, et une selle a sa place."""
    c, hr = (0, 0.352, 0.172), 0.070; hb = 0.180; dos = "#4A3040" if feu else "#FFF0D0"
    b = quatre(nom, hb, None, c, hr, 0.052, 0.086, 0.026, 0.118, dict(genre="m", vole=1, grand=1), ((0, 0.172, -0.132), (0, 0.128, -0.262)), (0, 0.360, 0.222), [("OreilleG", "Tete", (0.040, 0.396, 0.140)), ("OreilleD", "Tete", (-0.040, 0.396, 0.140)), ("AileG", "Racine", (0.054, 0.226, 0.040)), ("AileD", "Racine", (-0.054, 0.226, 0.040))])
    b.rig.pos[b.rig.idx["Tete"]] = np.array([0, 0.262, 0.112], b.rig.pos.dtype) if hasattr(b.rig.pos, "dtype") else (0, 0.262, 0.112)
    corps_quatre(b, hb, (0.084, 0.078, 0.140), 0.052, 0.086, 0.026, 0.118, ((0, 0.246, 0.112), 0.058, 0.050), 1700, pattes=0.0, ventre=0.12)
    def tete(p):
        d = sd_capsule(p, (0, 0.240, 0.108), (0, 0.330, 0.156), 0.048, 0.043); d = smin(d, sd_ellipsoid(p, c, (0.070, 0.060, 0.068)), 0.030); d = smin(d, sd_ellipsoid(p, (0, 0.330, 0.240), (0.045, 0.031, 0.044)), 0.034)
        for s in (1, -1): d = smin(d, sd_ellipsoid(p, (0.019 * s, 0.349, 0.272), (0.011, 0.0095, 0.012)), 0.009); d = smin(d, sd_ellipsoid(p, (0.052 * s, 0.332, 0.166), (0.026, 0.026, 0.036)), 0.02); d = smin(d, sd_ellipsoid(p, (0.040 * s, 0.392, 0.200), (0.022, 0.012, 0.026)), 0.012)
        return d
    b.dur("Tete", forme(tete, (-0.10, 0.18, 0.03), (0.10, 0.43, 0.30), 1500, lambda v, n: ou(0.318 + 0.10 * np.maximum(0, v[:, 2] - 0.235) - v[:, 1] - 9.0 * np.maximum(0, 0.185 - v[:, 2]), et((v[:, 2] - 0.108 - 0.52 * (v[:, 1] - 0.240)) - 0.018, 0.036 - np.abs(v[:, 0]), 0.330 - v[:, 1])), 0.0056))
    for s in (1, -1): b.dur("Tete", bille((0.0042, 0.0046, 0.0036), (0.019 * s, 0.352, 0.2820), H("#6A1F2A" if feu else "#5A4660"), seg=8, rings=5), pointe((0.030 * s, 0.318, 0.262), (0.031 * s, 0.303, 0.267), 0.0052, 0, 6, H("#FFF6E4")))
    b.dur("Yeux", *[oeil(0.039 * s, 0.362, 0.222, 0.0158, (0.52, 0.03, 1), 1.14, "#FFC23A" if feu else "#F0A848") for s in (1, -1)])
    for s, n in ((1, "OreilleG"), (-1, "OreilleD")):
        C = [(0.038 * s, 0.396, 0.146), (0.062 * s, 0.440, 0.112), (0.070 * s, 0.492, 0.090), (0.056 * s, 0.536, 0.094)] if feu else [(0.034 * s, 0.398, 0.148), (0.050 * s, 0.440, 0.106), (0.054 * s, 0.474, 0.050), (0.046 * s, 0.496, -0.004)]
        cn = sweep(C, [0.0140, 0.0118, 0.0080, 0.0022], 10, "objet", H(dos), n=18); q = cn.v
        if feu: k = np.clip((q[:, 1:2] - 0.47) / 0.06, 0, 1); cn.c[:, :3] = cn.c[:, :3] * (1 - k) + np.asarray(H("#FF8A3A"), float)[:3] * k
        else: cn.c[:, :3] *= 1 - 0.13 * (np.sin(np.linalg.norm(q - np.array(C[0]), axis=1)[:, None] * 260) > 0.35)
        cn.c[:, 3] = 1; cn = zone(cn, 0)
        if feu: cn.uv2[:, 1] = 0.7 * k[:, 0]
        nag = oreille((0.056 * s, 0.350, 0.142), (0.116 * s, 0.384, 0.094), 0.026, 3.2, "pointue", False, 180); nag.uv2[:, 0] = 3; b.dur(n, cn, nag)
    crete = [("Tete", 0.406, 0.150, 0.030), ("Tete", 0.384, 0.112, 0.032), ("Tete", 0.344, 0.090, 0.032), ("Tete", 0.306, 0.074, 0.030), ("Racine", 0.246, -0.092, 0.032), ("Racine", 0.226, -0.128, 0.028)]      # rien la ou l'on s'assoit
    for n, y, z, h in crete:
        if feu: b.dur(n, flamme((0, y - 0.012, z), h * 1.9, 0.0150, tris=70))
        else: b.dur(n, forme(lambda p, y=y, z=z, h=h: sd_ellipsoid(p, (0, y, z), (0.0075, h, 0.021)), (-0.02, y - 0.05, z - 0.045), (0.02, y + 0.05, z + 0.045), 76, 3, 0.0045, 0.0))
    for s in (1, -1): aile_dragon(b, s, (0.050 * s, 0.224, 0.040), [(0, 0), (0.080, 0.130), (0.250, 0.196), (0.330, 0.120), (0.262, 0.096), (0.238, 0.020), (0.176, 0.040), (0.136, -0.034), (0.084, 0.0), (0.034, -0.034)], ((0.250, 0.196), (0.262, 0.096), (0.176, 0.040), (0.084, 0.0)), 0.008, 26, 1.25, 0.16 if feu else 0.0)
    queue(b, [(0, 0.172, -0.120), (0, 0.128, -0.200), (0, 0.098, -0.290), (0, 0.118, -0.380), (0, 0.176, -0.430)], [0.044, 0.034, 0.025, 0.017, 0.010], 460)
    if feu:
        for x, h, r in ((0, 0.110, 0.030), (0.020, 0.074, 0.020), (-0.020, 0.074, 0.020)): b.dur("Queue2", flamme((x, 0.160, -0.430), h, r, 3 if x else 2, 0.95, (x * 6, 0, -0.30)))
        for x, y, z, r in ((0.080, 0.214, 0.052, 0.0110), (0.084, 0.182, 0.0, 0.0095), (0.080, 0.212, -0.056, 0.0110), (0.070, 0.180, -0.098, 0.0085)):
            for s in (1, -1): b.dur("Racine", bille((0.0045, r, r), (x * s, y, z), (1, 1, 1), 2, 9, 6, 0.85))
    else:
        pl = extrude([(0, -0.014), (0.038, 0.018), (0.022, 0.066), (0, 0.046), (-0.022, 0.066), (-0.038, 0.018)], 0.011, "objet", (1, 1, 1), 0.003); pl.transform(T(0, 0.182, -0.434) @ Rx(-24)); teinte(pl); pl.c[:, 3] = 1; b.dur("Queue2", zone(pl, 3))
    # la selle : un tapis, un siege rond, une sangle et sa boucle
    tapis = forme(lambda p: smax(sd_ellipsoid(p, (0, hb, -0.010), (0.0895, 0.0835, 0.146)), ou(np.abs(p[:, 2] + F32(0.012)) - F32(0.060), F32(0.176) - p[:, 1]), 0.006), (-0.11, 0.15, -0.09), (0.11, 0.28, 0.07), 520, 3, 0.0055, 0.0)
    siege = forme(lambda p: smin(sd_ellipsoid(p, (0, 0.268, -0.012), (0.044, 0.014, 0.050)), sd_ellipsoid(p, (0, 0.284, -0.058), (0.040, 0.020, 0.014)), 0.018), (-0.07, 0.24, -0.09), (0.07, 0.32, 0.06), 260, 0, 0.0050, 0.0); siege.c[:, :3] *= np.asarray(H("#8A5A3C"), float)[:3]; siege.c[:, 3] = 1
    t = np.linspace(0, 2 * np.pi, 33); sangle = zone(sweep([(0.0880 * np.cos(a), hb + 0.0825 * np.sin(a), 0.026) for a in t], 0.0062, 6, "objet", H("#8A5A3C"), caps=False), 0); sangle.c[:, 3] = 1
    b.dur("Racine", tapis, siege, sangle, bille((0.012, 0.012, 0.008), (0.0885, 0.176, 0.030), H("#FFD35C"), 0, 10, 6, 0.1), bille((0.012, 0.012, 0.008), (-0.0885, 0.176, 0.030), H("#FFD35C"), 0, 10, 6, 0.1))
    return b.dur("Collier", collier((0, 0.262, 0.120), 0.052, 0.050, -0.55))


LISTE = {"dragon_feu": dragon_feu, "yeti": yeti, "dragonnet_grand": lambda: grand("dragonnet_grand"), "dragon_feu_grand": lambda: grand("dragon_feu_grand", True)}

if __name__ == "__main__":
    p = os.path.join(ROOT, "data", "betes_points.json"); pts = json.load(open(p))
    for n in (sys.argv[1:] or LISTE): pts[n] = LISTE[n]().ecrire()
    json.dump(pts, open(p, "w"), ensure_ascii=False, indent=1)
