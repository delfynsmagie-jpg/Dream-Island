"""Objets a ramasser, cultiver, fabriquer, cuisiner et tenir en main.

Sorties : assets/models/collection.glb (objets de sac), cultures.glb (plants au champ), outils.glb (outils tenus).
Les couleurs sont peintes dans les sommets, comme pour les autres objets du sac.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from meubles import *  # noqa: E402,F403
from meubles import B, Cy, Sp, Tu, Ex, St, La, leaf, foliage, blossom, finish as _finish, pot, round_poly, CREAM, GOLD, METAL, LEAF, PI, R_  # noqa: E402

G1, G2, G3 = hexc("#4E9258"), hexc("#6FB36B"), hexc("#9CCB5A")
H = hexc
LEGER = [False]                 # vrai pour les plants au champ : memes formes, beaucoup moins de triangles


def q_(n, m):
    """Finesse d'une forme : n dans le sac, m au champ."""
    return m if LEGER[0] else n


# --------------------------------------------------------------------------- matieres
def bois():
    ms = []
    for x, y in ((-0.075, 0.07), (0.075, 0.07), (0.0, 0.195)):
        ms += [Tu([(x, y, -0.17), (x, y, 0.17)], 0.070, 0, WOOD * R_.uniform(0.92, 1.05), 10, n=2)]
        for s in (-1, 1): ms += [La([(0, 0), (0.060, 0), (0, 0.004)], x, y, s * 0.172, 0, WOOD_L, 12, M=Rx(90 * s)), La([(0.026, 0), (0.033, 0.003), (0.040, 0)], x, y, s * 0.173, 0, WOOD, 12, M=Rx(90 * s))]
    return ms + [Tu([(np.cos(a) * 0.155, 0.12 + np.sin(a) * 0.150, 0.0) for a in np.linspace(0, 2 * PI, 17)], 0.012, 0, H("#E9CB92"), 6, caps=False)]


def fibre():
    ms = []
    for i in range(22): a = R_.uniform(0, 2 * PI); r = R_.uniform(0.0, 0.05); r2 = R_.uniform(0.05, 0.16); h = R_.uniform(0.30, 0.42); x, z = np.cos(a), np.sin(a); ms.append(Tu([(x * r * 1.6, 0.0, z * r * 1.6), (x * r, 0.13, z * r), (x * r2 * 0.6, h * 0.75, z * r2 * 0.6), (x * r2, h, z * r2)], [0.013, 0.003], 0, mixc(G2, H("#D8D27A"), np.array([R_.uniform()]))[0], 5, n=7))
    return ms + [Tu([(np.cos(a) * 0.066, 0.125, np.sin(a) * 0.066) for a in np.linspace(0, 2 * PI, 13)], 0.016, 0, H("#C79A6B"), 6, caps=False)]


def argile():
    m = rbox(0.34, 0.17, 0.24, 0.055, 3, color=H("#C98A6A")); m.translate(0, 0.085, 0); m.v[:, 1] += 0.012 * np.sin(m.v[:, 0] * 18) * (m.v[:, 1] > 0.12); m.recompute_normals()
    return [z2(m), Sp(0.075, 0.055, 0.070, 0.07, 0.185, 0.02, 0, H("#D59A78"))] + [La([(0, 0.004), (0.022, 0.003), (0.030, 0.0)], x, 0.172, z, 0, H("#A86C50"), 10) for x, z in ((-0.09, 0.03), (-0.07, -0.05))]


def rocher_fac(col, s=(0.17, 0.13, 0.15), seed=1, y=0.11):
    r = np.random.default_rng(seed); m = ellipsoid(s, (0, y, 0), 9, 6, color=col); m.v += r.uniform(-0.022, 0.022, m.v.shape); m.v[:, 1] = np.maximum(m.v[:, 1], 0.0); m = m.flat() if hasattr(m, "flat") else m; m.recompute_normals(); return z2(m)


def minerai():
    ms = [rocher_fac(H("#6E6A86"), seed=4)]
    for x, y, z, r in ((0.09, 0.16, 0.10, 0.042), (-0.08, 0.12, 0.13, 0.036), (0.0, 0.225, 0.03, 0.040), (-0.13, 0.17, -0.01, 0.030), (0.14, 0.08, 0.06, 0.028)): ms.append(Sp(r, r * 0.85, r, x, y, z, 0, H("#F2A65A") * R_.uniform(0.94, 1.03), 6, 4))
    return ms


def cristal():
    ms = [rocher_fac(H("#8A7FA8"), (0.15, 0.055, 0.13), 7, 0.04)]
    for x, z, h, r, ax, az, c in ((0, 0, 0.36, 0.055, 0, 0, "#C9A2F5"), (0.075, 0.02, 0.25, 0.042, 0, -22, "#B98CF2"), (-0.075, 0.01, 0.27, 0.044, 8, 20, "#D9C2FF"), (0.02, 0.075, 0.19, 0.036, 26, -4, "#A9B8FF"), (-0.02, -0.07, 0.21, 0.036, -20, 6, "#C9A2F5")):
        ms.append(La([(0, 0), (r * 0.86, 0), (r, h * 0.62), (r * 0.72, h * 0.80), (0, h)], x, 0.03, z, 0, H(c), 6, M=Rx(ax) @ Rz(az), glow=0.30))
    return ms


def flocon():
    c = H("#DFF1FF"); ms = [Sp(0.030, 0.030, 0.018, 0, 0.21, 0, 0, WHITE)]
    for i in range(6):
        a = i * PI / 3; d = np.array([np.cos(a), np.sin(a)]); n = np.array([-d[1], d[0]]); P = lambda r, s=0.0: (d[0] * r + n[0] * s, 0.21 + d[1] * r + n[1] * s, 0)
        ms.append(Tu([P(0), P(0.19)], 0.015, 0, c, 6, n=2))
        for r, l in ((0.085, 0.055), (0.135, 0.040)): ms += [Tu([P(r), P(r + l * 0.7, s * l)], 0.011, 0, c, 5, n=2) for s in (-1, 1)]
    return ms


