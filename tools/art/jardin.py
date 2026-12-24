"""Le potager : parcelles a poser, table du jardinier, nouveaux legumes (sac, champ, sachets) et produits transformes.
Memes formes de base que collection.py et meubles.py ; propres fichiers : les modeles plus anciens ne changent pas d'un point.

python3 tools/art/jardin.py            tout refaire (modeles et fiches)
python3 tools/art/jardin.py fiches     noms, prix, saisons, recettes seulement
Sorties : assets/models/jardin.glb (objets de sac), jardin_plants.glb (plants au champ), meubles_jardin.glb (parcelles), et les fiches
dans data/objets.json, cultures.json, recettes.json, meubles.json.
"""
import json
import os
import sys
import zlib

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import meubles as M_  # noqa: E402
import collection as C_  # noqa: E402
from collection import *  # noqa: E402,F403
from collection import finish as cfinish, H, G1, G2, G3, q_, touffe, sachet, assiette, bol, verre, blossom, LEGER, ROOT, leaf, B, Cy, Sp, Tu, Ex, St, La, round_poly, CREAM, GOLD, METAL, PI  # noqa: E402
from meubles import finish as mfinish, measure, foliage, V1, V2, V3, VB, VJ, WOOD, WOOD_D, WOOD_L, STONE, STONE_D, WHITE  # noqa: E402

cos, sin = np.cos, np.sin
EARTH = H("#6B4A3E")


def rnd(a=0.0, b=1.0): return M_.R_.uniform(a, b)


def semer_(nom):
    g = np.random.default_rng(zlib.crc32(nom.encode())); M_.R_ = g; C_.R_ = g


def put(ms, x, y, z, s=1.0, M=None):
    for m in ms: m.transform(T(x, y, z) @ (M if M is not None else np.eye(4)) @ S(s))
    return ms


# --------------------------------------------------------------------------- recoltes
def fanes(n, y, h, c=(G2, G3), w=0.022, e=0.06, s=8):
    return [leaf(h * rnd(0.85, 1.1), w, T(0, y, 0) @ Ry(i * 360 / n + rnd(-s, s)) @ Rz(90 - np.degrees(np.arctan2(e, h)) - rnd(0, 14)), c[i % 2], 5) for i in range(n)]


def radis():
    return [La([(0, 0), (0.004, 0.02), (0.016, 0.045), (0.058, 0.095), (0.060, 0.125), (0.030, 0.158), (0, 0.162)], 0, 0, 0, 0, H("#E8486E"), q_(16, 9)), La([(0, 0), (0.0045, 0.02), (0.018, 0.050), (0.030, 0.064), (0, 0.066)], 0, 0, 0, 0, H("#FFF3EE"), q_(12, 7))] + fanes(q_(6, 3), 0.150, 0.16, w=0.034)


def oignon():
    m = La([(0, 0), (0.03, 0.004), (0.082, 0.050), (0.080, 0.090), (0.034, 0.135), (0.014, 0.170), (0.010, 0.205), (0, 0.207)], 0, 0, 0, 0, H("#E3A052"), q_(20, 10)); a = np.arctan2(m.v[:, 0], m.v[:, 2]); m.c[:, :3] = np.clip(m.c[:, :3] * (0.94 + 0.08 * np.cos(a * 9))[:, None], 0, 1)
    return [m] + [Tu([(cos(a) * 0.02, 0.012, sin(a) * 0.02), (cos(a) * 0.05, -0.0 + 0.004, sin(a) * 0.05)], 0.0035, 0, H("#F3E2BE"), 4, n=3) for a in np.arange(q_(7, 0)) * 0.9]


def petit_pois():
    ms = []
    for s, r in ((1, -14), (-1, 16)):
        M = T(0.0, 0.055 + 0.055 * (s < 0), 0.02 * s) @ Rz(r)
        ms += [La([(0, -0.135), (0.018, -0.115), (0.030, -0.04), (0.030, 0.04), (0.018, 0.115), (0, 0.140)], 0, 0, 0, 0, G3 if s > 0 else G2, q_(10, 7), M=M @ Rz(90), rz=0.75)]
        if s > 0: ms += put([Sp(0.021, 0.021, 0.021, x, 0.010, 0.016, 0, H("#A9DB62"), q_(9, 6), q_(6, 4)) for x in (-0.08, -0.04, 0.0, 0.04, 0.08)], 0, 0.055, 0.02, 1, Rz(r))
    return ms + [Tu([(0.135, 0.022, 0.02), (0.165, 0.035, 0.02)], 0.005, 0, G1, 5, n=2)]


def haricot():
    ms = []
    for i in range(q_(7, 4)): a = -24 + i * 8 + rnd(-3, 3); ms.append(Tu([(-0.14, 0.03 + 0.012 * (i % 3), 0.02 * (i - 3)), (0, 0.055 + 0.012 * (i % 3), 0.012 * (i - 3)), (0.14, 0.030 + 0.012 * (i % 2), 0.02 * (i - 3))], [0.006, 0.0125, 0.0125, 0.005], 0, (G2, H("#5FA557"), H("#83C060"))[i % 3], q_(7, 5), n=9, ).transform(Ry(a * 0.5)))
    return ms + [Tu([(cos(a) * 0.030, 0.050 + sin(a) * 0.034, sin(a) * 0.022) for a in np.linspace(0, 2 * PI, 13)], 0.006, 0, H("#E98B77"), 5, caps=False)]


def concombre():
    m = La([(0, 0), (0.026, 0.006), (0.043, 0.05), (0.046, 0.16), (0.040, 0.24), (0.020, 0.283), (0, 0.288)], 0, 0, 0, 0, H("#4E9A55"), q_(18, 9), M=T(0.14, 0.047, 0) @ Rz(90)); a = np.arctan2(m.v[:, 1] - 0.047, m.v[:, 2]); m.c[:, :3] = np.clip(m.c[:, :3] * (1.0 + 0.22 * (np.cos(a * 6) > 0.4))[:, None], 0, 1)
    return [m, Tu([(-0.145, 0.047, 0), (-0.175, 0.060, 0.004)], 0.007, 0, G1, 5, n=2)] + [Ex(round_poly(0.040, 0.040), 0.014, x, 0.044, 0.070, 0, H("#DDF0B4"), 0.003, M=Rx(-18) @ Rz(8)) for x in (0.055, 0.0)][:q_(2, 0)]


def poivron():
    ms = [Sp(0.050, 0.072, 0.050, cos(a) * 0.036, 0.074, sin(a) * 0.036, 0, H("#E9493F"), q_(14, 7), q_(10, 6)) for a in np.arange(4) * PI / 2 + 0.4]
    return ms + [Sp(0.040, 0.012, 0.040, 0, 0.136, 0, 0, G2, 10, 5), Tu([(0, 0.135, 0), (0.004, 0.165, 0), (0.022, 0.182, 0)], [0.011, 0.008], 0, G1, 6, n=5)]


def aubergine():
    return [La([(0, 0), (0.030, 0.004), (0.070, 0.050), (0.072, 0.095), (0.046, 0.170), (0.036, 0.215), (0, 0.226)], 0, 0, 0, 0, H("#6A3F8E"), q_(18, 9), M=Rz(-12)), Sp(0.012, 0.045, 0.006, -0.034, 0.105, 0.060, 0, H("#A47CC8"), 6, 5)] + [leaf(0.062, 0.018, T(0.046, 0.215, 0) @ Ry(i * 72) @ Rz(-32), G2, 3) for i in range(q_(5, 3))] + [Tu([(0.046, 0.212, 0), (0.060, 0.255, 0)], [0.012, 0.009], 0, G1, 6, n=3)]


