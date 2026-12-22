"""Pieces rondes de quatre tailles, portes, fenetres, escaliers et amenagement des lieux publics.

Sorties : assets/models/pieces.glb (murs et sols), assets/models/props.glb (amenagement), data/props.json (dimensions).
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import meubles as mb  # noqa: E402
from meubles import *  # noqa: E402,F403
from meubles import B, Cy, Sp, Tu, Ex, St, La, leaf, foliage, blossom, finish, pot, round_poly, arch_poly, cloud_poly, measure, CREAM, GOLD, METAL, LEAF, PI, R_  # noqa: E402
import collection as co  # noqa: E402

H = hexc
TAILLES = {"S": (2.75, 2.53, 2.70, (62, 118, 180, 242, 298)), "M": (3.50, 3.05, 2.80, (58, 98, 140, 180, 220, 262, 302)), "L": (4.60, 3.80, 3.10, (56, 86, 118, 150, 180, 210, 242, 274, 304)), "XL": (6.40, 4.90, 3.60, (54, 78, 102, 128, 154, 180, 206, 232, 258, 282, 306))}
OUV = 42                                 # l'avant est ouvert pour la camera, de -42 a +42 degres


def piece(rx, rz, h, poutres):
    ms = []; n = 24 + int(rx * 3); a = np.linspace(np.radians(OUV), np.radians(360 - OUV), n * 2 + 1); V, U = [], []; R = (rx + rz) / 2 * 1.04; ys = (0.0, 0.42, 0.44, 1.6, h)
    for y in ys:
        for q in a: V.append((np.sin(q) * rx, y, np.cos(q) * rz)); U.append((q * R, y * (2.7 / h) if y > 0.5 else y))
    w = Mesh(V, grid_faces(len(ys), len(a)), uv=U); w.smooth_normals_by_position()
    if np.mean(np.sum(w.n[:, [0, 2]] * w.v[:, [0, 2]], 1)) > 0: w.f = w.f[:, ::-1]; w.n = -w.n
    w.mat = "mur"; w.uv2 = np.zeros((len(w.v), 2), F32); w.color(WHITE); ms.append(w); av = rz * 0.77
    fl = disc(1.0, 56, 0, color=WHITE); fl.v[:, 0] *= rx; fl.v[:, 2] *= rz; fl.v[fl.v[:, 2] > av, 2] = av; fl.uv = fl.v[:, [0, 2]].copy(); fl.mat = "plancher"; fl.uv2 = np.zeros((len(fl.v), 2), F32); ms.append(fl); ob = []
    ob.append(z2(sweep([(np.sin(q) * (rx - 0.03), 0.075, np.cos(q) * (rz - 0.03)) for q in a], 1.0, 4, color=WOOD, section=[(-0.035, -0.08), (0.035, -0.08), (0.035, 0.08), (-0.035, 0.08)])))
    ob.append(z2(sweep([(np.sin(q) * (rx - 0.02), h - 0.04, np.cos(q) * (rz - 0.02)) for q in a], 0.085, 6, color=WOOD)))
    for d in poutres: q = np.radians(d); x, z = np.sin(q) * (rx - 0.04), np.cos(q) * (rz - 0.04); b = rbox(0.15, h, 0.11, 0.03, 1, color=WOOD); b.transform(T(x, h / 2, z) @ Ry(np.degrees(np.arctan2(x / rx ** 2, z / rz ** 2)))); ob.append(z2(b))
    xe = rx * np.sqrt(max(0, 1 - (av / rz) ** 2)); ob.append(z2(rbox(2 * xe + 0.12, 0.10, 0.12, 0.03, 1, color=WOOD, center=(0, -0.05, av + 0.03)))); by = {}
    for m in ms + ob: by.setdefault(m.mat, []).append(m)
    return [merge(v, k) for k, v in by.items()]


# --------------------------------------------------------------------------- ouvertures (fond a z = 0, face vers +Z)
def porte_int():
    ms = [Ex(arch_poly(1.02, 1.90), 0.10, 0, 0, 0.02, 0, WOOD, bevel=0.02), Ex(arch_poly(0.86, 1.80), 0.06, 0, 0, 0.075, 1, bevel=0.012)]
    ms += [B(0.02, 1.32, 0.02, x, 0.05, 0.110, 0, H("#8A6248"), r=0.006) for x in (-0.24, 0.0, 0.24)] + [Sp(0.045, 0.045, 0.045, 0.31, 0.88, 0.135, 0, GOLD), St(0.12, 0, 1.46, 0.108, 0, GOLD, 0.02), B(0.94, 0.02, 0.46, 0, 0, 0.34, 3, r=0.008)]; return ms


def escalier(haut):
    ms = []
    if haut:
        for i in range(9): ms.append(B(0.96, 0.08, 0.30, 0, 0.20 + i * 0.24, 0.62 - i * 0.055, 2, r=0.015))
        for s in (-1, 1): ms += [Tu([(s * 0.52, 0, 0.80), (s * 0.52, 2.45, 0.14)], 0.045, 0, WOOD, 7, n=2), Tu([(s * 0.52, 0.72, 0.86), (s * 0.52, 2.7, 0.30)], 0.030, 3, 7, n=2) if False else Tu([(s * 0.52, 0.75, 0.80), (s * 0.52, 2.60, 0.30)], 0.030, 0, WOOD_L, 7, n=2)]
        return ms + [Ex(round_poly(0.40, 0.40), 0.03, 0, 2.52, 0.03, 0, H("#3A2E4E"), 0.01), St(0.10, 0.10, 2.58, 0.05, 0, GOLD, 0.02, glow=0.8), St(0.06, -0.12, 2.46, 0.05, 0, GOLD, 0.02, glow=0.8)]
    ms = [B(1.16, 0.06, 1.10, 0, 0.0, 0.62, 0, WOOD, r=0.02), B(0.96, 0.02, 0.90, 0, 0.055, 0.62, 0, H("#2E2438"), r=0.004)] + [B(0.90, 0.03, 0.20, 0, 0.065 - 0.004 * i, 1.0 - i * 0.22, 2, r=0.01) for i in range(4)]
    return ms + [Tu([(s * 0.54, 0.05, 0.12), (s * 0.54, 0.80, 0.12), (s * 0.54, 0.80, 1.12), (s * 0.54, 0.05, 1.12)], 0.030, 0, WOOD_L, 7, n=None) for s in (-1, 1)] + [Ex(arch_poly(1.02, 1.30), 0.06, 0, 0, 0.02, 1, bevel=0.012), St(0.12, 0, 0.92, 0.055, 0, GOLD, 0.02)]


def fenetre(kind):
    from maison import round_window
    if kind == 0:
        ms = round_window(T(0, 0, 0.02), 0.40, False)
        for s in (-1, 1): V = [(s * (0.44 + 0.16 * u + 0.02 * np.sin(v * 9)), 0.52 - 1.05 * v, 0.07 + 0.03 * np.sin(u * 14)) for v in np.linspace(0, 1, 6) for u in np.linspace(0, 1, 7)]; m = Mesh(V, grid_faces(6, 7)); m.recompute_normals(); m2 = m.copy(); m2.f = m2.f[:, ::-1]; m2.n = -m2.n; ms += [z2(k.color(WHITE), 1) for k in (m, m2)]
        return ms + [Tu([(-0.72, 0.53, 0.07), (0.72, 0.53, 0.07)], 0.020, 0, WOOD, n=2)]
    w, h = (0.95, 1.15) if kind == 1 else (1.70, 1.25); ms = [Ex(arch_poly(w, h), 0.09, 0, -h / 2, 0.02, 0, WOOD_L, bevel=0.02), Ex(arch_poly(w - 0.16, h - 0.16), 0.05, 0, -h / 2 + 0.08, 0.055, 0, H("#9ED8EE"), bevel=0.0, glow=1.0), B(0.035, h - 0.20, 0.03, 0, -h / 2 + 0.09, 0.085, 0, WOOD_L, r=0.008), B(w - 0.16, 0.035, 0.03, 0, -0.10, 0.085, 0, WOOD_L, r=0.008), B(w + 0.20, 0.06, 0.24, 0, -h / 2 - 0.04, 0.11, 0, WOOD, r=0.02)]
    if kind == 2: ms += [B(0.035, h - 0.32, 0.03, x, -h / 2 + 0.09, 0.085, 0, WOOD_L, r=0.008) for x in (-0.42, 0.42)]
    for s in (-1, 1): V = [(s * (w / 2 + 0.02 + 0.24 * u - 0.10 * np.sin(v * PI) * (1 - u)), h / 2 + 0.10 - (h + 0.28) * v, 0.09 + 0.03 * np.sin(u * 16)) for v in np.linspace(0, 1, 7) for u in np.linspace(0, 1, 8)]; m = Mesh(V, grid_faces(7, 8)); m.recompute_normals(); m2 = m.copy(); m2.f = m2.f[:, ::-1]; m2.n = -m2.n; ms += [z2(k.color(WHITE), 1) for k in (m, m2)]
    return ms + [Tu([(-w / 2 - 0.36, h / 2 + 0.13, 0.09), (w / 2 + 0.36, h / 2 + 0.13, 0.09)], 0.024, 0, WOOD, n=2)] + [Sp(0.045, 0.045, 0.045, s * (w / 2 + 0.38), h / 2 + 0.13, 0.09, 0, GOLD, 8, 6) for s in (-1, 1)]


# --------------------------------------------------------------------------- amenagements
def comptoir(w=2.2, caisse=True):
    n = max(3, int(w / 0.55)); ms = [B(w, 0.80, 0.56, 0, 0, 0, 2, r=0.03, seg=2), B(w + 0.12, 0.055, 0.68, 0, 0.80, 0, 3, r=0.02, seg=2), B(w + 0.04, 0.08, 0.60, 0, 0, 0, 0, WOOD_D, r=0.015)] + [B(w / n - 0.08, 0.52, 0.02, -w / 2 + (i + 0.5) * w / n, 0.16, 0.285, 1, r=0.012) for i in range(n)]
    if caisse: x = w * 0.28; ms += [B(0.34, 0.14, 0.32, x, 0.855, 0, 1, r=0.03, seg=2), B(0.30, 0.16, 0.06, x, 0.98, -0.08, 1, r=0.02, seg=2), B(0.24, 0.09, 0.02, x, 1.02, -0.045, 0, H("#BFE6D0"), r=0.006, glow=0.5)] + [Cy(0.018, 0.018, 0.014, x - 0.09 + 0.06 * (k % 4), 0.99, 0.04 + 0.05 * (k // 4), 3, seg=8) for k in range(8)]
    return ms


def podium(): return [La([(0, 0), (0.62, 0), (0.62, 0.10), (0.56, 0.13), (0.54, 0.17), (0, 0.17)], 0, 0, 0, 2, seg=26), La([(0.545, 0), (0.565, 0.012), (0.545, 0.024)], 0, 0.12, 0, 3, seg=26), La([(0, 0), (0.50, 0), (0, 0.004)], 0, 0.171, 0, 1, seg=24)]


def presentoir(seed=1, w=1.3, h=1.5):
    r = np.random.default_rng(seed); ms = [B(w, 0.05, 0.40, 0, y, 0, 2, r=0.012) for y in (0.04, 0.50, 0.96, h - 0.05)] + [B(0.05, h, 0.42, s * w / 2, 0, 0, 2, r=0.012) for s in (-1, 1)] + [B(w - 0.04, h - 0.08, 0.02, 0, 0.04, -0.20, 1, r=0.004)]; cs = ("#E98B77", "#6E86D6", "#7FB9A2", "#F2C46B", "#B79CEB", "#F3A6B8", "#FFF1D6")
    for y in (0.09, 0.55, 1.01):
        x = -w / 2 + 0.10
        while x < w / 2 - 0.16:
            t = int(r.integers(4)); c = H(cs[int(r.integers(7))]); s = r.uniform(0.13, 0.19)
            if t == 0: ms.append(B(s, s * 1.1, s, x + s / 2, y, 0, 0, c, r=0.012))
            elif t == 1: ms += [Cy(s * 0.42, s * 0.42, s * 1.5, x + s / 2, y, 0, 0, c, 11), Cy(s * 0.30, s * 0.30, 0.03, x + s / 2, y + s * 1.5, 0, 0, WOOD, 10)]
            elif t == 2: ms += [Sp(s * 0.5, s * 0.5, s * 0.5, x + s / 2, y + s * 0.5, 0, 0, c, 10, 7)]
            else: ms += [B(s * 1.2, 0.045, s, x + s * 0.6, y + k * 0.047, 0, 0, H(cs[int(r.integers(7))]), r=0.006, M=Ry(r.uniform(-8, 8))) for k in range(3)]
            x += s * 1.35 + 0.03
    return ms


def bac_legumes():
    ms = [B(1.5, 0.46, 0.60, 0, 0, 0, 2, r=0.02, seg=2)]
    for i, (fn, s, n) in enumerate(((co.tomate, 0.62, 8), (co.carotte, 0.55, 6), (co.salade, 0.75, 4))):
        x = -0.49 + i * 0.49; ms += [B(0.45, 0.13, 0.56, x, 0.47, 0.02, 0, WOOD_L, r=0.012, M=None), B(0.41, 0.02, 0.52, x, 0.585, 0.02, 0, WOOD_D, r=0.004)]
        for k in range(n):
            co.LEGER[0] = True; g = fn(); co.LEGER[0] = False; nx = 2; px = x - 0.10 + 0.20 * (k % nx); pz = -0.16 + 0.13 * (k // nx)
            for m in g: m.uv2[:, 0] = 0; m.transform(T(px, 0.60, pz) @ (Rx(70) @ S(s) if fn is co.carotte else S(s))); ms.append(m)
    return ms


def seaux():
    ms = [B(1.5, 0.22, 0.34, 0, 0, -0.18, 2, r=0.02), B(1.5, 0.08, 0.36, 0, 0, 0.18, 2, r=0.02)]; cs = ("#FF8FA6", "#FFD35C", "#C9A2F5", "#FFFFFF", "#8CC4F4", "#FF9E7A")
    for i in range(6): x = -0.50 + (i % 3) * 0.50; back = i < 3; y, z = (0.22, -0.18) if back else (0.08, 0.18); ms.append(La([(0, 0), (0.09, 0), (0.12, 0.20), (0.125, 0.21), (0.11, 0.20), (0, 0.18)], x, y, z, 3 if i % 2 else 1, seg=14)); ms += foliage(x, y + 0.17, z, 0.16, 6, up=70); ms += [f for k in range(4) for f in blossom(x + 0.075 * np.cos(k * 1.6), y + 0.36 + 0.02 * (k % 2), z + 0.075 * np.sin(k * 1.6), 0.062, H(cs[i]), Rx(16))]
    return ms


def etal_poissons():
    ms = [B(1.9, 0.55, 0.70, 0, 0, 0, 2, r=0.03, seg=2), B(1.96, 0.05, 0.78, 0, 0.55, 0, 3, r=0.015), B(1.80, 0.09, 0.66, 0, 0.60, 0.02, 0, H("#DDF0FA"), r=0.02)] + [Sp(0.05, 0.03, 0.05, R_.uniform(-0.85, 0.85), 0.69, R_.uniform(-0.26, 0.30), 0, H("#F3FBFF"), 6, 4) for _ in range(34)]
    for i, c in enumerate(("#8CC4F4", "#FF9E7A", "#B9C6D6", "#FFD166", "#8DCFB0")): x = -0.70 + i * 0.35; ms += [Sp(0.055, 0.035, 0.145, x, 0.715, 0.02, 0, H(c), 11, 7), Ex([(0, 0), (0.075, -0.075), (-0.075, -0.075)], 0.012, x, 0.715, -0.11, 0, H(c) * 0.9, 0, M=Rx(90) @ Rz(180)), Sp(0.010, 0.010, 0.010, x + 0.035, 0.745, 0.12, 0, H("#3A3550"), 5, 4)]
    return ms


def rack_cannes():
    ms = [B(1.2, 0.10, 0.36, 0, 0, 0, 2, r=0.02), B(0.06, 1.2, 0.06, -0.55, 0, -0.10, 2, r=0.015), B(0.06, 1.2, 0.06, 0.55, 0, -0.10, 2, r=0.015), B(1.2, 0.07, 0.09, 0, 1.02, -0.10, 2, r=0.015)]
    return ms + [Tu([(x, 0.10, 0.06), (x + 0.02, 1.0, -0.06), (x + 0.04, 1.75, -0.12)], [0.018, 0.005], 0, H(c), 6, n=8) for x, c in zip(np.linspace(-0.42, 0.42, 6), ("#E98B77", "#6E86D6", "#7FB9A2", "#F2C46B", "#B79CEB", "#8A6248"))] + [Cy(0.030, 0.030, 0.03, 0, 0, 0, 0, GOLD, 10, M=T(x + 0.03, 0.34, 0.05) @ Rz(-90)) for x in np.linspace(-0.42, 0.42, 6)]


def mur_outils():
    ms = [B(1.7, 1.1, 0.05, 0, 0, 0.02, 2, r=0.02)]
    for x, y, fn, s, r in ((-0.62, 0.42, co.hache, 0.95, 0), (-0.22, 0.44, co.marteau, 1.1, 0), (0.14, 0.40, co.pioche, 0.95, 0)):
        for m in fn(): m.uv2[:, 0] = 0; m.transform(T(x, y, 0.09) @ S(s)); ms.append(m)
    ms += [Ex([(0, 0), (0.46, 0.05), (0.46, 0.16), (0.0, 0.13)], 0.012, 0.34, 0.62, 0.07, 0, H("#C9C6D6"), 0), B(0.12, 0.15, 0.035, 0.32, 0.60, 0.07, 0, WOOD, r=0.02)] + [Tu([(0.42 + k * 0.10, 0.45, 0.07), (0.42 + k * 0.10, 0.22 - 0.02 * k, 0.07)], 0.014, 0, H(c), 6, n=2) for k, c in enumerate(("#E98B77", "#6CC9AD", "#FFD166", "#8F7EE6"))]
    return ms


def vitrine_papillons():
    ms = [B(1.5, 0.62, 0.70, 0, 0, 0, 2, r=0.02, seg=2), B(1.44, 0.10, 0.64, 0, 0.62, 0, 0, H("#F6EFE2"), r=0.01), B(1.54, 0.05, 0.05, 0, 0.72, -0.34, 3, r=0.01), B(1.54, 0.05, 0.05, 0, 0.72, 0.34, 3, r=0.01), B(0.05, 0.05, 0.74, -0.76, 0.72, 0, 3, r=0.01), B(0.05, 0.05, 0.74, 0.76, 0.72, 0, 3, r=0.01)]; return ms


def grand_aquarium():
    """Le decor seulement : les poissons du joueur nagent dedans."""
    w, h, d = 3.4, 1.9, 0.9; ms = [B(w + 0.16, 0.42, d + 0.14, 0, 0, 0, 2, r=0.04, seg=2), B(w + 0.16, 0.16, d + 0.14, 0, 0.42 + h, 0, 2, r=0.04, seg=2), B(w, 0.10, d, 0, 0.42, 0, 0, H("#F1DBAB"), r=0.02), B(w, h, 0.03, 0, 0.42, -d / 2 + 0.02, 0, H("#4FA6CF"), r=0.0, glow=0.55)] + [B(0.10, h, 0.10, s * w / 2, 0.42, z, 2, r=0.02) for s in (-1, 1) for z in (-d / 2, d / 2)]
    for x, s in ((-1.25, 1.0), (1.05, 1.2), (0.1, 0.7)): ms += [Sp(0.22 * s, 0.13 * s, 0.17, x, 0.55, -0.15, 0, H("#9D96AA"), 9, 6), Sp(0.15 * s, 0.17 * s, 0.13, x + 0.14, 0.58, -0.10, 0, H("#B4AEC0"), 9, 6)]
    for x in (-1.5, -1.42, -0.55, -0.45, 0.62, 0.70, 1.48): hh = R_.uniform(0.6, 1.3); ms.append(Tu([(x, 0.50, -0.05), (x + 0.07, 0.50 + hh * 0.5, 0.02), (x - 0.03, 0.50 + hh, -0.04)], [0.030, 0.008], 0, H("#5FB987") * R_.uniform(0.85, 1.1), 5, n=9))
    for x, c in ((-0.95, "#F79AB5"), (0.40, "#FF9E7A"), (1.32, "#B98CF2")): ms += [Tu([(x, 0.50, -0.10), (x + np.cos(a) * 0.10, 0.70, -0.10 + np.sin(a) * 0.05), (x + np.cos(a) * 0.17, 0.88 + 0.05 * (k % 2), -0.10 + np.sin(a) * 0.09)], 0.028, 0, H(c), 6, n=6) for k, a in enumerate(np.linspace(0, 2 * PI, 6)[:-1])]
    return ms


def socle(): return [B(0.86, 0.52, 0.86, 0, 0, 0, 2, r=0.03, seg=2), B(0.96, 0.08, 0.96, 0, 0, 0, 2, r=0.03), B(0.94, 0.06, 0.94, 0, 0.50, 0, 3, r=0.02), B(0.36, 0.12, 0.02, 0, 0.26, 0.435, 0, GOLD, r=0.006)]


def baleine():
    """Le grand squelette du musee : une baleine des nuages, qui sourit encore."""
    c = H("#F3E9D6"); ms = [Tu([(-1.9, 0.0, 0), (-0.8, 0.25, 0), (0.6, 0.30, 0), (1.9, 0.05, 0), (2.7, 0.35, 0)], [0.10, 0.13, 0.13, 0.09, 0.04], 0, c, 8, n=26)] + [Sp(0.11, 0.09, 0.11, x, 0.02 + 0.30 * np.cos((x - 0.1) / 2.9), 0, 0, c, 8, 6) for x in np.linspace(-1.2, 2.4, 15)]
    for i, x in enumerate(np.linspace(-0.9, 1.3, 9)): k = np.sin((i + 1.2) / 10.4 * PI); ms += [Tu([(x, 0.22, 0), (x - 0.05, 0.02, s * 0.60 * k), (x - 0.10, -0.55 * k, s * 0.52 * k), (x - 0.08, -0.85 * k, s * 0.12)], [0.045, 0.020], 0, c, 6, n=10) for s in (-1, 1)]
    ms += [Sp(0.62, 0.30, 0.46, -2.15, 0.05, 0, 0, c, 16, 10), Tu([(-2.75, -0.10, 0.0), (-2.45, -0.34, 0.42), (-1.75, -0.30, 0.40)], 0.055, 0, c, 7, n=10), Tu([(-2.75, -0.10, 0.0), (-2.45, -0.34, -0.42), (-1.75, -0.30, -0.40)], 0.055, 0, c, 7, n=10)] + [Sp(0.09, 0.10, 0.05, -2.32, 0.10, s * 0.40, 0, H("#4A3F6B"), 9, 6) for s in (-1, 1)]
    ms += [Tu([(-1.0, 0.0, s * 0.35), (-0.8, -0.35, s * 1.0), (-0.35, -0.42, s * 1.5)], [0.055, 0.02], 0, c, 6, n=8) for s in (-1, 1)] + [Tu([(2.65, 0.35, 0), (3.0, 0.48, s * 0.35), (3.25, 0.42, s * 0.65)], [0.05, 0.015], 0, c, 6, n=8) for s in (-1, 1)] + [Tu([(x, 0.35, 0), (x, 2.2, 0)], 0.010, 0, H("#8E8AA0"), 4, n=2) for x in (-1.5, 1.6)]
    return ms


def cordon(): return [m for s in (-1, 1) for m in (La([(0, 0), (0.13, 0), (0.12, 0.03), (0.025, 0.06), (0.022, 0.78), (0, 0.78)], s * 0.62, 0, 0, 0, GOLD, 14), Sp(0.045, 0.045, 0.045, s * 0.62, 0.82, 0, 0, GOLD, 9, 6))] + [Tu([(-0.62, 0.72, 0), (0, 0.52, 0), (0.62, 0.72, 0)], 0.028, 1, seg=7, n=13)]


def fourneau():
    ms = [B(1.7, 0.80, 0.70, 0, 0, 0, 2, r=0.04, seg=2), B(1.74, 0.05, 0.74, 0, 0.80, 0, 0, H("#4A4A5E"), r=0.015), B(1.74, 0.62, 0.05, 0, 0.85, -0.34, 2, r=0.02), B(1.60, 0.05, 0.26, 0, 1.42, -0.24, 3, r=0.015)] + [B(0.44, 0.36, 0.02, x, 0.16, 0.355, 0, H("#3E3A52"), r=0.03, seg=2) for x in (-0.5, 0.5)] + [B(0.36, 0.22, 0.012, x, 0.24, 0.366, 0, H("#FFB25F"), r=0.02, glow=0.9) for x in (-0.5, 0.5)] + [Cy(0.028, 0.022, 0.03, -0.70 + i * 0.20, 0.70, 0.355, 3, seg=10, M=Rx(90)) for i in range(8)]
    ms += [La([(0, 0), (0.14, 0), (0.15, 0.20), (0.14, 0.21), (0, 0.19)], -0.5, 0.86, 0.05, 1, seg=18), La([(0.15, 0), (0.08, 0.05), (0.02, 0.06), (0.025, 0.09), (0, 0.095)], -0.5, 1.07, 0.05, 1, seg=18), La([(0, 0), (0.13, 0), (0.16, 0.05), (0.15, 0.05), (0, 0.02)], 0.10, 0.86, 0.02, 0, H("#5B5870"), 18), Tu([(0.25, 0.90, 0.05), (0.52, 0.93, 0.16)], 0.016, 0, WOOD_D, 6, n=2), La([(0, 0), (0.115, 0), (0.12, 0.30), (0, 0.30)], 0.55, 0.86, -0.02, 3, seg=16)]
    return ms + [Cy(0.045, 0.05, 0.10, -0.6 + i * 0.22, 1.47, -0.22, (1, 3)[i % 2], seg=9) for i in range(6)]


def bar(): return comptoir(2.6, True) + [Cy(0.11, 0.10, 0.03, -0.9, 0.855, 0, 0, WHITE, 16), Sp(0.10, 0.075, 0.10, -0.9, 0.93, 0, 0, H("#E0A85A"), 12, 7), La([(0.16, 0), (0.15, 0.13), (0.05, 0.20), (0.02, 0.21), (0, 0.24)], -0.9, 0.87, 0, 0, H("#DDF2F8"), 18, glow=0.15), La([(0, 0), (0.10, 0), (0.11, 0.12), (0.05, 0.20), (0.055, 0.26), (0, 0.25)], -0.35, 0.855, -0.05, 3, seg=14)]


def tabouret_bar(): return [Cy(0.17, 0.15, 0.07, 0, 0.50, 0, 1, seg=18, b=0.03), Tu([(0, 0.02, 0), (0, 0.50, 0)], 0.028, 0, METAL, 8, n=2), Cy(0.16, 0.12, 0.03, 0, 0, 0, 0, METAL, 16), La([(0.115, 0), (0.13, 0.012), (0.115, 0.024)], 0, 0.20, 0, 0, GOLD, 16)]


def ardoise(): return [B(0.95, 0.72, 0.05, 0, 0, 0.02, 2, r=0.02), B(0.83, 0.60, 0.02, 0, 0.06, 0.045, 0, H("#3F5A55"), r=0.008)] + [B(w, 0.022, 0.006, x, y, 0.057, 0, H(c), r=0.003) for w, x, y, c in ((0.40, 0, 0.55, "#FFE9A8"), (0.44, -0.10, 0.44, "#F4F7F3"), (0.12, 0.28, 0.44, "#FFC2A8"), (0.38, -0.13, 0.35, "#F4F7F3"), (0.12, 0.28, 0.35, "#FFC2A8"), (0.42, -0.11, 0.26, "#F4F7F3"), (0.12, 0.28, 0.26, "#FFC2A8"))] + [St(0.045, -0.29, 0.57, 0.06, 0, H("#FFE9A8"), 0.006), St(0.045, 0.29, 0.57, 0.06, 0, H("#FFE9A8"), 0.006), La([(0, 0), (0.045, 0), (0.06, 0.07), (0, 0.06)], 0.28, 0.12, 0.058, 0, WHITE, 10, rz=0.15)]


def mannequin(kind=0):
    ms = [Cy(0.17, 0.13, 0.03, 0, 0, 0, 0, WOOD, 16), Tu([(0, 0.02, 0), (0, 0.42, 0)], 0.022, 0, WOOD, 7, n=2)]
    if kind == 0: ms += [La([(0.0, 0.0), (0.24, 0.0), (0.22, 0.10), (0.115, 0.36), (0.10, 0.42), (0.125, 0.56), (0.13, 0.62), (0.05, 0.68), (0, 0.69)], 0, 0.40, 0, 1, seg=18, rz=0.80), La([(0.108, 0), (0.125, 0.02), (0.108, 0.045)], 0, 0.79, 0, 3, seg=18, rz=0.82)]
    else: ms += [La([(0.0, 0.0), (0.125, 0.0), (0.15, 0.10), (0.135, 0.34), (0.15, 0.50), (0.14, 0.60), (0.05, 0.67), (0, 0.68)], 0, 0.42, 0, 1, seg=18, rz=0.78)] + [Tu([(s * 0.13, 1.0, 0), (s * 0.21, 0.86, 0.02), (s * 0.20, 0.72, 0.04)], [0.050, 0.042], 1, seg=8, n=7) for s in (-1, 1)] + [Sp(0.013, 0.013, 0.008, 0, 0.60 + 0.11 * i, 0.118, 3) for i in range(4)]
    return ms + [Sp(0.05, 0.06, 0.05, 0, 1.13, 0, 0, WOOD_L, 9, 6)]


def machine_coudre(): return [B(0.95, 0.045, 0.48, 0, 0.58, 0, 2, r=0.015)] + [Tu([(s * 0.40, 0, z), (s * 0.34, 0.58, z * 0.7)], 0.020, 0, METAL, 6, n=2) for s in (-1, 1) for z in (-0.18, 0.18)] + [B(0.40, 0.05, 0.18, 0.05, 0.625, 0, 1, r=0.02), B(0.07, 0.24, 0.12, 0.22, 0.65, 0, 1, r=0.03, seg=2), B(0.40, 0.09, 0.12, 0.05, 0.83, 0, 1, r=0.035, seg=2), Tu([(-0.12, 0.84, 0), (-0.12, 0.68, 0)], 0.010, 0, METAL, 5, n=2), Cy(0.065, 0.065, 0.03, 0, 0, 0, 3, seg=14, M=T(0.255, 0.86, 0) @ Rz(-90)), Cy(0.022, 0.022, 0.06, 0.10, 0.92, 0, 3, seg=8), B(0.40, 0.01, 0.26, -0.24, 0.655, 0.04, 3, r=0.003, M=Ry(8))]


def rouleaux(): return [B(1.3, 0.06, 0.36, 0, y, 0, 2, r=0.012) for y in (0.04, 0.52, 1.0)] + [B(0.05, 1.45, 0.38, s * 0.64, 0, 0, 2, r=0.012) for s in (-1, 1)] + [Tu([(-0.50 + 0.20 * i, y + 0.155, -0.17), (-0.50 + 0.20 * i, y + 0.155, 0.19)], 0.088, 0, H(("#F79AB5", "#8CC4F4", "#FFD166", "#6CC9AD", "#B98CF2", "#FF8D78")[(i + k * 2) % 6]), 12, n=2) for k, y in enumerate((0.08, 0.56, 1.04)) for i in range(6)]


def cabine():
    ms = [Tu([(np.cos(a) * 0.55, 1.95, np.sin(a) * 0.50) for a in np.linspace(0, 2 * PI, 25)], 0.028, 0, GOLD, 7, caps=False)] + [Tu([(s * 0.55, 0, 0), (s * 0.55, 1.95, 0)], 0.026, 0, GOLD, 7, n=2) for s in (-1, 1)]; V = []
    a = np.linspace(np.radians(-215), np.radians(35), 41)
    for y in (1.93, 1.2, 0.05): V += [(np.cos(q) * (0.55 + 0.03 * np.sin(q * 22)), y, np.sin(q) * (0.50 + 0.03 * np.sin(q * 22))) for q in a]
    m = Mesh(V, grid_faces(3, 41)); m.recompute_normals(); m.color(WHITE); b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; b.c[:, :3] *= 0.8; return ms + [z2(m, 1), z2(b, 1), Ex(arch_poly(0.44, 1.3), 0.02, 0, 0.30, -0.44, 0, H("#CDEAF4"), 0.004)]


def bureau_mairie(): return [B(1.8, 0.06, 0.78, 0, 0.56, 0, 2, r=0.02, seg=2), B(1.66, 0.54, 0.04, 0, 0.03, 0.30, 2, r=0.012), B(0.42, 0.54, 0.62, -0.64, 0.02, -0.02, 2, r=0.02), B(0.42, 0.54, 0.62, 0.64, 0.02, -0.02, 2, r=0.02), St(0.16, 0, 0.32, 0.325, 0, GOLD, 0.02), B(0.60, 0.008, 0.42, 0, 0.622, -0.04, 1, r=0.003), B(0.24, 0.05, 0.30, -0.60, 0.62, 0.0, 0, CREAM, r=0.004, M=None), B(0.22, 0.035, 0.28, -0.58, 0.67, 0.02, 3, r=0.006, M=None), Cy(0.045, 0.055, 0.05, 0.40, 0.62, 0.12, 0, H("#3A3550"), 12), Tu([(0.40, 0.66, 0.12), (0.52, 0.92, 0.06)], [0.006, 0.016], 0, WHITE, 5, n=5), Cy(0.09, 0.08, 0.02, 0.68, 0.62, -0.05, 0, GOLD, 14), Tu([(0.68, 0.64, -0.05), (0.68, 0.84, -0.05)], 0.012, 0, GOLD, 6, n=2), La([(0.12, 0), (0.07, 0.09), (0, 0.10)], 0.68, 0.82, -0.05, 3, seg=16, glow=0.8)]


def scene(): return [B(3.8, 0.30, 1.7, 0, 0, 0, 0, WOOD, r=0.04, seg=2)] + [B(0.36, 0.03, 1.68, -1.70 + i * 0.378, 0.30, 0, 0, WOOD_L * (0.92 + 0.08 * (i % 2)), r=0.006) for i in range(10)] + [Sp(0.07, 0.07, 0.05, x, 0.17, 0.87, 0, H("#FFE6A8"), 9, 6, glow=1.0) for x in np.linspace(-1.6, 1.6, 9)] + [B(0.60, 0.15, 0.34, 0, 0, 1.00, 0, WOOD_L, r=0.02)]


def rideau_scene():
    ms = [Tu([(-2.1, 2.62, 0), (2.1, 2.62, 0)], 0.045, 0, GOLD, 8, n=2)]
    for s in (-1, 1): V = [(s * (2.05 - u * (0.62 + 0.55 * (1 - v) ** 2)), 2.60 - 2.55 * v, 0.06 * np.sin(u * 26) + 0.05) for v in np.linspace(0, 1, 9) for u in np.linspace(0, 1, 22)]; m = Mesh(V, grid_faces(9, 22)); m.recompute_normals(); m.color(WHITE); b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; ms += [z2(m, 1), z2(b, 1)]
    for i in range(6): x0 = -2.05 + i * 0.683; V = [(x0 + 0.683 * u, 2.62 - (0.10 + 0.34 * np.sin(u * PI)) * v, 0.10 + 0.03 * np.sin(v * 9)) for v in np.linspace(0, 1, 6) for u in np.linspace(0, 1, 9)]; m = Mesh(V, grid_faces(6, 9)); m.recompute_normals(); m.color(WHITE); b = m.copy(); b.f = b.f[:, ::-1]; b.n = -b.n; ms += [z2(m, 3), z2(b, 3)]
    return ms


def borne_jeu(): return [B(0.62, 0.72, 0.58, 0, 0, 0, 1, r=0.04, seg=2), B(0.62, 0.85, 0.42, 0, 0.68, -0.08, 1, r=0.04, seg=2), B(0.50, 0.40, 0.03, 0, 0.86, 0.125, 0, H("#2F3A78"), r=0.02, glow=0.8), B(0.60, 0.05, 0.30, 0, 0.70, 0.20, 2, r=0.02, M=None), Tu([(-0.15, 0.74, 0.22), (-0.15, 0.83, 0.23)], 0.012, 0, METAL, 6, n=2), Sp(0.030, 0.030, 0.030, -0.15, 0.85, 0.23, 3), Cy(0.026, 0.026, 0.02, 0.08, 0.745, 0.20, 3, seg=10), Cy(0.026, 0.026, 0.02, 0.17, 0.745, 0.24, 3, seg=10), B(0.62, 0.16, 0.20, 0, 1.42, 0.05, 3, r=0.03, seg=2)] + [St(0.045, x, y, 0.145, 0, GOLD, 0.008, glow=1.0) for x, y in ((-0.12, 1.12), (0.10, 1.02), (0.02, 1.17))]


def tapis_course(): return [B(0.62, 0.12, 1.45, 0, 0, 0, 2, r=0.04, seg=2), B(0.48, 0.02, 1.38, 0, 0.115, 0, 0, H("#4A4A5E"), r=0.006), B(0.60, 0.22, 0.10, 0, 0.98, -0.62, 1, r=0.03, seg=2, M=Rx(-14)), B(0.36, 0.10, 0.02, 0, 1.06, -0.555, 0, H("#BFE6D0"), r=0.006, glow=0.6)] + [Tu([(s * 0.29, 0.08, -0.55), (s * 0.29, 1.0, -0.64), (s * 0.29, 0.90, -0.10)], 0.022, 0, METAL, 7, n=12) for s in (-1, 1)]


def cube(w, h, d, x, y, z, c):
    """Boite toute simple (un livre) : douze triangles, sans arrondi."""
    V, F_, N_ = [], [], []
    for ax_ in range(3):
        for s in (-1, 1):
            u, v = [(1, 2), (2, 0), (0, 1)][ax_]; q = np.zeros((4, 3)); q[:, ax_] = s; q[:, u] = [-1, 1, 1, -1]; q[:, v] = [-1, -1, 1, 1]; k = len(V); V += list(q * np.array([w, h, d]) / 2 + np.array([x, y + h / 2, z])); n = np.zeros(3); n[ax_] = s; N_ += [n] * 4; F_ += [[k, k + 1, k + 2], [k, k + 2, k + 3]] if s > 0 else [[k, k + 2, k + 1], [k, k + 3, k + 2]]
    m = Mesh(np.array(V, F32), np.array(F_, np.uint32)); m.n = np.array(N_, F32); m.color(c); return z2(m)


def rayonnage(seed=1):
    r = np.random.default_rng(seed); w, h = 2.0, 2.25; ms = [B(w, h, 0.36, 0, 0, 0, 2, r=0.02, seg=2), B(w + 0.10, 0.08, 0.44, 0, h - 0.02, 0, 3, r=0.02)]; cs = ("#E98B77", "#6E86D6", "#7FB9A2", "#F2C46B", "#B79CEB", "#F3A6B8", "#5E6E9E", "#C98A6A")
    for k in range(6):
        y = 0.08 + k * 0.355; ms.append(B(w - 0.12, 0.31, 0.02, 0, y, 0.172, 0, H("#5A4038"), r=0.004)); x = -w / 2 + 0.09
        while x < w / 2 - 0.16:
            if r.uniform() < 0.09: x += 0.10; continue
            n = int(r.integers(2, 5)); hh = r.uniform(0.20, 0.29); ww = r.uniform(0.038, 0.058) * n; col_ = H(cs[int(r.integers(8))]); ms += [cube(ww / n - 0.004, hh, 0.05, x + ww * (j + 0.5) / n, y, 0.185, col_ * r.uniform(0.94, 1.03)) for j in range(n)]; x += ww + 0.004
    return ms


def guichet(): return [B(1.7, 1.0, 0.50, 0, 0, 0, 2, r=0.03, seg=2), B(1.8, 0.06, 0.66, 0, 1.0, 0.04, 3, r=0.02), B(0.10, 1.15, 0.10, -0.80, 1.0, -0.12, 2, r=0.02), B(0.10, 1.15, 0.10, 0.80, 1.0, -0.12, 2, r=0.02), B(1.8, 0.34, 0.20, 0, 2.05, -0.12, 1, r=0.04, seg=2)] + [Tu([(x, 1.06, -0.12), (x, 2.05, -0.12)], 0.012, 0, GOLD, 5, n=2) for x in np.linspace(-0.68, 0.68, 8) if abs(x) > 0.25] + [St(0.10, x, 2.22, -0.01, 0, GOLD, 0.02) for x in (-0.55, 0, 0.55)] + [B(0.20, 0.05, 0.12, 0.45, 1.06, 0.15, 0, H("#FFF1D6"), r=0.006), B(0.20, 0.05, 0.12, 0.47, 1.11, 0.14, 0, H("#FFD1C4"), r=0.006, M=None)]


def horloge_gare(): return [Tu([(0, 0, 0), (0, 2.1, 0)], [0.07, 0.045], 2, seg=10, n=2), Cy(0.24, 0.18, 0.10, 0, 0, 0, 2, seg=16)] + [m for s in (0, 180) for m in co_incline([Ex(round_poly(0.30, 0.30, 26), 0.06, 0, 0, 0.05, 3, bevel=0.012), Ex(round_poly(0.25, 0.25, 26), 0.02, 0, 0, 0.085, 0, CREAM, 0.004, glow=0.5), Tu([(0, 0, 0.10), (0, 0.17, 0.10)], 0.012, 0, H("#4A3550"), 5, n=2), Tu([(0, 0, 0.10), (0.11, -0.05, 0.10)], 0.014, 0, H("#4A3550"), 5, n=2)], T(0, 2.28, 0) @ Ry(s))]


def co_incline(ms, M):
    [m.transform(M) for m in ms]; return ms


def valises(): return [B(0.62, 0.40, 0.24, 0, 0, 0, 1, r=0.05, seg=2), B(0.06, 0.41, 0.25, -0.18, 0, 0, 0, WOOD_D, r=0.008), B(0.06, 0.41, 0.25, 0.18, 0, 0, 0, WOOD_D, r=0.008), Tu([(-0.09, 0.40, 0), (-0.09, 0.46, 0), (0.09, 0.46, 0), (0.09, 0.40, 0)], 0.014, 0, WOOD_D, 6, n=None), B(0.44, 0.28, 0.20, 0.05, 0.42, 0, 3, r=0.04, seg=2, M=Ry(8)), Sp(0.13, 0.15, 0.13, -0.50, 0.14, 0.05, 2)]


def banc_long(): return [B(1.9, 0.055, 0.42, 0, 0.245, 0, 2, r=0.018), B(1.9, 0.34, 0.045, 0, 0.36, -0.20, 2, r=0.018, M=Rx(-7))] + [Tu([(s * 0.80, 0, 0.16), (s * 0.80, 0.25, 0.14)], 0.032, 0, METAL, 7, n=2) for s in (-1, 0, 1)] + [Tu([(s * 0.80, 0, -0.18), (s * 0.80, 0.70, -0.25)], 0.032, 0, METAL, 7, n=2) for s in (-1, 0, 1)]


def panneau_trains(): return [B(1.7, 0.80, 0.08, 0, 0, 0.03, 0, H("#33406E"), r=0.03, seg=2), B(1.78, 0.10, 0.12, 0, 0.78, 0.03, 3, r=0.02)] + [B(w, 0.055, 0.01, x, 0.10 + 0.155 * k, 0.078, 0, H(c), r=0.004, glow=0.8) for k in range(4) for w, x, c in ((0.62, -0.38, "#FFE08A"), (0.22, 0.20, "#DDF0FA"), (0.18, 0.55, "#8DCFB0" if k % 2 else "#FFB08A"))]


def trophees(): return [B(1.1, 0.05, 0.28, 0, y, 0, 2, r=0.012) for y in (0.04, 0.55, 1.06)] + [B(0.05, 1.30, 0.30, s * 0.54, 0, 0, 2, r=0.012) for s in (-1, 1)] + [m for i, (x, y) in enumerate(((-0.30, 0.09), (0.05, 0.09), (0.34, 0.09), (-0.22, 0.60), (0.20, 0.60), (0.0, 1.11))) for m in (Cy(0.055, 0.045, 0.05, x, y, 0, 0, WOOD_D, 10), La([(0, 0), (0.02, 0), (0.018, 0.05), (0.065, 0.13), (0.072, 0.20), (0.06, 0.20), (0, 0.12)], x, y + 0.05, 0, 0, (GOLD, H("#D7DCE8"), H("#D9946A"))[i % 3], 14), St(0.030, x, y + 0.19, 0.062, 0, CREAM, 0.008))]


def tableau_quetes(): return [B(1.3, 0.95, 0.05, 0, 0, 0.02, 2, r=0.025), B(1.18, 0.83, 0.02, 0, 0.06, 0.045, 0, H("#D9A873"), r=0.006)] + [B(w, h, 0.006, x, y, 0.058, 0, H(c), r=0.002, M=Rz(r)) for w, h, x, y, c, r in ((0.26, 0.32, -0.36, 0.42, "#FFF6E2", 4), (0.22, 0.26, -0.02, 0.50, "#FFE1D6", -5), (0.28, 0.22, 0.34, 0.52, "#E1F1DC", 3), (0.24, 0.28, -0.24, 0.12, "#DDEBFA", -3), (0.30, 0.24, 0.16, 0.14, "#FFF1C4", 5))] + [Sp(0.018, 0.018, 0.012, x, y, 0.068, 0, H("#E0455E"), 7, 5) for x, y in ((-0.36, 0.71), (-0.02, 0.73), (0.34, 0.71), (-0.24, 0.37), (0.16, 0.35))]


PROPS = {
    "porte_int": (porte_int, F(mur=True)), "escalier_haut": (lambda: escalier(True), F(boite=[0.56, 0.40], dec=[0, 0.42])), "escalier_bas": (lambda: escalier(False), F(boite=[0.58, 0.55], dec=[0, 0.62])),
    "fenetre0": (lambda: fenetre(0), F(mur=True)), "fenetre1": (lambda: fenetre(1), F(mur=True)), "fenetre2": (lambda: fenetre(2), F(mur=True)),
    "comptoir": (comptoir, F()), "comptoir_long": (lambda: comptoir(3.0), F()), "podium": (podium, F(rond=True, rayon=0.60)), "presentoir1": (lambda: presentoir(1), F()), "presentoir2": (lambda: presentoir(2), F()), "presentoir3": (lambda: presentoir(5, 1.7), F()),
    "bac_legumes": (bac_legumes, F()), "seaux": (seaux, F()), "etal_poissons": (etal_poissons, F()), "rack_cannes": (rack_cannes, F()), "mur_outils": (mur_outils, F(mur=True)), "vitrine_papillons": (vitrine_papillons, F()), "grand_aquarium": (grand_aquarium, F()),
    "socle": (socle, F()), "baleine": (baleine, F(plafond=True)), "cordon": (cordon, F(boite=[0.68, 0.10])), "fourneau": (fourneau, F()), "bar": (bar, F()), "tabouret_bar": (tabouret_bar, F(rond=True, rayon=0.15)), "ardoise": (ardoise, F(mur=True)),
    "mannequin": (mannequin, F(rond=True, rayon=0.2)), "mannequin2": (lambda: mannequin(1), F(rond=True, rayon=0.2)), "machine_coudre": (machine_coudre, F()), "rouleaux": (rouleaux, F()), "cabine": (cabine, F(rond=True, rayon=0.1)), "bureau_mairie": (bureau_mairie, F()),
    "scene": (scene, F()), "rideau_scene": (rideau_scene, F(mur=True)), "borne_jeu": (borne_jeu, F()), "tapis_course": (tapis_course, F()), "rayonnage1": (rayonnage, F()), "rayonnage2": (lambda: rayonnage(4), F()), "guichet": (guichet, F()), "horloge_gare": (horloge_gare, F(rond=True, rayon=0.2)),
    "valises": (valises, F()), "banc_long": (banc_long, F(assise=[[-0.55, 0, 0, 0.035], [0.55, 0, 0, 0.035]])), "panneau_trains": (panneau_trains, F(mur=True)), "trophees": (trophees, F()), "tableau_quetes": (tableau_quetes, F(mur=True)),
}


def main():
    out = {}
    for k, (rx, rz, h, p) in TAILLES.items(): out["piece_" + k] = piece(rx, rz, h, p)
    print(save_static(os.path.join(ROOT, "assets/models/pieces.glb"), out)); ms, info = {}, {}
    for k, (fn, ex) in PROPS.items():
        m = finish(fn(), wall=ex.get("mur", False) or ex.get("plafond", False)); s, h = measure(m)
        if k == "podium": m.c[m.uv2[:, 0] < 2.5, 3] = 1.0
        if k in ("grand_aquarium", "vitrine_papillons"): m.c[:, 3] = np.maximum(m.c[:, 3], 0.72)
        ms[k] = m; info[k] = dict(taille=s, h=h, **ex)
    print(save_static(os.path.join(ROOT, "assets/models/props.glb"), ms)); json.dump(dict(objets=info, pieces={k: dict(rx=v[0], rz=v[1], h=v[2]) for k, v in TAILLES.items()}), open(os.path.join(ROOT, "data/props.json"), "w"), indent=1)


if __name__ == "__main__":
    main()