# --------------------------------------------------------------------------- fruits
def fruit_rond(c, r=0.085, sy=0.95, feuille=True, creux=True):
    m = ellipsoid((r, r * sy, r), (0, r * sy, 0), 18, 12, color=H(c)); t = np.clip(m.v[:, 1:2] / (2 * r * sy), 0, 1); m.c[:, :3] = np.clip(H(c) * (0.86 + 0.22 * t), 0, 1)
    ms = [z2(m)]
    if creux: ms.append(Tu([(0, 2 * r * sy - 0.012, 0), (0.008, 2 * r * sy + 0.035, 0)], 0.008, 0, WOOD_D, 5, n=2))
    if feuille: ms.append(leaf(0.085, 0.024, T(0.004, 2 * r * sy + 0.012, 0) @ Rz(18)))
    return ms


def poire():
    m = lathe([(0, 0), (0.055, 0.006), (0.088, 0.060), (0.082, 0.115), (0.050, 0.170), (0.038, 0.215), (0.020, 0.236), (0, 0.238)], 18, color=H("#C5D65A")); t = np.clip(m.v[:, 0:1] / 0.09 * 0.5 + 0.5, 0, 1); m.c[:, :3] = mixc(H("#B9D056"), H("#E9C95A"), t[:, 0]); return [z2(m), Tu([(0, 0.23, 0), (0.012, 0.275, 0)], 0.008, 0, WOOD_D, 5, n=2), leaf(0.08, 0.022, T(0.004, 0.245, 0) @ Rz(14))]


def orange():
    return fruit_rond("#FF9E3F", 0.088, 0.94)


def peche():
    ms = fruit_rond("#FFB08F", 0.090, 0.92); m = ms[0]; m.c[:, :3] = mixc(H("#FFC39A"), H("#F5807A"), np.clip(m.v[:, 0] / 0.09 * 0.6 + 0.45, 0, 1)); return ms


def citron():
    m = ellipsoid((0.078, 0.078, 0.078), (0, 0.078, 0), 18, 12, color=H("#FFE05A")); m.v[:, 0] *= 1.0 + 0.55 * np.abs(m.v[:, 0] / 0.078) ** 3; m.recompute_normals(); return [z2(m), leaf(0.085, 0.024, T(-0.09, 0.100, 0) @ Rz(30))]


def cerise():
    ms = []
    for x, y, z in ((-0.055, 0.05, 0.0), (0.055, 0.045, 0.02)): ms += [Sp(0.048, 0.046, 0.048, x, y, z, 0, H("#E0455E"), 14, 9), Tu([(x, y + 0.04, z), (x * 0.6, 0.16, z), (0.0, 0.245, 0)], 0.006, 0, G2, 5, n=8)]
    return ms + [leaf(0.10, 0.028, T(0.0, 0.24, 0) @ Rz(-12))]


# --------------------------------------------------------------------------- recoltes
def tomate():
    m = ellipsoid((0.085, 0.072, 0.085), (0, 0.072, 0), q_(20, 9), q_(12, 6), color=H("#E8503F")); a = np.arctan2(m.v[:, 0], m.v[:, 2]); k = 1 - 0.05 * np.abs(np.cos(a * 2.5)) ** 4; m.v[:, 0] *= k; m.v[:, 2] *= k; m.recompute_normals(); return [z2(m)] + [leaf(0.065, 0.013, T(0, 0.142, 0) @ Ry(i * 72) @ Rz(-8), G2, 3) for i in range(q_(5, 0))] + [Tu([(0, 0.14, 0), (0.005, 0.175, 0)], 0.008, 0, G1, 5, n=2)]


def carotte():
    m = lathe([(0, 0), (0.012, 0.01), (0.036, 0.13), (0.050, 0.235), (0.040, 0.258), (0, 0.262)], 14, color=H("#F58A3C")); m.c[:, :3] = np.clip(H("#F58A3C") * (1 - 0.10 * (np.sin(m.v[:, 1:2] * 110) > 0.7)), 0, 1); ms = [z2(m)]
    for i in range(7): a = i * 0.9; ms.append(Tu([(0, 0.25, 0), (np.cos(a) * 0.03, 0.33, np.sin(a) * 0.03), (np.cos(a) * 0.075, 0.39 + 0.02 * (i % 3), np.sin(a) * 0.075)], [0.009, 0.004], 0, (G2, G3)[i % 2], 5, n=6))
    return ms


def pomme_de_terre():
    m = sdf_mesh(lambda p: smin(sd_ellipsoid(p, (0, 0.075, 0), (0.115, 0.078, 0.082)), sd_ellipsoid(p, (0.05, 0.085, 0.01), (0.075, 0.070, 0.070)), 0.04), (-0.16, -0.02, -0.12), (0.17, 0.2, 0.12), 0.016, q_(420, 90), "objet", H("#D9AE72"), project=2); return [z2(m)] + [Sp(0.010, 0.005, 0.010, x, y, z, 0, H("#A97F4C"), 6, 4) for x, y, z in ((0.02, 0.150, 0.03), (-0.06, 0.125, 0.05), (0.09, 0.12, 0.055), (-0.02, 0.09, 0.080))]


def fraise():
    m = lathe([(0, 0), (0.024, 0.008), (0.062, 0.070), (0.070, 0.118), (0.045, 0.150), (0, 0.155)], q_(16, 8), color=H("#F0485A")); ms = [z2(m)]
    if LEGER[0]: return ms + [leaf(0.075, 0.022, T(0, 0.150, 0) @ Ry(i * 120) @ Rz(-6), G2, 3) for i in range(3)]
    for k, (y, r) in enumerate(((0.045, 0.047), (0.080, 0.067), (0.112, 0.071))): ms += [Sp(0.0055, 0.008, 0.0055, np.cos(a) * r, y, np.sin(a) * r, 0, H("#FFE08A"), 5, 4) for a in np.linspace(0, 2 * PI, 8)[:-1] + k * 0.4]
    return ms + [leaf(0.062, 0.015, T(0, 0.150, 0) @ Ry(i * 60) @ Rz(-6), G2, 3) for i in range(6)] + [Tu([(0, 0.15, 0), (0.005, 0.185, 0)], 0.007, 0, G1, 5, n=2)]