def chou():
    ms = [Sp(0.082, 0.078, 0.082, 0, 0.082, 0, 0, H("#CDE8A6"), q_(14, 8), q_(9, 6))]
    for n, r, up, L, c in ((6, 0.030, 66, 0.15, "#B4DC8C"), (7, 0.046, 40, 0.17, "#8FC777")): ms += [Sp(L * 0.5, 0.012, L * 0.42, 0, 0, 0, 0, H(c) * rnd(0.95, 1.05), q_(9, 6), 4).transform(Ry(i * 360 / n + r * 900) @ T(r + 0.012, 0.026, 0) @ Rz(up) @ T(L * 0.5, 0, 0)) for i in range(q_(n, 5))]
    return ms


def betterave():
    return [La([(0, 0), (0.004, 0.02), (0.022, 0.050), (0.074, 0.100), (0.074, 0.135), (0.030, 0.172), (0, 0.174)], 0, 0, 0, 0, H("#A02F5E"), q_(18, 9))] + [Tu([(0, 0.165, 0), (cos(i * 1.26) * 0.02, 0.25, sin(i * 1.26) * 0.02), (cos(i * 1.26) * 0.055, 0.31, sin(i * 1.26) * 0.055)], 0.0065, 0, H("#D0527E"), 5, n=5) for i in range(q_(5, 3))] + [leaf(0.13, 0.034, T(cos(i * 1.26) * 0.030, 0.255, sin(i * 1.26) * 0.030) @ Ry(-np.degrees(i * 1.26)) @ Rz(58), (G2, G1)[i % 2], 5) for i in range(q_(5, 3))]


def poireau():
    ms = [La([(0, 0), (0.026, 0.004), (0.024, 0.13), (0.027, 0.20), (0, 0.21)], 0, 0, 0, 0, H("#F6F6E4"), q_(12, 7)), La([(0.0255, 0), (0.030, 0.10), (0, 0.10)], 0, 0.135, 0, 0, H("#A8D68A"), q_(12, 7))]
    return ms + [leaf(0.24, 0.030, T(0, 0.205, 0) @ Ry(90 * (i % 2) * 0 + 180 * (i % 2)) @ Rz(52 + 9 * i), (H("#5E9E63"), G2, H("#77B56E"))[i % 3], 7) for i in range(q_(5, 4))] + [Tu([(cos(a) * 0.012, 0.006, sin(a) * 0.012), (cos(a) * 0.038, 0.004, sin(a) * 0.038)], 0.003, 0, H("#EFE3C6"), 4, n=2) for a in np.arange(q_(7, 0)) * 0.9]


def pasteque():
    m = ellipsoid((0.155, 0.135, 0.135), (0, 0.135, 0), q_(32, 28), q_(16, 10), color=H("#4F9E57")); a = np.arctan2(m.v[:, 1] - 0.135, m.v[:, 2]); k = np.cos(a * 7 + 0.7 * np.sin(m.v[:, 0] * 40)) > 0.25; m.c[k, :3] = H("#2F7346"); return [z2(m), Tu([(-0.150, 0.150, 0), (-0.185, 0.175, 0.01)], 0.008, 0, G1, 5, n=2), leaf(0.11, 0.05, T(-0.15, 0.165, 0) @ Ry(30) @ Rz(18), G2)]


def tournesol(face=True):
    ms = [Tu([(0, 0, 0), (0.006, 0.16, 0), (0, 0.27, 0.01)], 0.010, 0, G2, 6, n=6)] if face else []
    M = T(0, 0.29, 0.02) @ Rx(62); n = q_(15, 10)
    return ms + [leaf(0.085, 0.024, M @ Ry(i * 360 / n) @ T(0.040, 0, 0) @ Rz(8), H(("#FFC62E", "#FFB01F")[i % 2]), 3) for i in range(n)] + [Sp(0.055, 0.020, 0.055, 0, 0, 0, 0, H("#7A4A2C"), q_(14, 8), 5).transform(M), Sp(0.030, 0.014, 0.030, 0, 0.012, 0, 0, H("#A06A3A"), 8, 4).transform(M)] + ([leaf(0.12, 0.040, T(0, 0.13, 0) @ Ry(a) @ Rz(26), G3) for a in (20, 200)] if face else [])


def coton():
    ms = [Tu([(0, 0, 0), (0.01, 0.12, 0), (0, 0.2, 0)], 0.008, 0, WOOD_D, 5, n=4)] if not LEGER[0] else []
    y = 0.225 if not LEGER[0] else 0.0
    return ms + [Sp(0.042, 0.038, 0.042, cos(a) * 0.034, y + 0.006 * i, sin(a) * 0.034, 0, H("#FFFDF6"), q_(12, 6), q_(8, 5)) for i, a in enumerate(np.arange(4) * PI / 2)] + [Sp(0.040, 0.038, 0.040, 0, y + 0.036, 0, 0, WHITE, q_(12, 6), q_(8, 5))] + [leaf(0.080, 0.020, T(0, y - 0.022, 0) @ Ry(i * 90 + 45) @ Rz(20), H("#8A6A48"), 3) for i in range(4)]


# --------------------------------------------------------------------------- produits transformes
def bocal(c, h=0.135, r=0.070, lid="#FFF1D6", tag=True):
    return [La([(0, 0), (r * 0.9, 0), (r, 0.02), (r, h - 0.02), (r * 0.80, h), (0, h)], 0, 0, 0, 0, H(c), 18), La([(0, 0), (r * 0.88, 0), (r * 0.88, 0.024), (0, 0.030)], 0, h, 0, 0, H(lid), 18)] + ([Ex(round_poly(0.040, 0.034), 0.008, 0, h * 0.5, r, 0, CREAM, 0.001)] if tag else [])


def farine():
    return [B(0.22, 0.24, 0.15, 0, 0, 0, 0, H("#F3E6CC"), r=0.05, seg=3), La([(0, 0), (0.07, 0.0), (0.090, 0.040), (0.070, 0.052), (0, 0.030)], 0, 0.215, 0, 0, H("#E6D3AE"), 16), Sp(0.060, 0.030, 0.055, 0, 0.248, 0, 0, WHITE, 12, 6), Ex(round_poly(0.062, 0.062), 0.008, 0, 0.125, 0.075, 0, H("#E8B45A"), 0.001)] + [Tu([(0.0, 0.085, 0.086), (0.0, 0.165, 0.086)], 0.004, 0, CREAM, 4, n=2)] + [Sp(0.008, 0.013, 0.005, s * 0.012, 0.115 + 0.016 * i, 0.086, 0, CREAM, 5, 4) for i in range(3) for s in (-1, 1)]


def sucre():
    return [B(0.20, 0.15, 0.14, 0, 0, 0, 0, H("#F9C9D6"), r=0.018, seg=2), B(0.17, 0.03, 0.11, 0, 0.140, 0, 0, WHITE, r=0.006)] + [B(0.036, 0.036, 0.036, x, 0.160 + 0.02 * (i % 2), z, 0, H("#FFFDF6"), r=0.005, M=Ry(i * 27)) for i, (x, z) in enumerate(((-0.055, 0.02), (0.0, -0.02), (0.05, 0.025), (-0.01, 0.035)))] + [Ex(round_poly(0.044, 0.044), 0.006, 0, 0.075, 0.070, 0, H("#A02F5E"), 0.001)]