def courge():
    m = lathe([(0, 0), (0.08, 0.005), (0.135, 0.050), (0.142, 0.100), (0.105, 0.160), (0.03, 0.172), (0, 0.160)], q_(36, 20), color=H("#F08A3C")); a = np.arctan2(m.v[:, 0], m.v[:, 2]); k = 1 - 0.085 * np.abs(np.cos(a * 5)) ** 6; m.v[:, 0] *= k; m.v[:, 2] *= k; m.recompute_normals(); m.smooth_normals_by_position(); return [z2(m), Tu([(0, 0.155, 0), (0.012, 0.205, 0), (0.045, 0.225, 0)], [0.020, 0.012], 0, H("#6E9C4E"), 7, n=7), leaf(0.13, 0.05, T(-0.02, 0.165, 0.02) @ Ry(140) @ Rz(-10), G2)]


def mais():
    ms = [La([(0, 0), (0.030, 0.005), (0.046, 0.06), (0.044, 0.18), (0.022, 0.27), (0, 0.285)], 0, 0, 0, 0, H("#FFD24A"), q_(14, 8))]
    for k in range(q_(9, 0)): y = 0.06 + k * 0.024; r = 0.046 * (1 - max(0, (y - 0.17)) * 4.2) + 0.002; ms += [Sp(0.0105, 0.0105, 0.0085, np.cos(a) * r, y, np.sin(a) * r, 0, H("#FFDC62"), 5, 4) for a in np.linspace(0, 2 * PI, 11)[:-1]]
    for i in range(4): a = i * 90; m = leaf(0.24, 0.050, Ry(a) @ T(0.040, 0.0, 0) @ Rz(72), (G2, G3)[i % 2], 7); ms.append(m)
    return ms


def ble():
    ms = []
    for i in range(7):
        a = i * 0.9; r = 0.02 + 0.012 * (i % 3); x, z = np.cos(a) * r, np.sin(a) * r; tx, tz = x * 4.6, z * 4.6; h = 0.30 + 0.03 * (i % 3); ms.append(Tu([(x * 1.8, 0, z * 1.8), (x * 0.6, 0.13, z * 0.6), (tx, h, tz)], 0.007, 0, H("#D9B45A"), 5, n=7))
        for k in range(5): ms.append(Sp(0.013, 0.020, 0.013, tx * (1 + k * 0.05) + (0.010 if k % 2 else -0.010), h + k * 0.022, tz * (1 + k * 0.05), 0, H("#EBC766"), 6, 5))
    return ms + [Tu([(np.cos(a) * 0.036, 0.125, np.sin(a) * 0.036) for a in np.linspace(0, 2 * PI, 11)], 0.012, 0, H("#E98B77"), 6, caps=False)]


def salade():
    ms = [Sp(0.075, 0.070, 0.075, 0, 0.075, 0, 0, H("#BFE07A"), 12, 8)]
    for k, (n, r, up, L) in enumerate(((7, 0.045, 58, 0.13), (8, 0.055, 30, 0.15))): ms += [leaf(L, 0.062, Ry(i * 360 / n + k * 20) @ T(r * 0.6, 0.030, 0) @ Rz(up), mixc(H("#8CCB5E"), H("#C9E88A"), np.array([1 - k * 0.7]))[0], 5) for i in range(n)]
    return ms


# --------------------------------------------------------------------------- divers
def sachet(fn, s=0.62):
    ms = [B(0.24, 0.30, 0.045, 0, 0, 0, 0, H("#F6E7CD"), r=0.020, seg=2), B(0.245, 0.055, 0.05, 0, 0.255, 0, 0, H("#8CCFB4"), r=0.012), Ex(round_poly(0.085, 0.085), 0.006, 0, 0.13, 0.024, 0, WHITE, 0.001)]
    for m in fn(): m.transform(T(0, 0.055, 0.050) @ S(s)); ms.append(m)
    return ms


def pousse(kind):
    ms = [pot(0.085, 0.11, zone=0) if False else La([(0, 0), (0.060, 0), (0.082, 0.095), (0.088, 0.097), (0.088, 0.112), (0.072, 0.112), (0, 0.10)], 0, 0, 0, 0, H("#C9744F"), 16)]
    if kind == "sapin":
        for y, r, h in ((0.17, 0.10, 0.13), (0.24, 0.078, 0.11), (0.31, 0.052, 0.10)): ms.append(La([(r, 0), (r * 0.4, h * 0.6), (0, h)], 0, y, 0, 0, H("#3F8E6C"), 12))
        return ms + [Tu([(0, 0.10, 0), (0, 0.20, 0)], 0.014, 0, WOOD_D, 6, n=2)]
    if kind == "palmier":
        ms.append(Tu([(0, 0.10, 0), (0.01, 0.22, 0)], [0.020, 0.014], 0, WOOD, 7, n=5))
        return ms + [leaf(0.17, 0.028, T(0.01, 0.22, 0) @ Ry(i * 60) @ Rz(26), (G1, G2)[i % 2], 5) for i in range(6)]
    ms += [Tu([(0, 0.10, 0), (0.008, 0.24, 0)], [0.014, 0.009], 0, WOOD_D, 6, n=5)]; f = {"cerisier": ("#FFB6CC", None)}.get(kind, ("#6FB36B", {"pommier": "#E8566A", "poirier": "#D8D84F", "oranger": "#FF9E3F", "pecher": "#FFA88A", "citronnier": "#FFE05A"}.get(kind)))
    for x, y, z, r in ((0, 0.31, 0, 0.085), (-0.055, 0.275, 0.02, 0.058), (0.06, 0.28, -0.01, 0.056)): ms.append(Sp(r, r * 0.88, r, x, y, z, 0, H(f[0]) * R_.uniform(0.94, 1.03), 10, 7))
    if f[1]: ms += [Sp(0.020, 0.020, 0.020, x, y, z, 0, H(f[1]), 8, 6) for x, y, z in ((0.045, 0.30, 0.070), (-0.04, 0.33, 0.070), (0.0, 0.265, 0.075), (0.085, 0.265, 0.03))]
    return ms


def engrais():
    return [B(0.24, 0.27, 0.15, 0, 0, 0, 0, H("#B98A5E"), r=0.05, seg=3), B(0.20, 0.05, 0.06, 0, 0.25, 0, 0, H("#A67850"), r=0.018, seg=2), Ex(round_poly(0.072, 0.072), 0.008, 0, 0.135, 0.075, 0, H("#FFF1D6"), 0.001)] + [leaf(0.068, 0.020, T(0, 0.115, 0.084) @ Rz(90 + s * 34) @ Rx(90), G2, 3) for s in (-1, 1)]


def bouteille():
    return [La([(0, 0), (0.062, 0), (0.070, 0.02), (0.070, 0.16), (0.055, 0.195), (0.026, 0.225), (0.024, 0.275), (0.032, 0.280), (0.032, 0.292), (0, 0.292)], 0, 0, 0, 0, H("#A9DDE0"), 16), Cy(0.022, 0.024, 0.045, 0, 0.275, 0, 0, H("#C79A6B"), 10), Tu([(-0.030, 0.035, 0.045), (0.030, 0.150, 0.048)], 0.034, 0, CREAM, 9, n=2), Tu([(-0.012, 0.075, 0.075), (0.012, 0.110, 0.078)], 0.014, 0, H("#E98B77"), 7, n=2)]


def cadeau():
    return [B(0.24, 0.19, 0.24, 0, 0, 0, 0, H("#8F7EE6"), r=0.016, seg=2), B(0.26, 0.05, 0.26, 0, 0.175, 0, 0, H("#A394F0"), r=0.012), B(0.05, 0.232, 0.265, 0, 0, 0, 0, H("#FFD166"), r=0.006), B(0.265, 0.232, 0.05, 0, 0, 0, 0, H("#FFD166"), r=0.006)] + [Tu([(0, 0.225, 0), (s * 0.055, 0.285, 0.0), (s * 0.085, 0.245, 0.0), (0, 0.225, 0)], 0.016, 0, H("#FFDD85"), 6, n=11) for s in (-1, 1)]


def carnet(c="#E58A72", c2="#FFD35C"):
    return [B(0.21, 0.045, 0.28, 0, 0, 0, 0, H(c), r=0.012, seg=2), B(0.195, 0.033, 0.265, 0.008, 0.006, 0, 0, CREAM, r=0.004), B(0.21, 0.010, 0.28, 0, 0.037, 0, 0, H(c), r=0.004), St(0.055, 0.01, 0.050, 0, 0, H(c2), 0.010, Rx(-90)), B(0.022, 0.050, 0.284, -0.072, 0, 0, 0, H(c) * 0.86, r=0.004)]


def bourse():
    m = lathe([(0, 0), (0.09, 0.004), (0.125, 0.065), (0.105, 0.135), (0.045, 0.175), (0.065, 0.215), (0.05, 0.218), (0, 0.205)], 20, color=H("#B98CF2")); a = np.arctan2(m.v[:, 0], m.v[:, 2]); k = 1 + 0.04 * np.cos(a * 8) * (m.v[:, 1] > 0.12); m.v[:, 0] *= k; m.v[:, 2] *= k; m.recompute_normals(); return [z2(m), Tu([(np.cos(a) * 0.050, 0.172, np.sin(a) * 0.050) for a in np.linspace(0, 2 * PI, 13)], 0.012, 0, GOLD, 6, caps=False), St(0.050, 0, 0.082, 0.118, 0, GOLD, 0.014, Rx(-14)), Ex(round_poly(0.045, 0.045), 0.014, 0.115, 0.008, 0.075, 0, GOLD, 0.003, M=Rx(-86)), Ex(round_poly(0.045, 0.045), 0.014, 0.085, 0.024, 0.115, 0, GOLD, 0.003, M=Rx(-70))]


def songe():
    return [Ex(round_poly(0.12, 0.12, 26), 0.035, 0, 0.13, 0, 0, GOLD, 0.008), La([(0.092, 0), (0.104, 0.008), (0.116, 0)], 0, 0.13, 0.018, 0, H("#FFE49A"), 24, M=Rx(90)), St(0.070, 0, 0.13, 0.020, 0, H("#FFF1C4"), 0.010)]


def perle_reve():
    return [Sp(0.085, 0.085, 0.085, 0, 0.10, 0, 0, H("#BFD9FF"), 20, 14, glow=0.6), La([(0.055, 0), (0.075, 0.015), (0.060, 0.030), (0.045, 0.012)], 0, 0, 0, 0, GOLD, 18), St(0.040, 0, 0.105, 0.072, 0, H("#FFF1C4"), 0.02, glow=0.8)]


# --------------------------------------------------------------------------- cuisine
def assiette(r=0.135, c=WHITE, c2="#F2A65A"):
    return [La([(0, 0), (r * 0.6, 0), (r, 0.018), (r, 0.024), (r * 0.62, 0.010), (0, 0.010)], 0, 0, 0, 0, c, 22), La([(r * 0.90, 0), (r * 0.945, 0.002), (r * 0.99, 0)], 0, 0.0205, 0, 0, H(c2), 22)]


def bol(c, r=0.105):
    return [La([(0, 0), (r * 0.45, 0), (r * 0.52, 0.012), (r * 0.92, 0.060), (r, 0.095), (r * 0.93, 0.095), (r * 0.84, 0.065), (0, 0.055)], 0, 0, 0, 0, H(c), 20)]


def verre(c, h=0.17):
    return [La([(0, 0), (0.044, 0), (0.056, h), (0.050, h), (0.046, h * 0.86), (0, h * 0.86)], 0, 0, 0, 0, H(c), 16)]


def tarte_pomme():
    ms = assiette() + [La([(0, 0), (0.092, 0), (0.110, 0.040), (0.100, 0.046), (0, 0.040)], 0, 0.012, 0, 0, H("#E0A85A"), 22)]
    return ms + [Ex([(np.cos(t) * 0.038, np.sin(t) * 0.022) for t in np.linspace(0, 2 * PI, 12)[:-1]], 0.012, np.cos(a) * r, 0.058, np.sin(a) * r, 0, H("#FFD98A"), 0.003, M=Ry(np.degrees(-a) + 90) @ Rx(-70)) for r, n in ((0.066, 9), (0.030, 5)) for a in np.linspace(0, 2 * PI, n + 1)[:-1]] + [Sp(0.014, 0.012, 0.014, 0, 0.064, 0, 0, H("#E8566A"), 7, 5)]