def huile_tournesol():
    return [La([(0, 0), (0.054, 0), (0.060, 0.02), (0.060, 0.15), (0.036, 0.20), (0.020, 0.225), (0.020, 0.265), (0, 0.265)], 0, 0, 0, 0, H("#FFD24A"), 18), Cy(0.023, 0.023, 0.034, 0, 0.260, 0, 0, H("#4F9E57"), 12)] + put(tournesol(False), 0, 0.02, 0.035, 0.52, T(0, -0.05, 0.03))


def coulis_tomate(): return bocal("#DE4335") + put(C_.tomate(), 0.085, 0, 0.055, 0.55)


def cornichons():
    return bocal("#BFD98A", 0.150, 0.066, "#4F9E57", False) + [Sp(0.013, 0.045, 0.013, cos(a) * 0.060, 0.070, sin(a) * 0.060, 0, H("#5E9C46"), 7, 6) for a in np.arange(9) * 0.7]


def conserve_soleil():
    return bocal("#F2A04A", 0.155, 0.072, "#E8503F", False) + [Sp(0.018, 0.016, 0.010, cos(a) * 0.066, y, sin(a) * 0.066, 0, H(c), 7, 5) for a, y, c in ((1.2, 0.05, "#6A3F8E"), (1.9, 0.09, "#E9493F"), (0.7, 0.10, "#FFD24A"), (1.5, 0.12, "#4F9E57"), (2.3, 0.045, "#FFD24A"), (0.4, 0.05, "#E9493F"), (1.0, 0.075, "#E9493F"), (2.0, 0.13, "#6A3F8E"))]


def pop_corn():
    m = La([(0, 0), (0.062, 0), (0.088, 0.16), (0, 0.16)], 0, 0, 0, 0, H("#FFF6EA"), 24); a = np.arctan2(m.v[:, 0], m.v[:, 2]); m.c[np.cos(a * 8) > 0, :3] = H("#E8503F")
    return [m] + [Sp(0.021 * rnd(0.8, 1.2), 0.018, 0.021, cos(i * 2.4) * 0.020 * np.sqrt(i), 0.170 + 0.030 * (1 - i / 14.0) + rnd(0, 0.012), sin(i * 2.4) * 0.020 * np.sqrt(i), 0, H(("#FFF9E4", "#FFE9A8")[i % 3 == 0]), 6, 5) for i in range(15)]


def chips():
    return bol("#8CC4F4", 0.115) + [Sp(0.034, 0.007, 0.030, cos(i * 2.4) * 0.024 * np.sqrt(i), 0.092 + 0.024 * (1 - i / 12.0), sin(i * 2.4) * 0.024 * np.sqrt(i), 0, H("#F3C65A") * rnd(0.93, 1.05), 8, 4).transform(T(0, 0.1, 0) @ Rx(rnd(-24, 24)) @ Rz(rnd(-24, 24)) @ T(0, -0.1, 0)) for i in range(13)]


def tissu():
    return [Cy(0.050, 0.050, 0.30, 0, 0, 0, 0, H("#F7F1FA"), 18, M=T(0.15, 0.052, 0.0) @ Rz(90)), Cy(0.018, 0.018, 0.34, 0, 0, 0, 0, WOOD, 10, M=T(0.17, 0.052, 0.0) @ Rz(90)), Cy(0.046, 0.046, 0.29, 0, 0, 0, 0, H("#C9A2F5"), 18, M=T(0.145, 0.048, -0.10) @ Rz(90)), Cy(0.044, 0.044, 0.28, 0, 0, 0, 0, H("#8CCFB4"), 18, M=T(0.14, 0.130, -0.052) @ Rz(90)), B(0.29, 0.006, 0.10, 0, 0.0, 0.085, 0, H("#F7F1FA"), r=0.002)]


def veloute_poireau(): return bol("#6E9C4E") + [La([(0, 0), (0.092, 0), (0, 0.004)], 0, 0.078, 0, 0, H("#CDE2A0"), 20)] + [Tu([(cos(a) * r + x, 0.085, sin(a) * r + z) for a in np.linspace(0, 2 * PI, 9)], 0.004, 0, c, 4, caps=False) for x, z, r, c in ((0.02, 0.02, 0.014, G2), (-0.03, 0.0, 0.012, G3), (0.01, -0.035, 0.013, H("#F6F6E4")))]


def ratatouille(): return bol("#E8876A", 0.120) + [Ex(round_poly(0.026, 0.026), 0.008, cos(a) * r, 0.096, sin(a) * r, 0, H(c), 0.002, M=Ry(-np.degrees(a)) @ Rx(-58)) for r, n, o in ((0.070, 12, 0), (0.036, 7, 1)) for i, a in enumerate(np.linspace(0, 2 * PI, n + 1)[:-1]) for c in (("#E8503F", "#6A3F8E", "#FFD24A", "#5FA557")[(i + o) % 4],)] + [leaf(0.036, 0.012, T(0, 0.104, 0) @ Ry(i * 120) @ Rz(14), G2, 3) for i in range(3)]


def chou_farci(): return assiette(0.145, c2="#8DB87A") + put(chou(), 0, 0.012, 0, 0.82) + [La([(0, 0), (0.118, 0), (0.105, 0.010), (0, 0.012)], 0, 0.012, 0, 0, H("#E8713F"), 20)]


def pizza(): return assiette(0.155, c2="#E98B77") + [La([(0, 0), (0.128, 0), (0.136, 0.012), (0.126, 0.026), (0.110, 0.018), (0, 0.018)], 0, 0.012, 0, 0, H("#E3AA5C"), 24), La([(0, 0.002), (0.110, 0), (0, 0.004)], 0, 0.030, 0, 0, H("#F6C94F"), 20)] + [Ex(round_poly(0.020, 0.020), 0.006, cos(a) * r, 0.035, sin(a) * r, 0, H("#D9402F"), 0.002, M=Rx(-90)) for r, n in ((0.080, 7), (0.032, 3)) for a in np.linspace(0, 2 * PI, n + 1)[:-1]] + [leaf(0.030, 0.011, T(cos(a) * 0.056, 0.038, sin(a) * 0.056) @ Ry(np.degrees(a)) @ Rz(6), G2, 3) for a in (0.5, 2.1, 3.6, 5.2)]


def gateau_carotte(): return assiette(c2="#F58A3C") + [Cy(0.088, 0.088, 0.040, 0, 0.012, 0, 0, H("#C98242"), 20), Cy(0.090, 0.090, 0.012, 0, 0.052, 0, 0, H("#FFF6E4"), 20), Cy(0.086, 0.086, 0.036, 0, 0.062, 0, 0, H("#C98242"), 20), Cy(0.090, 0.086, 0.018, 0, 0.096, 0, 0, H("#FFF6E4"), 20)] + sum([put(C_.carotte(), cos(a) * 0.055, 0.118, sin(a) * 0.055, 0.17, Ry(-np.degrees(a)) @ Rz(78)) for a in np.arange(5) * 1.257], [])


def jus_pasteque(): return C_.jus("#FF6B78", "#4F9E57") + [Sp(0.006, 0.009, 0.004, x, y, 0.053, 0, H("#3A2A2E"), 5, 4) for x, y in ((-0.015, 0.06), (0.012, 0.09), (-0.004, 0.115), (0.022, 0.05))]


def petites(fn):
    LEGER[0] = True; m = fn(); LEGER[0] = False; return m