def soupe_courge():
    return bol("#6E86D6") + [La([(0, 0), (0.092, 0), (0, 0.004)], 0, 0.078, 0, 0, H("#F59A45"), 20), Tu([(np.cos(a) * r, 0.0835, np.sin(a) * r) for a, r in zip(np.linspace(0, 4.4, 14), np.linspace(0.012, 0.055, 14))], 0.005, 0, CREAM, 5)] + [leaf(0.034, 0.010, T(0.02, 0.085, 0.03) @ Ry(i * 120) @ Rz(12), G2, 3) for i in range(3)]


def salade_composee():
    ms = bol("#FFF1D6", 0.115)
    for i in range(12): a = i * 2.4; r = 0.022 * np.sqrt(i); ms.append(leaf(0.075, 0.030, T(np.cos(a) * r, 0.080, np.sin(a) * r) @ Ry(np.degrees(-a)) @ Rz(35), (G2, G3)[i % 2], 4))
    return ms + [Sp(0.020, 0.018, 0.020, x, 0.115, z, 0, H(c), 8, 6) for x, z, c in ((0.04, 0.03, "#E8503F"), (-0.045, 0.02, "#E8503F"), (0.0, -0.045, "#FFD24A"), (0.055, -0.03, "#FFD24A"), (-0.01, 0.055, "#F58A3C"))]


def pain():
    m = ellipsoid((0.165, 0.062, 0.070), (0, 0.055, 0), 20, 12, color=H("#DDA05A")); m.v[:, 1] = np.maximum(m.v[:, 1], 0); m.recompute_normals(); return [z2(m)] + [Tu([(x - 0.022, 0.108 - abs(x) * 0.14, -0.030), (x + 0.022, 0.114 - abs(x) * 0.14, 0.030)], 0.010, 0, H("#F6D9A0"), 6, n=2) for x in (-0.085, -0.028, 0.028, 0.085)]


def confiture():
    return [La([(0, 0), (0.062, 0), (0.070, 0.02), (0.070, 0.115), (0.056, 0.135), (0, 0.135)], 0, 0, 0, 0, H("#E8485E"), 18), La([(0.062, 0), (0.092, -0.020), (0.090, -0.012), (0.062, 0.012), (0, 0.022)], 0, 0.140, 0, 0, H("#FFF1D6"), 18), Tu([(np.cos(a) * 0.066, 0.138, np.sin(a) * 0.066) for a in np.linspace(0, 2 * PI, 15)], 0.007, 0, H("#6CC9AD"), 5, caps=False), Ex(round_poly(0.040, 0.034), 0.008, 0, 0.070, 0.070, 0, CREAM, 0.001)]


def gratin():
    return [B(0.30, 0.080, 0.19, 0, 0, 0, 0, H("#E98B77"), r=0.030, seg=3), B(0.27, 0.020, 0.16, 0, 0.070, 0, 0, H("#F6CE72"), r=0.008, seg=2)] + [Sp(0.030, 0.010, 0.026, x, 0.090, z, 0, H("#E3A64C") * R_.uniform(0.92, 1.06), 8, 5) for x in (-0.09, -0.03, 0.03, 0.09) for z in (-0.045, 0.0, 0.045)] + [Tu([(s * 0.15, 0.055, 0.03), (s * 0.185, 0.060, 0), (s * 0.15, 0.055, -0.03)], 0.010, 0, H("#D9765F"), 6, n=7) for s in (-1, 1)]


def crepes():
    return assiette(c2="#8CC4F4") + [La([(0, 0), (0.098, 0), (0.102, 0.006), (0, 0.013)], R_.uniform(-0.006, 0.006), 0.012 + k * 0.012, R_.uniform(-0.006, 0.006), 0, H("#F0C67E") * R_.uniform(0.94, 1.03), 20) for k in range(5)] + [B(0.030, 0.014, 0.030, 0, 0.080, 0, 0, H("#FFF1B0"), r=0.004)] + [Tu([(np.cos(a) * 0.05, 0.080, np.sin(a) * 0.05), (np.cos(a) * 0.10, 0.074, np.sin(a) * 0.10), (np.cos(a) * 0.105, 0.045, np.sin(a) * 0.105)], 0.009, 0, H("#C8743A"), 6, n=7) for a in (0.4, 2.2, 3.9, 5.3)]


def jus(c, d):
    return verre(c) + [Tu([(0.015, 0.05, 0), (0.030, 0.17, 0), (0.055, 0.215, 0)], 0.007, 0, H("#FF8D78"), 6, n=8), Ex(round_poly(0.040, 0.040), 0.010, -0.048, 0.165, 0, 0, H(d), 0.002), Ex(round_poly(0.031, 0.031), 0.012, -0.048, 0.165, 0, 0, mixc(H(d), WHITE, np.array([0.45]))[0], 0.001)]


def chocolat_chaud():
    return [La([(0, 0), (0.055, 0), (0.064, 0.015), (0.068, 0.115), (0.060, 0.115), (0.056, 0.095), (0, 0.095)], 0, 0, 0, 0, H("#8F7EE6"), 18), Tu([(0.066, 0.092, 0), (0.108, 0.085, 0), (0.104, 0.040, 0), (0.064, 0.030, 0)], 0.010, 0, H("#8F7EE6"), 7, n=11), La([(0, 0), (0.057, 0), (0, 0.003)], 0, 0.100, 0, 0, H("#8A5638"), 16)] + [Sp(0.018, 0.013, 0.018, x, 0.108, z, 0, WHITE, 8, 6) for x, z in ((0.016, 0.018), (-0.022, 0.006), (0.006, -0.024))] + [St(0.030, 0, 0.058, 0.066, 0, GOLD, 0.008)]


def poisson_grille():
    return assiette(0.150, c2="#6CC9AD") + [Sp(0.090, 0.022, 0.040, -0.008, 0.032, 0, 0, H("#D98F52"), 14, 8), Ex([(0, 0), (0.055, 0.036), (0.045, 0), (0.055, -0.036)], 0.012, 0.075, 0.030, 0, 0, H("#C67C42"), 0.002, M=Rx(-90)), Sp(0.007, 0.005, 0.007, -0.070, 0.049, 0.015, 0, H("#4A3036"), 6, 4)] + [Tu([(x, 0.053, -0.024), (x + 0.012, 0.053, 0.024)], 0.005, 0, H("#9A5A30"), 5, n=2) for x in (-0.04, -0.01, 0.02)] + [Ex(round_poly(0.026, 0.026), 0.010, 0.02, 0.024, 0.075, 0, H("#FFE05A"), 0.002, M=Rx(-90))] + [leaf(0.05, 0.014, T(-0.05, 0.022, 0.075) @ Ry(i * 40) @ Rz(10), G2, 3) for i in range(3)]