def tarte_fraise(): return assiette() + [La([(0, 0), (0.092, 0), (0.110, 0.040), (0.100, 0.046), (0, 0.040)], 0, 0.012, 0, 0, H("#E0A85A"), 22), La([(0, 0.002), (0.094, 0), (0, 0.004)], 0, 0.054, 0, 0, H("#FFF1C9"), 18)] + sum([put(petites(C_.fraise), cos(a) * r, 0.058, sin(a) * r, 0.26) for r, n in ((0.064, 8), (0.026, 3)) for a in np.linspace(0, 2 * PI, n + 1)[:-1]], [])


# --------------------------------------------------------------------------- plants au champ
def tige(h, r=0.012, c=G1, bend=0.03): return Tu([(0, 0, 0), (bend, h * 0.5, bend * 0.6), (0, h, 0)], [r, r * 0.55], 0, c, 6, n=7)


def tuteurs(k, n=3): return [Tu([(cos(a) * 0.17, 0, sin(a) * 0.17), (cos(a) * 0.02, 0.72 * k + 0.10, sin(a) * 0.02)], 0.008, 0, WOOD_L, 5, n=2) for a in np.arange(n) * 2 * PI / n + 0.5]


def plant(kind, mur):
    """Le meme plant, jeune puis mur."""
    k = 1.0 if mur else 0.60; terre = [La([(0, 0.035), (0.08, 0.028), (0.16, 0.0)], 0, 0, 0, 0, H("#7B5544"), 14)]
    if kind == "radis": return terre + put(touffe(11 if mur else 7, 0.02, 0.17 * (1.1 if mur else 0.8), w=0.042, up=(40, 78)), 0, 0.02, 0) + ([La([(0.050, 0), (0.046, 0.030), (0, 0.046)], x, 0.016, z, 0, H("#E8486E"), 10) for x, z in ((0.02, 0.03), (-0.08, 0.05), (0.07, -0.05))] if mur else [])
    if kind == "oignon": return terre + [Tu([(cos(a) * 0.03, 0.02, sin(a) * 0.03), (cos(a) * 0.05, 0.22 * k, sin(a) * 0.05), (cos(a) * (0.09 + 0.05 * mur), (0.40 + 0.04 * (i % 3)) * k, sin(a) * (0.09 + 0.05 * mur))], [0.011, 0.004], 0, (G2, G3)[i % 2], 5, n=6) for i, a in enumerate(np.arange(8 if mur else 6) * 2.4)] + ([Sp(0.075, 0.060, 0.075, 0, 0.040, 0, 0, H("#E3A052"), 12, 7)] if mur else [])
    if kind in ("petit_pois", "haricot"):
        ms = tuteurs(k) + put(touffe(16 if mur else 9, 0.05, 0.13, w=0.040, up=(0, 60)), 0, 0.14 * k, 0) + put(touffe(12 if mur else 7, 0.04, 0.12, w=0.036, up=(0, 60)), 0, 0.38 * k, 0) + put(touffe(8, 0.02, 0.10, w=0.032, up=(10, 70)), 0, 0.60 * k, 0) + [tige(0.68 * k)]
        c = H("#A9DB62") if kind == "petit_pois" else H("#5FA557")
        pods = [La([(0, 0), (0.013, 0.02), (0.018 if kind == "petit_pois" else 0.011, 0.07), (0.010, 0.13), (0, 0.15)], cos(a) * 0.115, y, sin(a) * 0.115, 0, c, 6, M=Rx(180) @ Rz(8)) for a, y in ((0.4, 0.34), (1.6, 0.48), (2.7, 0.32), (3.9, 0.55), (5.0, 0.40), (5.8, 0.60), (2.1, 0.64))]
        return terre + ms + (pods if mur else sum([blossom(cos(a) * 0.09, y, sin(a) * 0.09, 0.026, WHITE if kind == "petit_pois" else H("#E3C6FF")) for a, y in ((0.8, 0.26), (3.2, 0.34))], []))
    if kind in ("concombre", "pasteque"):
        ms = put(touffe(13 if mur else 8, 0.07, 0.20 * (1.1 if mur else 0.8), w=0.075, up=(16, 50)), 0, 0.03, 0) + [Tu([(0, 0.03, 0), (cos(a) * 0.16, 0.045, sin(a) * 0.16), (cos(a + 0.5) * 0.30 * k, 0.03, sin(a + 0.5) * 0.30 * k)], 0.008, 0, G1, 5, n=7) for a in (0.6, 2.8, 4.9)]
        if not mur: return terre + ms + blossom(0.06, 0.12, 0.05, 0.040, H("#FFD84A"))
        return terre + ms + (put(pasteque(), 0.09, 0.008, 0.12, 1.12, Ry(-20)) if kind == "pasteque" else put(concombre(), 0.10, 0.0, 0.16, 0.85, Ry(20)) + put(concombre(), -0.15, 0.0, 0.05, 0.75, Ry(100)) + blossom(-0.05, 0.16, -0.10, 0.040, H("#FFD84A")))
    if kind in ("poivron", "aubergine"):
        ms = [tige(0.46 * k, 0.014)] + put(touffe(13 if mur else 8, 0.04, 0.17, w=0.052 if kind == "aubergine" else 0.042, up=(0, 55)), 0, 0.20 * k, 0) + put(touffe(11 if mur else 7, 0.03, 0.15, w=0.048 if kind == "aubergine" else 0.038, up=(12, 72)), 0, 0.40 * k, 0)
        f = poivron if kind == "poivron" else aubergine
        return terre + ms + (sum([put(f(), x, y, z, 0.72, Rx(180)) for x, y, z in ((0.12, 0.27, 0.06), (-0.11, 0.33, 0.07), (0.02, 0.24, 0.13), (0.03, 0.36, -0.12))], []) if mur else blossom(0.07, 0.24, 0.06, 0.030, WHITE if kind == "poivron" else H("#C9A2F5")))
    if kind == "chou": return terre + (put(chou(), 0, 0.012, 0, 1.45) if mur else put(touffe(9, 0.03, 0.14, w=0.060, up=(24, 60), c1=H("#8FC777"), c2=H("#B4DC8C")), 0, 0.02, 0))
    if kind == "betterave": return terre + [Tu([(cos(a) * 0.02, 0.02, sin(a) * 0.02), (cos(a) * 0.05, 0.13 * k + 0.02, sin(a) * 0.05)], 0.007, 0, H("#D0527E"), 5, n=3) for a in np.arange(7 if mur else 5) * 0.9] + [leaf(0.20 * (1.0 if mur else 0.7), 0.046, T(cos(a) * 0.045, 0.12 * k + 0.02, sin(a) * 0.045) @ Ry(-np.degrees(a)) @ Rz(52), (G1, G2)[i % 2], 5) for i, a in enumerate(np.arange(7 if mur else 5) * 0.9)] + ([La([(0.070, 0), (0.064, 0.036), (0, 0.054)], 0, 0.014, 0, 0, H("#A02F5E"), 12)] if mur else [])
    if kind == "poireau": return terre + sum([put([La([(0.020, 0), (0.022, 0.13 * k), (0, 0.13 * k)], 0, 0, 0, 0, H("#E6F0CE"), 8)] + [leaf(0.27 * k, 0.026, T(0, 0.12 * k, 0) @ Ry(180 * (i % 2)) @ Rz(50 + 10 * i), (H("#5E9E63"), G2, H("#77B56E"))[i % 3], 6) for i in range(4)], x, 0.015, z, 1.0, Ry(a)) for x, z, a in (((-0.09, 0.05, 20), (0.08, 0.04, 70), (0.0, -0.09, 130)) if mur else ((-0.05, 0.03, 20), (0.06, -0.03, 90)))], [])
    if kind == "tournesol": return terre + [tige(0.92 * k, 0.017)] + [leaf(0.24 * k, 0.062, T(0, (0.18 + 0.13 * i) * k, 0) @ Ry(i * 137) @ Rz(16), (G2, G3)[i % 2], 5) for i in range(5)] + (put(tournesol(False), 0, 0.92 - 0.44, 0.02, 1.55, T(0, 0, 0)) if mur else [Sp(0.045, 0.050, 0.045, 0, 0.92 * k + 0.02, 0, 0, G3, 9, 6)] + [leaf(0.07, 0.018, T(0, 0.92 * k, 0) @ Ry(i * 72) @ Rz(62), H("#FFC62E") if i % 2 else G2, 3) for i in range(5)])
    if kind == "coton":
        ms = [tige(0.50 * k, 0.012, WOOD_D)] + put(touffe(11 if mur else 9, 0.04, 0.16, w=0.050, up=(0, 55)), 0, 0.14 * k, 0) + put(touffe(8, 0.03, 0.13, w=0.042, up=(12, 66)), 0, 0.34 * k, 0)
        return terre + ms + (sum([put(coton(), x, y, z, 0.80) for x, y, z in ((0.12, 0.30, 0.05), (-0.11, 0.36, 0.06), (0.0, 0.52, 0.0), (0.05, 0.38, -0.12), (-0.04, 0.26, 0.13))], []) if mur else blossom(0.06, 0.26, 0.05, 0.034, H("#FFF3B8")))