def gateau_etoile():
    return assiette(c2="#FFD166") + [Cy(0.085, 0.085, 0.060, 0, 0.012, 0, 0, H("#F6D9A0"), 20), Cy(0.088, 0.086, 0.026, 0, 0.066, 0, 0, H("#FFB3C4"), 20), St(0.050, 0, 0.112, 0, 0, GOLD, 0.022)] + [Sp(0.010, 0.010, 0.010, np.cos(a) * 0.070, 0.094, np.sin(a) * 0.070, 0, H(("#8CC4F4", "#FFFFFF", "#6CC9AD")[i % 3]), 6, 5) for i, a in enumerate(np.linspace(0, 2 * PI, 10)[:-1])]


def glace():
    return [La([(0, 0), (0.012, 0.0), (0.048, 0.130), (0.040, 0.132), (0, 0.120)], 0, 0, 0, 0, H("#E0A85A"), 14), Sp(0.055, 0.050, 0.055, 0, 0.160, 0, 0, H("#FFB3C4"), 14, 9), Sp(0.047, 0.044, 0.047, 0.004, 0.222, 0, 0, H("#BFE6F2"), 14, 9), Sp(0.036, 0.034, 0.036, 0, 0.275, 0, 0, H("#FFF1B0"), 12, 8), Sp(0.015, 0.015, 0.015, 0, 0.318, 0, 0, H("#E0455E"), 8, 6)]


def the_fleurs():
    return assiette(0.105, c2="#C9A2F5") + [La([(0, 0), (0.034, 0), (0.060, 0.050), (0.064, 0.072), (0.058, 0.072), (0.050, 0.050), (0, 0.045)], 0, 0.012, 0, 0, WHITE, 18), Tu([(0.060, 0.070, 0), (0.092, 0.064, 0), (0.056, 0.034, 0)], 0.007, 0, WHITE, 6, n=9), La([(0, 0), (0.056, 0), (0, 0.003)], 0, 0.070, 0, 0, H("#E3B25A"), 16)] + blossom(0.012, 0.078, 0.012, 0.026, H("#FF9FB2"))


def brochette():
    ms = assiette(0.140, c2="#FF8D78")
    for z, cs in ((-0.03, ("#E8503F", "#FFD24A", "#6FB36B", "#D9724F", "#E8503F")), (0.035, ("#D9724F", "#6FB36B", "#FFD24A", "#E8503F", "#D9724F"))): ms += [Tu([(-0.15, 0.040, z), (0.15, 0.040, z)], 0.005, 0, WOOD_L, 5, n=2)] + [Sp(0.021, 0.021, 0.021, -0.08 + i * 0.040, 0.040, z, 0, H(c), 8, 6) for i, c in enumerate(cs)]
    return ms


def compote():
    return bol("#8CCFB4", 0.090) + [La([(0, 0.006), (0.040, 0.004), (0.078, 0)], 0, 0.066, 0, 0, H("#FFC27A"), 18)] + [St(0.022, 0.02, 0.080, 0.01, 0, H("#C8743A"), 0.010, Rx(-90))]


# --------------------------------------------------------------------------- plants au champ
def semis():
    ms = [La([(0, 0.030), (0.06, 0.024), (0.12, 0.0)], 0, 0, 0, 0, H("#7B5544"), 12)]
    return ms + [leaf(0.075, 0.024, T(0, 0.055, 0) @ Ry(a) @ Rz(34), G3, 4) for a in (20, 200)] + [Tu([(0, 0.02, 0), (0, 0.06, 0)], 0.008, 0, G2, 5, n=2)]


def touffe(n, r, h, c1=G1, c2=G3, w=0.045, up=(40, 78)):
    ms = []
    for i in range(n): a = i * 137.5; e = R_.uniform(*up); ms.append(leaf(h * R_.uniform(0.8, 1.1), w * R_.uniform(0.8, 1.15), Ry(a) @ T(r * R_.uniform(0, 0.6), 0.015, 0) @ Rz(e), mixc(c1, c2, np.array([R_.uniform()]))[0], 5))
    return ms