def herbes():
    """Herbes folles au pied d'un plant : quelques brins hauts et un pissenlit."""
    ms = [leaf(0.20 * rnd(0.8, 1.2), 0.014, T(cos(a) * 0.30, 0.0, sin(a) * 0.28) @ Ry(rnd(0, 360)) @ Rz(rnd(58, 84)), H(("#A9B84E", "#8CA648")[i % 2]), 4) for i, a in enumerate(np.arange(16) * 0.75)]
    return ms + [Tu([(0.27, 0, 0.18), (0.29, 0.16, 0.19)], 0.006, 0, H("#A9B84E"), 4, n=2), Sp(0.030, 0.014, 0.030, 0.29, 0.165, 0.19, 0, H("#FFD84A"), 7, 4), Tu([(-0.26, 0, -0.16), (-0.28, 0.20, -0.17)], 0.005, 0, H("#A9B84E"), 4, n=2), Sp(0.030, 0.030, 0.030, -0.28, 0.215, -0.17, 0, H("#FBFBF4"), 7, 5)]


# --------------------------------------------------------------------------- parcelles : l'origine est au centre, au niveau du sol ; la terre est ajoutee par le jeu
def bords(nx, nz, h=0.12, t=0.07, zone=1, c=None, deep=0.24):
    W, D = nx * 0.5 + t * 0.5, nz * 0.5 + t * 0.5; ms = []
    for s in (-1, 1):
        for j in range(2): ms += [B(2 * W + t, h * 0.5 + (deep if j == 0 else 0), t, 0, -deep if j == 0 else h * 0.5, s * D, zone, c, r=0.016), B(t, h * 0.5 + (deep if j == 0 else 0), 2 * D - t, s * W, -deep if j == 0 else h * 0.5, 0, zone, c, r=0.016)]
    return ms


def piquets(nx, nz, h=0.20, r=0.045, t=0.07, zone=2, top=3, pas=2):
    W, D = nx * 0.5 + t * 0.5, nz * 0.5 + t * 0.5; pts = set()
    for i in range(nx + 1):
        if i % pas == 0 or i == nx: pts |= {(-W + i * 2 * W / nx, -D), (-W + i * 2 * W / nx, D)}
    for j in range(nz + 1):
        if j % pas == 0 or j == nz: pts |= {(-W, -D + j * 2 * D / nz), (W, -D + j * 2 * D / nz)}
    return sum([[B(r * 2, h + 0.24, r * 2, x, -0.24, z, zone, r=0.014), Sp(r * 0.95, r * 0.8, r * 0.95, x, h + 0.02, z, top)] for x, z in sorted(pts)], [])


def ardoise(x, z, a=0):
    """Petite pancarte plantee au coin : on y lit une pousse."""
    M = T(x, 0, z) @ Ry(a); ms = [B(0.03, 0.34, 0.03, 0, 0, 0, 0, WOOD_D, r=0.006), B(0.20, 0.15, 0.024, 0, 0.27, 0.010, 0, WOOD_L, r=0.010), B(0.16, 0.11, 0.010, 0, 0.29, 0.022, 0, H("#4B5A52"), r=0.003)] + [leaf(0.050, 0.014, T(0, 0.325, 0.030) @ Rz(90 + s * 38) @ Rx(90), G3, 3) for s in (-1, 1)] + [Tu([(0, 0.305, 0.029), (0, 0.345, 0.029)], 0.004, 0, G3, 4, n=2)]
    for m in ms: m.transform(M)
    return ms


def parcelle_1():
    ms = []
    for i in range(18): a = i / 18 * 2 * PI; k = 0.545 / max(abs(cos(a)), abs(sin(a))) ** 0.72; r = rnd(0.055, 0.080); ms.append(z2(ellipsoid((r, r * 0.95, r), (cos(a) * k, 0.006, sin(a) * k), 8, 6, "objet", (STONE, STONE_D, H("#CFC6D6"))[i % 3])))
    return ms


def parcelle_2(): return bords(2, 2) + piquets(2, 2) + ardoise(0.93, 1.15, 0)
def parcelle_rang(): return bords(4, 1, 0.10, 0.06) + piquets(4, 1, 0.16, 0.036, 0.06, pas=2) + ardoise(1.86, 0.60, 0)
def parcelle_3(): return bords(3, 3) + piquets(3, 3, pas=3) + ardoise(1.36, 1.65, 0)


def parcelle_4():
    ms = bords(4, 4, 0.10, 0.08); n = 4; W = 2.04
    ms += piquets(4, 4, 0.34, 0.040, 0.08, pas=2)
    for s in (-1, 1):
        for a, b in ((-W, 0), (0, W)):
            if not (s == 1 and a == -W): ms.append(Tu([(a, 0.33, s * W), ((a + b) / 2, 0.24, s * W), (b, 0.33, s * W)], 0.012, 0, H("#E9CB92"), 5, n=9))
            ms.append(Tu([(s * W, 0.33, a), (s * W, 0.24, (a + b) / 2), (s * W, 0.33, b)], 0.012, 0, H("#E9CB92"), 5, n=9))
    return ms + ardoise(1.75, 2.18, 0)


def parcelle_bac():
    ms = []; W, D, h = 1.07, 0.57, 0.36
    for j in range(3): y = 0.012 + j * 0.116; ms += [B(2 * W, 0.108, 0.05, 0, y, s * D, 1, r=0.014) for s in (-1, 1)] + [B(0.05, 0.108, 2 * D - 0.05, s * (W - 0.025), y, 0, 1, r=0.014) for s in (-1, 1)]
    ms += [B(0.09, h + 0.30, 0.09, sx * (W - 0.02), -0.24, sz * (D - 0.01), 2, r=0.016) for sx in (-1, 1) for sz in (-1, 1)] + [B(2 * W + 0.08, 0.035, 0.10, 0, h - 0.01, s * D, 2, r=0.012) for s in (-1, 1)] + [B(0.10, 0.035, 2 * D, s * (W - 0.01), h - 0.01, 0, 2, r=0.012) for s in (-1, 1)]
    return ms + [B(2 * W - 0.06, 0.03, 2 * D - 0.06, 0, h - 0.10, 0, 0, EARTH, r=0.004)]