def plant(kind, mur):
    k = 1.0 if mur else 0.62; terre = [La([(0, 0.035), (0.08, 0.028), (0.16, 0.0)], 0, 0, 0, 0, H("#7B5544"), 14)]
    def put(ms, x, y, z, s=1.0, M=None):
        for m in ms: m.transform(T(x, y, z) @ (M if M is not None else np.eye(4)) @ S(s))
        return ms
    if kind == "tomate":
        ms = [Tu([(0, 0, -0.02), (0, 0.66 * k, -0.02)], 0.010, 0, WOOD_L, 6, n=2), Tu([(0, 0, 0.01), (0.03, 0.25 * k, 0.02), (-0.02, 0.58 * k, 0.0)], [0.013, 0.007], 0, G1, 6, n=8)] + put(touffe(14, 0.02, 0.17, w=0.040, up=(10, 60)), 0, 0.20 * k, 0) + put(touffe(9, 0.02, 0.14, w=0.034, up=(10, 60)), 0, 0.42 * k, 0)
        return terre + ms + (sum([put(tomate(), x, y, z, 0.62) for x, y, z in ((0.10, 0.24, 0.06), (-0.10, 0.32, 0.05), (0.05, 0.42, -0.07), (-0.05, 0.16, 0.10))], []) if mur else [])
    if kind == "carotte": return terre + put(touffe(12 if mur else 7, 0.02, 0.24 * (1.2 if mur else 0.9), w=0.022, up=(50, 82)), 0, 0.02, 0) + ([La([(0.044, 0), (0.040, 0.030), (0, 0.040)], 0, 0.022, 0, 0, H("#F58A3C"), 12)] if mur else [])
    if kind == "pomme_de_terre": return terre + put(touffe(18 if mur else 10, 0.06, 0.18 * (1.15 if mur else 0.85), w=0.050, up=(30, 75)), 0, 0.02, 0) + (sum([blossom(x, y, z, 0.034, WHITE) for x, y, z in ((0.05, 0.22, 0.03), (-0.06, 0.20, 0.0), (0.0, 0.23, -0.05))], []) + put(pomme_de_terre(), 0.13, 0.005, 0.08, 0.55) + put(pomme_de_terre(), -0.12, 0.005, 0.10, 0.50) if mur else [])
    if kind == "fraise": return terre + put(touffe(16 if mur else 9, 0.04, 0.15 * (1.1 if mur else 0.8), w=0.055, up=(22, 62)), 0, 0.02, 0) + (sum([put(fraise(), x, y, z, 0.50, Rz(r)) for x, y, z, r in ((0.13, 0.04, 0.07, 20), (-0.12, 0.05, 0.08, -24), (0.03, 0.04, 0.15, 0), (-0.05, 0.05, -0.13, 10), (0.12, 0.05, -0.08, -14))], []) if mur else blossom(0.04, 0.15, 0.03, 0.034, WHITE))
    if kind == "courge": return terre + put(touffe(12 if mur else 8, 0.05, 0.22 * (1.1 if mur else 0.75), w=0.085, up=(18, 52)), 0, 0.03, 0) + (put(courge(), 0.12, 0.01, 0.10, 1.05) + put(courge(), -0.14, 0.01, 0.03, 0.72) + blossom(-0.02, 0.17, -0.10, 0.060, H("#FFB23F")) if mur else blossom(0.05, 0.12, 0.05, 0.045, H("#FFB23F")))
    if kind == "mais":
        ms = [Tu([(0, 0, 0), (0.015, 0.45 * k, 0), (0, 0.98 * k, 0)], [0.022, 0.010], 0, G2, 7, n=8)] + [leaf(0.34 * k, 0.040, Ry(i * 130) @ T(0.01, (0.16 + i * 0.12) * k, 0) @ Rz(38), (G1, G2, G3)[i % 3], 7) for i in range(6)] + [Tu([(0, 0.95 * k, 0), (np.cos(i) * 0.06, 1.08 * k, np.sin(i) * 0.06)], 0.006, 0, H("#E9C15A"), 5, n=2) for i in range(5)]
        return terre + ms + (put(mais(), 0.045, 0.42, 0.02, 0.80, Rz(-20)) + put(mais(), -0.045, 0.56, -0.01, 0.74, Rz(20)) if mur else [])
    if kind == "ble":
        ms = []
        for i in range(16 if mur else 11):
            x, z = R_.uniform(-0.15, 0.15), R_.uniform(-0.15, 0.15); h = (0.52 if mur else 0.30) * R_.uniform(0.9, 1.1); c = H("#DDB45A") if mur else G3; ms.append(Tu([(x, 0, z), (x * 1.05, h * 0.6, z * 1.05), (x * 1.25, h, z * 1.25)], 0.006, 0, c, 4, n=5))
            if mur: ms += [Sp(0.012, 0.040, 0.012, x * 1.28, h + 0.028, z * 1.28, 0, H("#EBC766"), 6, 5)]
        return terre + ms
    if kind == "salade": return terre + (put(salade(), 0, 0.02, 0, 1.25) if mur else put(touffe(8, 0.02, 0.11, w=0.05, up=(30, 65), c1=H("#8CCB5E"), c2=H("#C9E88A")), 0, 0.02, 0))


# --------------------------------------------------------------------------- outils : la main tient l'origine, le manche monte vers +Y
def manche(h0, h1, r=0.016, c=WOOD):
    return [Tu([(0, h0, 0), (0, h1, 0)], r, 0, c, 8, n=2), Sp(r * 1.35, r * 1.2, r * 1.35, 0, h0, 0, 0, H("#E98B77"), 8, 6)]


def hache():
    return manche(-0.10, 0.36) + [Ex([(-0.018, -0.045), (0.05, -0.040), (0.115, -0.080), (0.125, 0.0), (0.115, 0.080), (0.05, 0.040), (-0.018, 0.045)], 0.030, 0, 0.30, 0, 0, H("#C9C6D6"), 0.008), Ex([(0.105, -0.075), (0.128, -0.070), (0.137, 0.0), (0.128, 0.070), (0.105, 0.075)], 0.020, 0, 0.30, 0, 0, H("#EEF1FA"), 0.006), B(0.05, 0.10, 0.045, 0, 0.25, 0, 0, H("#E98B77"), r=0.010)]


def pioche():
    return manche(-0.10, 0.38) + [Tu([(-0.17, 0.30, 0), (-0.08, 0.36, 0), (0.0, 0.375, 0), (0.08, 0.36, 0), (0.17, 0.30, 0)], [0.008, 0.024, 0.028, 0.024, 0.008], 0, H("#A9A6BC"), 8, n=15), B(0.06, 0.07, 0.05, 0, 0.34, 0, 0, H("#6E86D6"), r=0.012)]


def marteau():
    return manche(-0.08, 0.24) + [Cy(0.036, 0.036, 0.13, 0, 0, 0, 0, H("#C9C6D6"), 12, M=T(-0.065, 0.24, 0) @ Rz(-90)), Cy(0.040, 0.040, 0.030, 0, 0, 0, 0, H("#E98B77"), 12, M=T(0.040, 0.24, 0) @ Rz(-90))]


def pelle():
    m = Ex([(-0.055, 0), (0.055, 0), (0.062, 0.07), (0.045, 0.125), (0, 0.155), (-0.045, 0.125), (-0.062, 0.07)], 0.016, 0, 0, 0, 0, H("#C9C6D6"), 0.006, M=Rz(180)); m.v[:, 2] += 0.022 * (1 - (m.v[:, 0] / 0.062) ** 2) - 0.01; m.recompute_normals()
    return [Tu([(0, -0.34, 0), (0, 0.20, 0)], 0.015, 0, WOOD, 8, n=2), Tu([(-0.05, 0.215, 0), (0.05, 0.215, 0)], 0.015, 0, H("#6CC9AD"), 8, n=2), m.translate(0, -0.32, 0), B(0.045, 0.05, 0.035, 0, -0.35, 0, 0, H("#6CC9AD"), r=0.010)]


def arrosoir():
    return [La([(0, 0), (0.085, 0), (0.095, 0.02), (0.085, 0.145), (0.070, 0.155), (0.064, 0.140), (0, 0.120)], 0, -0.21, 0, 0, H("#6CC9AD"), 18), Tu([(0.080, -0.175, 0), (0.150, -0.120, 0), (0.205, -0.045, 0)], [0.020, 0.013], 0, H("#6CC9AD"), 8, n=9), La([(0.012, 0), (0.036, 0.030), (0, 0.036)], 0.200, -0.050, 0, 0, H("#FFD166"), 12, M=Rz(-48)), Tu([(-0.075, -0.080, 0), (-0.06, 0.0, 0), (0.0, 0.020, 0), (0.055, -0.060, 0)], 0.012, 0, H("#5BB59B"), 7, n=13), La([(0, 0), (0.063, 0), (0, 0.003)], 0, -0.085, 0, 0, H("#8FD6EA"), 14), St(0.035, 0, -0.13, 0.092, 0, GOLD, 0.010)]


def canne():
    return [Tu([(0, -0.14, 0), (0, 0.10, 0)], 0.018, 0, H("#C79A6B"), 8, n=2), Tu([(0, 0.10, 0), (0, 0.62, 0.05), (0, 1.12, 0.22)], [0.012, 0.004], 0, H("#E98B77"), 7, n=12), Cy(0.030, 0.030, 0.030, 0.028, 0.02, 0.0, 0, H("#6E86D6"), 12, M=Rz(-90)), Tu([(0.060, 0.02, 0), (0.060, 0.045, 0.02)], 0.006, 0, GOLD, 5, n=2)] + [Tu([(np.cos(a) * 0.012, y, z + 0.012 + np.sin(a) * 0.012) for a in np.linspace(0, 2 * PI, 9)], 0.0035, 0, GOLD, 4, caps=False) for y, z in ((0.40, 0.022), (0.75, 0.085), (1.10, 0.210))]


def filet():
    ms = manche(-0.12, 0.44, 0.014) + [Tu([(np.cos(a) * 0.135, 0.575 + np.sin(a) * 0.135, 0) for a in np.linspace(0, 2 * PI, 25)], 0.010, 0, H("#6CC9AD"), 7, caps=False)]
    c = H("#F3F7FF")
    for i in range(12): a = i * PI / 6; ms.append(Tu([(np.cos(a) * 0.132, 0.575 + np.sin(a) * 0.132, 0), (np.cos(a) * 0.085, 0.565 + np.sin(a) * 0.085, -0.11), (0.0, 0.530, -0.20)], 0.0045, 0, c, 4, n=7))
    return ms + [Tu([(np.cos(a) * r, y + np.sin(a) * r, z) for a in np.linspace(0, 2 * PI, 17)], 0.004, 0, c, 4, caps=False) for r, y, z in ((0.112, 0.572, -0.055), (0.080, 0.564, -0.115), (0.040, 0.548, -0.165))]


BOUCHON = lambda: [Sp(0.032, 0.030, 0.032, 0, 0.0, 0, 0, H("#FF6F5E"), 12, 8), La([(0.032, 0), (0.030, -0.018), (0, -0.030)], 0, 0.0, 0, 0, WHITE, 12), Tu([(0, 0.028, 0), (0, 0.065, 0)], 0.005, 0, H("#FFD166"), 5, n=2)]

OBJETS = {
    "bois": bois, "fibre": fibre, "argile": argile, "minerai": minerai, "cristal": cristal, "flocon": flocon,
    "poire": poire, "orange": orange, "peche": peche, "citron": citron, "cerise": cerise,
    "tomate": tomate, "carotte": carotte, "pomme_de_terre": pomme_de_terre, "fraise": fraise, "courge": courge, "mais": mais, "ble": ble, "salade": salade,
    "engrais": engrais, "bouteille": bouteille, "cadeau": cadeau, "carnet_style": carnet, "bourse": bourse, "songe": songe, "perle_reve": perle_reve,
    "tarte_pomme": tarte_pomme, "soupe_courge": soupe_courge, "salade_composee": salade_composee, "pain": pain, "confiture": confiture, "gratin": gratin, "crepes": crepes,
    "jus_orange": lambda: jus("#FFB04A", "#FF9E3F"), "limonade": lambda: jus("#FFF0A0", "#FFE05A"), "chocolat_chaud": chocolat_chaud, "poisson_grille": poisson_grille,
    "gateau_etoile": gateau_etoile, "glace": glace, "the_fleurs": the_fleurs, "brochette": brochette, "compote": compote,
}
CROPS = {"tomate": tomate, "carotte": carotte, "pomme_de_terre": pomme_de_terre, "fraise": fraise, "courge": courge, "mais": mais, "ble": ble, "salade": salade}
ARBRES = ("pommier", "cerisier", "sapin", "palmier", "poirier", "oranger", "pecher", "citronnier")
OUTILS = {"hache": hache, "pioche": pioche, "marteau": marteau, "pelle": pelle, "arrosoir": arrosoir, "canne": canne, "filet": filet, "bouchon": BOUCHON}


def finish(ms, **k):
    """Rien n'est teintable ici : toutes les couleurs sont deja peintes."""
    m = _finish(ms, **k); m.uv2[:, 0] = 0; return m


def main():
    out = {k: finish(f()) for k, f in OBJETS.items()}
    small = {"tomate": 0.62, "carotte": 0.55, "pomme_de_terre": 0.60, "fraise": 0.72, "courge": 0.55, "mais": 0.55, "ble": 0.52, "salade": 0.55}
    for k, f in CROPS.items(): out["graine_" + k] = finish(sachet(f, small[k]))
    for k in ARBRES: out["pousse_" + k] = finish(pousse(k))
    print(save_static(os.path.join(ROOT, "assets/models/collection.glb"), out))
    LEGER[0] = True; champ = {"semis": finish(semis())}
    for k in CROPS: champ[k + "_jeune"] = finish(plant(k, False)); champ[k + "_mur"] = finish(plant(k, True))
    LEGER[0] = False; print(save_static(os.path.join(ROOT, "assets/models/cultures.glb"), champ))
    print(save_static(os.path.join(ROOT, "assets/models/outils.glb"), {k: finish(f(), wall=True) for k, f in OUTILS.items()}))


if __name__ == "__main__":
    main()