def parcelle_noire():
    ms = []
    for i in range(9):
        for s in (-1, 1): ms += [B(0.225, 0.13 + 0.24, 0.085, -0.98 + i * 0.245, -0.24, s * 1.045, 1, H("#B4685A") * rnd(0.90, 1.06) if i % 2 else H("#C67C68") * rnd(0.94, 1.05), r=0.014)]
        for s in (-1, 1): ms += [B(0.085, 0.13 + 0.24, 0.225, s * 1.045, -0.24, -0.98 + i * 0.245, 1, H("#B4685A") * rnd(0.90, 1.06) if i % 2 else H("#C67C68") * rnd(0.94, 1.05), r=0.014)]
    for m in ms: m.uv2[:, 0] = 0
    return ms + ardoise(0.93, 1.18, 0) + [St(0.05, 1.045, 0.15, 1.045, 0, GOLD, 0.020, Rx(-90))]


def parcelle_serre():
    ms = bords(3, 2, 0.16, 0.08, 2); W, D, h, top = 1.54, 1.04, 1.02, 1.52
    bar = lambda p, q, r=0.018: Tu([p, q], r, 1, seg=5, n=2)
    for x in np.linspace(-W, W, 4):
        for s in (-1, 1): ms += [bar((x, 0.10, s * D), (x, h, s * D), 0.020 if abs(x) > 1.5 else 0.014), bar((x, h, s * D), (x, top, 0), 0.016)]
    for s in (-1, 1): ms += [bar((-W, h, s * D), (W, h, s * D), 0.022), bar((-W, (h + top) / 2, s * D / 2), (W, (h + top) / 2, s * D / 2), 0.011), bar((s * W, h, -D), (s * W, h, D), 0.014), bar((s * W, h, 0), (s * W, top, 0), 0.012)] + [Sp(0.036, 0.052, 0.036, s * W, top + 0.035, 0, 3)]
    ms += [bar((-W, top, 0), (W, top, 0), 0.026)]
    # quelques reflets sur le vitrage, plutot que des vitres pleines : on voit et on touche les plants
    for x, s, L in ((-0.95, 1, 0.34), (0.10, 1, 0.26), (1.10, 1, 0.34), (-0.50, -1, 0.30), (0.70, -1, 0.34)):
        a = np.degrees(np.arctan2(top - h, D)); M = T(x, (h + top) / 2 + 0.01, s * D / 2) @ Rx(s * a); ms += [B(0.030, 0.004, L * 1.7, 0, 0, 0, 0, H("#D5EEF7"), r=0.002, M=M @ Ry(26)), B(0.016, 0.004, L, 0, 0, 0, 0, H("#D5EEF7"), r=0.002, M=M @ T(0.07, 0, 0) @ Ry(26))]
    return ms


def parcelle_goutte():
    ms = bords(3, 2, 0.12, 0.08) + piquets(3, 2, 0.18, 0.042, 0.08, pas=3); P = H("#7FB9D9")
    ms += [Tu([(-1.62, 0.12, 0), (-1.50, 0.13, 0), (-1.42, 0.10, 0)], 0.022, 0, P, 6, n=5), Tu([(-1.42, 0.10, -0.5), (-1.42, 0.10, 0.5)], 0.018, 0, P, 6, n=2)]
    for z in (-0.5, 0.5):
        ms += [Tu([(-1.42, 0.10, z), (1.44, 0.10, z)], 0.014, 0, P, 6, n=2)] + [Sp(0.026, 0.020, 0.026, x + 0.5 * 0, 0.102, z, 0, H("#4E8FAE"), 7, 5) for x in (-1.0 + 0.28, 0.28, 1.28)]
    ms += [Cy(0.17, 0.17, 0.46, -1.80, 0, 0, 2, seg=14)] + [La([(0.178, 0), (0.184, 0.02), (0.178, 0.04)], -1.80, y, 0, 0, METAL, 14) for y in (0.08, 0.34)] + [La([(0, 0), (0.150, 0), (0, 0.004)], -1.80, 0.462, 0, 0, H("#8FD6EA"), 14)]
    return ms


def table_jardinier():
    """Table a transformer : moulin a manivelle, presse, bocaux et marmite."""
    ms = [B(1.40, 0.06, 0.66, 0, 0.62, 0, 2, r=0.018)] + [B(0.08, 0.62, 0.08, sx * 0.62, 0, sz * 0.25, 2, r=0.014) for sx in (-1, 1) for sz in (-1, 1)] + [B(1.24, 0.04, 0.50, 0, 0.18, 0, 2, r=0.010), B(1.40, 0.12, 0.03, 0, 0.50, 0.305, 1, r=0.010)]
    # moulin
    ms += [Cy(0.13, 0.11, 0.18, -0.46, 0.68, -0.02, 0, H("#CFC6D6"), 16), Cy(0.10, 0.10, 0.09, -0.46, 0.86, -0.02, 0, STONE, 16), La([(0.03, 0), (0.11, 0.12), (0.10, 0.12), (0.03, 0.02)], -0.46, 0.95, -0.02, 1, seg=16), Tu([(-0.46, 0.90, -0.02), (-0.30, 0.92, 0.06), (-0.30, 1.00, 0.06)], 0.013, 0, WOOD_D, 6, n=3), Sp(0.026, 0.034, 0.026, -0.30, 1.02, 0.06, 3)]
    # presse
    ms += [B(0.26, 0.04, 0.24, 0.02, 0.68, -0.04, 0, WOOD_D, r=0.010), Cy(0.085, 0.085, 0.15, 0.02, 0.72, -0.04, 0, WOOD_L, 14), Tu([(0.02, 0.86, -0.04), (0.02, 1.10, -0.04)], 0.018, 0, METAL, 7, n=2), Tu([(-0.10, 1.10, -0.04), (0.14, 1.10, -0.04)], 0.014, 0, METAL, 6, n=2), B(0.30, 0.04, 0.05, 0.02, 0.98, -0.04, 0, WOOD_D, r=0.010), B(0.035, 0.30, 0.05, -0.115, 0.70, -0.04, 0, WOOD_D, r=0.008), B(0.035, 0.30, 0.05, 0.155, 0.70, -0.04, 0, WOOD_D, r=0.008)]
    for f, x, z, s in ((coulis_tomate, 0.36, -0.14, 0.95), (cornichons, 0.52, -0.12, 0.95), (conserve_soleil, 0.44, 0.10, 0.95)): ms += put(f()[:8], x, 0.68, z, s)
    ms += put(farine(), -0.34, 0.22, 0.05, 1.0) + put([B(0.42, 0.22, 0.32, 0, 0, 0, 0, WOOD_L, r=0.02)], 0.28, 0.22, 0, 1.0) + sum([put(C_.pomme_de_terre()[:1], 0.16 + 0.12 * i, 0.40, 0.05 * (-1) ** i, 0.62) for i in range(3)], [])
    for m in ms[-3:]: m.uv2[:, 0] = 0
    return ms


# --------------------------------------------------------------------------- fiches
P_, E_, A_, H_ = "printemps", "ete", "automne", "hiver"
#  id: (forme, nom, genre, pluriel, valeur, description, graine : nom, prix, valeur, sachet ; culture : jours, n, soif, repousse, saisons, niveau, conseil)
LEGUMES = {
    "radis": (radis, "Radis", "m", False, 12, "Petit, rose, et beaucoup de caractère.", "Graines de radis", 10, 3, 0.80, 1, [2, 4], 1, 0, [P_, E_, A_], 1, "Le plus pressé du potager : semé aujourd'hui, croqué demain."),
    "oignon": (oignon, "Oignon", "m", False, 18, "Il fait pleurer, puis il se fait pardonner.", "Graines d'oignon", 16, 4, 0.66, 3, [2, 4], 2, 0, [P_, E_, A_], 3, "Un arrosage pour deux jours. Le reste du temps, il médite."),
    "petit_pois": (petit_pois, "Petits pois", "m", True, 16, "Cinq amis dans la même barque.", "Graines de petits pois", 18, 4, 0.62, 3, [2, 4], 1, 2, [P_], 3, "Ils grimpent, et ils repoussent après chaque récolte."),
    "haricot": (haricot, "Haricots verts", "m", True, 15, "Bien alignés. Ils y tiennent.", "Graines de haricots", 20, 5, 0.62, 3, [3, 5], 1, 2, [E_], 4, "Ils repoussent après chaque récolte. Ils veulent de l'eau tous les jours."),
    "concombre": (concombre, "Concombre", "m", False, 22, "Frais même en plein mois d'août.", "Graines de concombre", 22, 5, 0.52, 3, [2, 3], 1, 2, [E_], 5, "Il repousse après chaque récolte. C'est un grand buveur."),
    "chou": (chou, "Chou", "m", False, 40, "On y trouve des feuilles, puis encore des feuilles.", "Graines de chou", 26, 6, 0.66, 4, [1, 2], 2, 0, [A_, H_], 5, "Il aime le froid. Un arrosage pour deux jours."),
    "betterave": (betterave, "Betterave", "f", False, 24, "Elle colore tout, surtout les doigts.", "Graines de betterave", 20, 5, 0.60, 3, [2, 3], 2, 0, [P_, A_, H_], 6, "Un arrosage pour deux jours. On en tire du sucre."),
    "poireau": (poireau, "Poireau", "m", False, 26, "Grand, droit, et décoiffé.", "Graines de poireau", 22, 5, 0.52, 4, [2, 3], 3, 0, [A_, H_], 6, "Presque jamais soif : un arrosage pour trois jours. L'hiver ne lui fait pas peur."),
    "poivron": (poivron, "Poivron", "m", False, 30, "Rouge de plaisir.", "Graines de poivron", 30, 7, 0.74, 4, [2, 3], 1, 2, [E_], 7, "Il repousse après chaque récolte. Il lui faut l'été."),
    "aubergine": (aubergine, "Aubergine", "f", False, 34, "La plus élégante du marché.", "Graines d'aubergine", 32, 8, 0.62, 4, [2, 3], 1, 0, [E_, A_], 8, "De l'eau tous les jours, et du soleil jusqu'à l'automne."),
    "tournesol": (tournesol, "Tournesol", "m", False, 45, "Il suit le soleil. Le soleil n'ose rien dire.", "Graines de tournesol", 34, 8, 0.52, 4, [1, 2], 2, 0, [E_], 9, "Un arrosage pour deux jours. On en presse une huile dorée."),
    "pasteque": (pasteque, "Pastèque", "f", False, 90, "Un été entier, rangé dans une boule.", "Graines de pastèque", 48, 12, 0.50, 5, [1, 2], 1, 0, [E_], 10, "Lente et assoiffée, mais quelle récompense."),
    "coton": (coton, "Coton", "m", False, 36, "Un nuage qui a pris racine.", "Graines de coton", 40, 10, 0.62, 5, [2, 3], 2, 0, [E_, A_], 12, "Un arrosage pour deux jours. La table du jardinier en fait du tissu."),
}
NIVEAUX = {"salade": 1, "carotte": 1, "tomate": 1, "pomme_de_terre": 1, "ble": 2, "fraise": 2, "mais": 3, "courge": 4}      # les huit premieres cultures
#  id: (forme, nom, genre, pluriel, type, valeur, description, effet, recette {mat, niv, n, lieu})
PRODUITS = {
    "farine": (farine, "Farine", "f", False, "produit", 58, "Un nuage en sac.", None, {"ble": 3}, 2, 1, "conserve"),
    "sucre": (sucre, "Sucre de betterave", "m", False, "produit", 78, "Rose, parce que rien ne l'interdit.", None, {"betterave": 2}, 6, 1, "conserve"),
    "huile_tournesol": (huile_tournesol, "Huile de tournesol", "f", False, "produit", 150, "Du soleil en bouteille.", None, {"tournesol": 2}, 9, 1, "conserve"),
    "coulis_tomate": (coulis_tomate, "Coulis de tomate", "m", False, "produit", 105, "L'été, mis de côté pour plus tard.", None, {"tomate": 4}, 3, 1, "conserve"),
    "cornichons": (cornichons, "Cornichons d'Honoré", "m", True, "produit", 110, "Ils croquent plus fort que toi.", None, {"concombre": 3}, 5, 1, "conserve"),
    "conserve_soleil": (conserve_soleil, "Légumes au soleil", "m", True, "produit", 215, "Trois légumes en vacances dans un bocal.", None, {"aubergine": 1, "poivron": 2, "tomate": 2}, 8, 1, "conserve"),
    "tissu": (tissu, "Tissu de coton", "m", False, "produit", 160, "Doux comme un lundi annulé.", None, {"coton": 3}, 12, 1, "conserve"),
    "pop_corn": (pop_corn, "Pop-corn", "m", False, "plat", 90, "Il applaudit pendant qu'il cuit.", ["pied_leger", 180], {"mais": 2}, 4, 1, "conserve"),
    "chips": (chips, "Chips maison", "f", True, "plat", 95, "Impossible d'en manger une seule. Beaucoup ont essayé.", ["pied_leger", 180], {"pomme_de_terre": 4}, 4, 1, "conserve"),
    "jus_pasteque": (jus_pasteque, "Jus de pastèque", "m", False, "plat", 210, "Attention aux pépins. Aux vrais, hein.", ["pied_leger", 300], {"pasteque": 1, "citron": 1}, 10, 1, "conserve"),
    "veloute_poireau": (veloute_poireau, "Velouté de poireau", "m", False, "plat", 165, "Il tient chaud aux mains, puis à tout le reste.", ["patience", 240], {"poireau": 2, "pomme_de_terre": 1}, 6, 1, "cuisine"),
    "ratatouille": (ratatouille, "Ratatouille", "f", False, "plat", 230, "Tout le potager, assis en rond.", ["main_verte", 240], {"aubergine": 1, "poivron": 1, "tomate": 1, "oignon": 1}, 8, 1, "cuisine"),
    "chou_farci": (chou_farci, "Chou farci", "m", False, "plat", 170, "Il a l'air sage. C'est à l'intérieur que ça se passe.", ["patience", 240], {"chou": 1, "oignon": 1, "carotte": 1}, 6, 1, "cuisine"),
    "pizza": (pizza, "Pizza des voisins", "f", False, "plat", 270, "Coupée en huit. Il en manque déjà une.", ["bonne_etoile", 240], {"farine": 1, "coulis_tomate": 1, "poivron": 1}, 7, 1, "cuisine"),
    "gateau_carotte": (gateau_carotte, "Gâteau aux carottes", "m", False, "plat", 255, "Personne ne devine. Tout le monde en reprend.", ["bonne_etoile", 240], {"carotte": 3, "farine": 1, "sucre": 1}, 7, 1, "cuisine"),
    "tarte_fraise": (tarte_fraise, "Tarte aux fraises", "f", False, "plat", 270, "On mange d'abord celle du bord. C'est la règle.", ["main_verte", 240], {"fraise": 4, "farine": 1, "sucre": 1}, 7, 1, "cuisine"),
}
#  id: (forme, nom, prix, niveau, recette, description, colonnes, rangees, reglages, autres champs)
PARCELLES = {
    "parcelle_1": (parcelle_1, "Petit carré de terre", 45, 1, {"caillou": 5}, "Une seule plante, mais toute ton attention.", 1, 1, {}, dict(var=[])),
    "parcelle_2": (parcelle_2, "Parcelle de terre", 140, 1, {"bois": 3, "caillou": 3}, "Quatre plants, bien au chaud entre leurs planches.", 2, 2, {}, dict(var=V1)),
    "parcelle_rang": (parcelle_rang, "Rang de culture", 150, 3, {"bois": 3, "branche": 3}, "Quatre plants à la queue leu leu. Parfait le long d'un chemin.", 4, 1, {}, dict(var=V1)),
    "parcelle_bac": (parcelle_bac, "Bac surélevé", 190, 4, {"bois": 6, "minerai": 1}, "La terre y reste humide un jour de plus. Le dos remercie.", 2, 1, {"eau": 1, "haut": 0.27}, dict(var=V2)),
    "parcelle_3": (parcelle_3, "Grande parcelle", 340, 5, {"bois": 8, "caillou": 4}, "Neuf plants : de quoi nourrir l'île un jour de marché.", 3, 3, {}, dict(var=V1)),
    "parcelle_noire": (parcelle_noire, "Parcelle de terre noire", 420, 8, {"argile": 10, "engrais": 3}, "Une terre si riche que chaque plant donne un légume de plus.", 2, 2, {"riche": 1}, dict(var=[])),
    "parcelle_4": (parcelle_4, "Champ", 640, 9, {"bois": 10, "fibre": 8}, "Seize plants, et l'odeur de la terre après la pluie.", 4, 4, {}, dict(var=V1)),
    "parcelle_serre": (parcelle_serre, "Serre", 980, 12, {"minerai": 8, "cristal": 4, "bois": 6}, "Dedans, c'est toujours la bonne saison.", 3, 2, {"abri": 1}, dict(var=V2)),
    "parcelle_goutte": (parcelle_goutte, "Parcelle à goutte-à-goutte", 1250, 15, {"minerai": 10, "bois": 6, "cristal": 2}, "Elle s'arrose toute seule, goutte après goutte.", 3, 2, {"arrose": 1}, dict(var=V3)),
}
TABLE = ("table_jardinier", table_jardinier, "Table du jardinier", 220, 2, {"bois": 6, "caillou": 4}, "Un moulin, une presse, des bocaux. Le potager devient garde-manger.")


def ecrire(p, d): json.dump(d, open(p, "w"), ensure_ascii=False, indent=1)


def main(only=()):
    modeles = list(only) != ["fiches"]; D = os.path.join(ROOT, "data"); L = lambda n: json.load(open(os.path.join(D, n)))
    objets, cultures, recettes, meubles = L("objets.json"), L("cultures.json"), L("recettes.json"), L("meubles.json"); sac, champ, bois_ = {}, {}, {}
    for k, n in NIVEAUX.items(): cultures[k]["niv"] = n
    for k, (fn, nom, gen, plur, val, desc, gnom, gprix, gval, s, jours, n, soif, rep, saisons, niv, conseil) in LEGUMES.items():
        o = {"nom": nom, "type": "legume", "valeur": val, "mesh": k, "glb": "jardin", "desc": desc, "genre": gen, "mangeable": k not in ("coton", "tournesol", "oignon")}
        if plur: o["pluriel"] = True
        objets[k] = o; objets["graine_" + k] = {"nom": gnom, "type": "graine", "valeur": gval, "mesh": "graine_" + k, "glb": "jardin", "desc": "À semer dans une parcelle de terre.", "genre": "f", "prix": gprix, "pluriel": True, "culture": k}
        c = {"nom": nom, "jours": jours, "n": n, "soif": soif, "saisons": saisons, "conseil": conseil, "niv": niv, "glb": "jardin_plants"}
        if rep: c["repousse"] = rep
        cultures[k] = c
        if modeles:
            semer_(k); LEGER[0] = False; sac[k] = cfinish(fn()); sac["graine_" + k] = cfinish(sachet(fn, s))
            LEGER[0] = True; champ[k + "_jeune"] = cfinish(plant(k, False)); champ[k + "_mur"] = cfinish(plant(k, True)); LEGER[0] = False
    if modeles: semer_("herbes"); champ["herbes"] = cfinish(herbes())
    for k in objets:
        if objets[k].get("type") == "graine": objets[k]["desc"] = "À semer dans une parcelle de terre."
    for k, (fn, nom, gen, plur, typ, val, desc, eff, mat, niv, nb, lieu) in PRODUITS.items():
        o = {"nom": nom, "type": typ, "valeur": val, "mesh": k, "glb": "jardin", "desc": desc, "genre": gen, "mangeable": typ == "plat"}
        if plur: o["pluriel"] = True
        if eff: o["effet"] = eff
        objets[k] = o; recettes[k] = {"mat": mat, "niv": niv, "n": nb, "lieu": lieu}
        if modeles: semer_(k); sac[k] = cfinish(fn())
    F = meubles["objets"]
    for k, (fn, nom, prix, niv, mat, desc, nx, nz, regl, ex) in PARCELLES.items():
        d = dict(nom=nom, genre="f" if nom.split()[0] in ("Parcelle", "Grande", "Serre") else "m", cat="potager", lieu="dehors", style="", glb="jardin", parcelle=dict(nx=nx, nz=nz, **regl))
        if modeles: semer_(k); m = mfinish(fn()); bois_[k] = m; d["taille"], d["h"] = [nx + 0.22, nz + 0.22], measure(m)[1]
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=prix, niv=niv, recette=mat, desc=desc); d.update(ex); F[k] = d
    k, fn, nom, prix, niv, mat, desc = TABLE
    d = dict(nom=nom, genre="f", cat="potager", lieu="partout", style="", glb="jardin", action="conserve")
    if modeles: semer_(k); m = mfinish(fn()); bois_[k] = m; d["taille"], d["h"] = measure(m)
    else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
    d.update(prix=prix, niv=niv, recette=mat, desc=desc, var=V1); F[k] = d
    if modeles:
        for f, ms in (("jardin", sac), ("jardin_plants", champ), ("meubles_jardin", bois_)):
            st = save_static(os.path.join(ROOT, "assets/models/%s.glb" % f), ms); print(f, len(st), "modeles,", sum(st.values()), "triangles ; les plus lourds :", sorted(((v, k) for k, v in st.items()), reverse=True)[:4])
    ecrire(os.path.join(D, "objets.json"), objets); ecrire(os.path.join(D, "cultures.json"), cultures); ecrire(os.path.join(D, "recettes.json"), recettes); ecrire(os.path.join(D, "meubles.json"), meubles)
    print(len(LEGUMES), "legumes,", len(PRODUITS), "produits,", len(PARCELLES), "parcelles")


if __name__ == "__main__":
    main(sys.argv[1:])
