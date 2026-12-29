"""Ce que l'on rapporte du Monde des Nuages : cinq ressources rares, quelques douceurs, et les objets a poser que l'on en fait.

python3 tools/art/nuages_objets.py            tout refaire (modeles et fiches)
python3 tools/art/nuages_objets.py fiches     noms, prix, recettes et niveaux seulement
Sorties : assets/models/nuages_sac.glb, meubles_nuages.glb, data/objets|recettes|meubles.json
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jardin as J_  # noqa: E402
from jardin import *  # noqa: E402,F403
from jardin import B, Cy, Sp, Tu, Ex, St, La, H, put, assiette, bol, cfinish, mfinish, measure, semer_, rnd, cos, sin, PI, ROOT, WHITE, CREAM, GOLD  # noqa: E402
from meubles import round_poly, z2  # noqa: E402
from meshlib import T, S, Rx, Ry, Rz, save_static, F32, mixc  # noqa: E402
import nuages_decor as N_  # noqa: E402
from nuages_decor import coton, rayons, visage, ARC, PERLE, NACRE, OR, OR2, PARME, AURORE, AZUR  # noqa: E402


def nue(boules, h, tris, zone=1, k=0.10, c=None, plat_=None, glow=0.0):
    """Un nuage dans la matiere des meubles : la teinte vient de la zone, le dessous reste un peu lilas."""
    m = coton(boules, h, tris, k, plat_, "objet"); n = len(m.v); m.uv = np.zeros((n, 2), F32); m.uv2 = np.zeros((n, 2), F32); m.uv2[:, 0] = zone; m.uv2[:, 1] = glow
    y = m.v[:, 1]; t = np.clip((y - y.min()) / max(1e-6, y.max() - y.min()), 0, 1); m.c[:, :3] = (mixc(H("#D9CCF2"), WHITE, 0.25 + 0.75 * t) if c is None else np.tile(c, (n, 1)) * (0.90 + 0.10 * t[:, None])); return m


def anneau(n, R, y, r, ry=None, a0=0.0, z=1.0): return [(cos(a) * R, y, sin(a) * R * z, r, ry or r, r) for a in a0 + np.arange(n) * 2 * PI / n]


def petit_soleil(r, x, y, z, dort=False, zone=0):
    ms = [Sp(r, r, r * 0.92, 0, 0, 0, zone, OR if zone == 0 else None, 22, 16, glow=0.75)] + [m.transform(S(r / 0.62)) for m in visage(0.62, dort)] + [m.transform(S(r / 0.62)) for m in rayons(0.70, 12, 0.34, 0.24, 0.13, 0.07)]; return put(ms, x, y, z)


# --------------------------------------------------------------------------- objets de sac
def coton_nuage(): return [nue([(cos(a) * 0.040, 0.050, sin(a) * 0.034, 0.042, 0.036, 0.040) for a in np.arange(6) * PI / 3] + [(0, 0.066, 0, 0.052, 0.050, 0.050)], 0.0075, 420, 0, 0.022), St(0.020, 0.048, 0.078, 0.034, 0, OR, 0.008, M=Rx(-28) @ Ry(20), glow=1.0)]


def eclat_soleil():
    ms = []
    for i, (a, k, p) in enumerate(((0, 1.0, 0), (1.2, 0.66, 24), (3.3, 0.72, 24), (5.0, 0.56, 28))):
        g = La([(0, 0), (0.026, 0.012), (0.030, 0.060), (0.015, 0.108), (0, 0.128)], 0, 0, 0, 0, H(("#FFE08A", "#FFC75E", "#FFD36B", "#FFB84A")[i]), 6, glow=0.55); ms += put([g], cos(a) * 0.026 * (i > 0), 0, sin(a) * 0.026 * (i > 0), k, Ry(-np.degrees(a)) @ Rz(-p))
    return ms


def plume_aurore():
    P = [(0, 0), (0.016, 0.040), (0.030, 0.090), (0.031, 0.132), (0.020, 0.168), (0, 0.192), (-0.018, 0.160), (-0.026, 0.118), (-0.024, 0.076), (-0.012, 0.034)]; ms = []
    for i, (c, s, e) in enumerate(((H("#FF7DB4"), 1.0, 0.009), (H("#9A74F2"), 0.74, 0.013), (H("#48A6F7"), 0.46, 0.017))): ms.append(Ex([(x * s, y * (0.62 + 0.38 * s) + 0.006 * i) for x, y in P], e, 0, 0, 0, 0, c, 0.003, glow=0.10))
    ms.append(Tu([(0, -0.030, 0), (0.002, 0.060, 0.003), (0, 0.170, 0)], [0.0045, 0.0035, 0.0015], 0, PERLE, 5, n=7)); return [m.transform(Rz(-24) @ Rx(-16)) for m in ms]


def goutte_arc():
    out = []
    for i, c in enumerate(ARC):
        t0, t1 = i / 7, (i + 1) / 7; f = lambda t: 0.050 * np.sqrt(max(0.0, 1 - (2 * min(t * 1.55, 1.0) - 1) ** 2)) if t < 0.323 else 0.050 * (1 - ((t - 0.323) / 0.677) ** 1.35)
        out.append(La([(f(t) + 1e-4, t * 0.150) for t in np.linspace(t0, t1, 5)], 0, 0, 0, 0, c, 20, glow=0.22))
    return out + [Sp(0.010, 0.016, 0.006, -0.020, 0.070, 0.040, 0, WHITE, 8, 6, glow=0.8)]


def fil_lumiere():
    t = np.linspace(0, 1, 60); a = t * 2 * PI * 4.2; P = np.stack([np.cos(a) * (0.052 - 0.010 * np.sin(t * 9)), 0.030 + 0.050 * t + 0.010 * np.sin(a * 0.5), np.sin(a) * 0.046], -1); q = np.array([P[-1], P[-1] + [0.030, 0.026, 0.010], P[-1] + [0.062, 0.018, -0.010]])
    return [Tu(P, 0.0068, 0, H("#FFF1B0"), 6, n=110, glow=1.0), Tu(q, [0.0066, 0.0050, 0.0012], 0, H("#FFE08A"), 6, n=9, glow=1.0), St(0.016, 0.098, 0.106, 0.0, 0, OR, 0.007, glow=1.0)]


def graine_lumiere(): return [La([(0, 0), (0.034, 0.018), (0.048, 0.052), (0.040, 0.092), (0.016, 0.122), (0, 0.134)], 0, 0, 0, 0, H("#FFE9A0"), 18, glow=0.95), Tu([(0, 0.128, 0), (0.012, 0.150, 0), (0.030, 0.160, 0.004)], [0.005, 0.004, 0.002], 0, H("#BFF2D2"), 5, n=7)] + [St(0.013, cos(a) * 0.047, 0.056, sin(a) * 0.047, 0, WHITE, 0.006, M=Ry(90 - np.degrees(a)), glow=1.0) for a in (0.9, 2.2, 1.57)]


def barbe_nuage(): return [Cy(0.008, 0.007, 0.120, 0, 0, 0, 0, H("#F4E2C8"), 8), nue([(0, 0.150, 0, 0.066, 0.056, 0.062), (0.030, 0.180, 0.010, 0.050, 0.046, 0.048), (-0.032, 0.176, -0.006, 0.048, 0.044, 0.046), (0, 0.208, 0, 0.044, 0.038, 0.042)], 0.0085, 420, 0, 0.030, H("#FFC9DE")), St(0.016, 0.030, 0.205, 0.050, 0, OR, 0.007, glow=1.0)]
def sorbet_arc(): return [La([(0, 0), (0.036, 0.004), (0.010, 0.018), (0.009, 0.050), (0.052, 0.078), (0.060, 0.096), (0.055, 0.096), (0, 0.072)], 0, 0, 0, 0, H("#EAF4FF"), 20)] + [Sp(0.031, 0.029, 0.031, cos(a) * 0.026, 0.108, sin(a) * 0.026, 0, ARC[i], 12, 9) for i, a in ((0, 0.3), (2, 2.4), (4, 4.5))] + [Sp(0.028, 0.026, 0.028, 0, 0.142, 0, 0, ARC[6], 12, 9), St(0.013, 0.008, 0.176, 0.0, 0, OR, 0.006, glow=1.0)]
def brioche_soleil(): return assiette(0.105, c2="#F2B44A") + [Sp(0.062, 0.036, 0.062, 0, 0.040, 0, 0, H("#E9A54A"), 18, 10), Sp(0.030, 0.026, 0.030, 0, 0.076, 0, 0, H("#F0B45A"), 14, 9)] + [Sp(0.018, 0.012, 0.018, cos(a) * 0.066, 0.026, sin(a) * 0.066, 0, H("#F0B45A"), 9, 6) for a in np.arange(9) * 2 * PI / 9]
def the_nuages(): return bol("#A9D8FF", 0.100) + [La([(0, 0), (0.078, 0), (0, 0.003)], 0, 0.074, 0, 0, H("#E9C6F2"), 20), nue([(0.012, 0.090, 0.006, 0.030, 0.018, 0.026), (-0.020, 0.088, -0.010, 0.024, 0.015, 0.022), (0.030, 0.088, -0.016, 0.018, 0.013, 0.016)], 0.0065, 200, 0, 0.018)]


# --------------------------------------------------------------------------- objets a poser
def pouf_nuage(): return [nue(anneau(7, 0.200, 0.150, 0.150, 0.135) + [(0, 0.190, 0, 0.270, 0.130, 0.270)], 0.026, 620, 1, 0.06, None, 0.0), St(0.062, 0, 0.305, 0, 3, None, 0.016, M=Rx(-90), glow=0.5)]


def fauteuil_nuage():
    b = [(x * 0.30, 0.20, z * 0.24, 0.20, 0.18, 0.20) for x in (-1, 0, 1) for z in (-1, 1)] + [(0, 0.24, 0.02, 0.36, 0.13, 0.32)]; d = [(x, y, -0.27, r, r, r * 0.82) for x, y, r in ((-0.27, 0.50, 0.20), (0.27, 0.50, 0.20), (0, 0.62, 0.24), (-0.14, 0.78, 0.17), (0.15, 0.80, 0.18))]; a = [(s * 0.40, 0.42, z, 0.13, 0.12, 0.15) for s in (-1, 1) for z in (-0.08, 0.14)]
    return [nue(b + d + a, 0.034, 1200, 1, 0.08, None, 0.02), nue([(0, 0.385, 0.06, 0.27, 0.075, 0.25)], 0.030, 160, 3, 0.05)] + [St(0.050, x, y, -0.05, 2, None, 0.016, glow=0.6) for x, y in ((-0.16, 0.66), (0.18, 0.58))]


def canape_nuage():
    b = [(x, 0.20, z, 0.24, 0.18, 0.22) for x in np.linspace(-0.70, 0.70, 5) for z in (-0.20, 0.20)] + [(0, 0.24, 0.02, 0.82, 0.13, 0.32)]; d = [(x, 0.50 + 0.06 * cos(x * 5), -0.29, 0.23, 0.22, 0.17) for x in np.linspace(-0.68, 0.68, 5)] + [(x, 0.72 + 0.05 * sin(x * 7), -0.31, 0.20, 0.17, 0.15) for x in (-0.42, -0.05, 0.36)]; a = [(s * 0.84, 0.42, z, 0.14, 0.13, 0.16) for s in (-1, 1) for z in (-0.10, 0.14)]
    return [nue(b + d + a, 0.042, 1700, 1, 0.09, None, 0.02)] + [nue([(x, 0.385, 0.06, 0.37, 0.075, 0.25)], 0.034, 160, 3, 0.05) for x in (-0.37, 0.37)] + [m.transform(T(0.55, 0.56, -0.06) @ Rz(-12)) for m in [nue([(0, 0, 0, 0.15, 0.13, 0.06)], 0.022, 140, 2, 0.04), St(0.055, 0, 0, 0.065, 3, None, 0.012, glow=0.4)]]


def lit_nuage():
    b = [(x, 0.17, z, 0.24, 0.17, 0.26) for x in (-0.44, 0.0, 0.44) for z in np.linspace(-0.74, 0.74, 4)]; t = [(x, 0.62 + 0.16 * cos(x * 2.6), -0.92, 0.23, 0.24, 0.13) for x in np.linspace(-0.48, 0.48, 4)] + [(0, 0.96, -0.93, 0.28, 0.22, 0.13)]
    arc = [Tu([(cos(a) * r, 0.62 + sin(a) * r * 1.02, -0.99) for a in np.linspace(PI * 0.98, PI * 0.02, 15)], 0.030, 0, ARC[i * 2], 6, n=16, glow=0.12) for i, r in enumerate((0.72, 0.665, 0.61, 0.555))]
    return [nue(b + t, 0.046, 1700, 1, 0.10, None, 0.02), B(1.02, 0.13, 1.66, 0, 0.30, 0.03, 0, WHITE, r=0.05, seg=2), B(1.08, 0.10, 1.08, 0, 0.385, 0.32, 2, r=0.045, seg=2), B(1.10, 0.045, 0.16, 0, 0.455, -0.18, 3, r=0.02, seg=2), nue([(x, 0.49, -0.60, 0.20, 0.085, 0.14) for x in (-0.22, 0.22)], 0.028, 260, 0, 0.05)] + arc + [St(0.052, x, 0.485, z, 3, None, 0.012, M=Rx(-90), glow=0.5) for x, z in ((-0.30, 0.10), (0.24, 0.34), (-0.12, 0.62), (0.36, 0.72))]


def table_arc():
    ms = [La([(0, 0), (0.50, 0), (0.545, 0.020), (0.545, 0.038), (0.50, 0.052), (0, 0.052)], 0, 0.468, 0, 2, None, 32), La([(0.545, 0), (0.560, 0.012), (0.545, 0.026)], 0, 0.481, 0, 3, None, 32, glow=0.3)]
    for k in range(3):
        a = k * 2 * PI / 3 + PI / 6
        for i, r in enumerate((0.40, 0.355, 0.31)): ms.append(Tu([(cos(a) * (0.06 + r * (1 - cos(q))), 0.468 * sin(q) + 0.012, sin(a) * (0.06 + r * (1 - cos(q)))) for q in np.linspace(PI * 0.5, 0.03, 8)][::-1], 0.024, 0, ARC[i * 2 + (k == 1)], 6, n=12))
    return ms + [nue(anneau(5, 0.10, 0.06, 0.09, 0.065) + [(0, 0.08, 0, 0.12, 0.07, 0.12)], 0.022, 220, 1, 0.04, None, 0.0)]


def lampe_soleil():
    ms = [nue(anneau(6, 0.13, 0.06, 0.105, 0.075) + [(0, 0.08, 0, 0.15, 0.08, 0.15)], 0.022, 300, 1, 0.05, None, 0.0), Tu([(0, 0.08, 0), (0.05, 0.42, 0), (-0.03, 0.80, 0), (0, 1.06, 0)], 0.022, 2, None, 8, n=22)]; return ms + petit_soleil(0.170, 0, 1.24, 0)


def lanterne_nuage():
    ms = [La([(0.10, 0), (0.12, 0.014), (0.10, 0.034), (0, 0.036)], 0, 0, 0, 2, None, 18), nue(anneau(7, 0.115, 0.17, 0.082, 0.090) + [(0, 0.18, 0, 0.145, 0.130, 0.145), (0, 0.285, 0, 0.085, 0.060, 0.085)], 0.019, 460, 1, 0.04, None, 0.03, 0.55)]
    return ms + [Tu([(0, 0.33, 0), (0, 0.41, 0)], 0.010, 2, None, 6, n=3), Tu([(cos(a) * 0.055, 0.455 + sin(a) * 0.055, 0) for a in np.linspace(0, 2 * PI, 17)], 0.010, 2, None, 6, n=20)] + [St(0.032, 0, 0.18, 0.205, 3, None, 0.012, glow=1.0)]


def tapis_nuage():
    a = np.linspace(0, 2 * PI, 64, endpoint=False); R = 1.0 + 0.085 * np.abs(np.sin(a * 5)); P = np.stack([np.cos(a) * R * 1.05, np.sin(a) * R * 0.78], -1); ms = [Ex([tuple(p) for p in P], 0.036, 0, 0.0, 0, 1, bevel=0.014, M=Rx(-90)), Ex([tuple(p * 0.80) for p in P], 0.008, 0, 0.036, 0, 3, bevel=0.003, M=Rx(-90)), Ex([tuple(p * 0.70) for p in P], 0.006, 0, 0.043, 0, 1, bevel=0.002, M=Rx(-90))]
    return ms + [St(0.20, 0, 0.049, 0, 2, None, 0.008, M=Rx(-90))] + [St(0.07, x, 0.049, z, 2, None, 0.007, M=Rx(-90)) for x, z in ((-0.45, -0.22), (0.46, -0.20), (-0.40, 0.26), (0.42, 0.27))]


def guirlande_aurore():
    t = np.linspace(-1, 1, 25); P = np.stack([t * 0.78, 0.32 - 0.20 * (1 - t ** 2), 0.05 + 0 * t], -1); ms = [Tu(P, 0.012, 2, seg=6, n=40)]
    for i, u in enumerate(np.linspace(-0.88, 0.88, 7)):
        x, y = u * 0.78, 0.32 - 0.20 * (1 - u ** 2); L = 0.10 + 0.06 * (i % 3); ms.append(Tu([(x, y, 0.05), (x, y - L, 0.055)], 0.004, 2, seg=4, n=2))
        if i % 2: ms.append(St(0.056, x, y - L - 0.045, 0.055, 3, None, 0.020, glow=0.9))
        else: ms.append(nue([(x - 0.040, y - L - 0.030, 0.06, 0.042, 0.032, 0.032), (x + 0.040, y - L - 0.030, 0.06, 0.042, 0.032, 0.032), (x, y - L - 0.012, 0.06, 0.050, 0.042, 0.036)], 0.0115, 190, 1, 0.022))
    return ms


def mobile_etoiles():
    ms = [La([(0.20, 0), (0.22, 0.016), (0.18, 0.040), (0, 0.044)], 0, 0, 0, 2, None, 22), Tu([(0, 0.03, 0), (0, 1.30, 0), (0.05, 1.62, 0), (0.30, 1.74, 0)], 0.020, 2, None, 8, n=26)]; c = (0.30, 0)
    ms += [Tu([(c[0] + cos(a) * 0.30, 1.50, c[1] + sin(a) * 0.30) for a in np.linspace(0, 2 * PI, 25)], 0.010, 2, None, 6, n=30), Tu([(0.30, 1.74, 0), (0.30, 1.50, 0)], 0.005, 2, None, 4, n=2)] + [Tu([(0.30, 1.56, 0), (c[0] + cos(a) * 0.30, 1.50, sin(a) * 0.30)], 0.004, 2, None, 4, n=2) for a in np.arange(3) * 2 * PI / 3]
    for i in range(6):
        a = i * PI / 3; L = (0.22, 0.38, 0.30)[i % 3]; x, z = c[0] + cos(a) * 0.30, sin(a) * 0.30; ms.append(Tu([(x, 1.50, z), (x, 1.50 - L, z)], 0.0035, 2, None, 4, n=2)); ms += [St(0.070, x, 1.44 - L, z, 3, None, 0.024, M=Ry(i * 47), glow=0.9)] if i % 2 else [nue([(x - 0.035, 1.45 - L, z, 0.046, 0.038, 0.038), (x + 0.040, 1.45 - L, z, 0.046, 0.036, 0.038), (x, 1.47 - L, z, 0.056, 0.048, 0.044)], 0.013, 180, 1, 0.022)]
    return ms + put([z2(Sp(0.090, 0.090, 0.090, 0, 0, 0, 0, H("#FFF1C4"), 16, 11), 0, 0.9)], c[0], 1.18, 0)


def arche_arc():
    ms = [Tu([(cos(a) * r * 1.0, sin(a) * r * 1.16 + 0.02, 0) for a in np.linspace(PI, 0, 23)], 0.050, 0, ARC[i], 7, n=26, glow=0.10) for i, r in enumerate(np.linspace(1.14, 0.70, 7))]
    for s in (-1, 1): ms.append(nue([(s * 0.92 + cos(a) * 0.24, 0.13, sin(a) * 0.17, 0.17, 0.14, 0.16) for a in np.arange(6) * PI / 3] + [(s * 0.92, 0.26, 0, 0.22, 0.17, 0.18)], 0.032, 460, 1, 0.07, None, 0.0))
    return ms + [St(0.085, 0, 1.44, 0.0, 3, None, 0.035, glow=0.9)]


def fontaine_lumiere():
    ms = [nue(anneau(12, 0.80, 0.12, 0.20, 0.17) + [(0, 0.04, 0, 0.80, 0.10, 0.80)], 0.046, 1000, 1, 0.08, None, 0.0), La([(0, 0), (0.66, 0), (0.64, 0.012), (0, 0.014)], 0, 0.195, 0, 0, H("#FFF3C2"), 30, glow=0.85), La([(0.10, 0), (0.075, 0.24), (0.11, 0.42), (0.33, 0.50), (0.36, 0.55), (0.32, 0.55), (0, 0.50)], 0, 0.18, 0, 2, None, 22), La([(0, 0), (0.31, 0), (0, 0.006)], 0, 0.70, 0, 0, H("#FFF3C2"), 22, glow=0.9)]
    for k in range(7): a = k * 2 * PI / 7; ms.append(Tu([(cos(a) * 0.33, 0.70, sin(a) * 0.33), (cos(a) * 0.44, 0.64, sin(a) * 0.44), (cos(a) * 0.50, 0.42, sin(a) * 0.50), (cos(a) * 0.52, 0.21, sin(a) * 0.52)], [0.016, 0.020, 0.022, 0.026], 0, H("#FFEBA6"), 6, n=10, glow=1.0))
    return ms + petit_soleil(0.120, 0, 0.94, 0) + [St(0.055, cos(a) * 0.94, 0.20, sin(a) * 0.94, 3, None, 0.018, M=Ry(90 - np.degrees(a)), glow=0.7) for a in np.arange(6) * PI / 3 + 0.26]


def balancelle_nuage():
    ms = []
    for s in (-1, 1): ms += [Tu([(s * 0.86, 0.0, z), (s * 0.84, 0.86, z * 0.45), (s * 0.80, 1.52, 0)], 0.032, 2, None, 8, n=16) for z in (-0.46, 0.46)] + [Tu([(s * 0.60, 1.55, 0), (s * 0.60, 0.62, 0.0)], 0.009, 3, None, 5, n=3)]
    ms += [Tu([(-0.86, 1.52, 0), (0, 1.62, 0), (0.86, 1.52, 0)], 0.036, 2, None, 8, n=16)] + [nue([(x, 0.40, z, 0.22, 0.13, 0.17) for x in np.linspace(-0.50, 0.50, 4) for z in (-0.12, 0.12)] + [(x, 0.62, -0.22, 0.21, 0.19, 0.12) for x in np.linspace(-0.48, 0.48, 4)] + [(0.0, 0.78, -0.23, 0.25, 0.15, 0.11)], 0.034, 1100, 1, 0.07)]
    return ms + [nue([(0, 1.70, 0, 0.44, 0.14, 0.24), (-0.36, 1.64, 0, 0.30, 0.12, 0.20), (0.36, 1.64, 0, 0.30, 0.12, 0.20)], 0.036, 460, 1, 0.07)] + [St(0.050, x, 1.45, 0.05, 3, None, 0.016, glow=0.9) for x in (-0.36, 0.0, 0.36)]


def etagere_nuage():
    ms = [Tu([(s * 0.48, 0.05, -0.02), (s * 0.48, 1.42, -0.02)], 0.024, 2, None, 8, n=4) for s in (-1, 1)]
    for i, y in enumerate((0.10, 0.52, 0.94, 1.36)): ms += [B(1.04, 0.040, 0.34, 0, y, 0, 2, r=0.018, seg=1), nue([(x, y + 0.006, 0.150, 0.105, 0.052, 0.065) for x in np.linspace(-0.44, 0.44, 6)], 0.021, 300, 1, 0.032)]
    ms += [nue([(x, 1.46 + 0.05 * cos(x * 4), 0, 0.20, 0.13, 0.13) for x in np.linspace(-0.36, 0.36, 4)], 0.028, 340, 1, 0.06), St(0.075, 0, 1.50, 0.150, 3, None, 0.022, glow=0.8)]
    for x, y, h, c in ((-0.34, 0.56, 0.24, 3), (-0.27, 0.56, 0.27, 2), (-0.20, 0.56, 0.22, 1), (-0.13, 0.56, 0.25, 3), (0.20, 0.98, 0.25, 2), (0.27, 0.98, 0.22, 3), (0.34, 0.98, 0.26, 1)): ms.append(B(0.052, h, 0.19, x, y, -0.02, c, r=0.008))
    return ms + [Sp(0.085, 0.085, 0.085, 0.24, 0.645, 0.0, 0, H("#FFF1C4"), 14, 10, glow=0.8), La([(0, 0), (0.05, 0), (0.07, 0.07), (0.045, 0.14), (0.055, 0.16), (0, 0.16)], -0.24, 0.98, 0, 0, AZUR, 14), St(0.055, 0.0, 0.215, 0.02, 0, OR, 0.03, glow=0.6)]


def trone_soleil():
    ms = [nue([(x, 0.16, z, 0.20, 0.16, 0.20) for x in (-0.32, 0, 0.32) for z in (-0.22, 0.22)], 0.032, 520, 1, 0.08, None, 0.0), B(0.74, 0.14, 0.62, 0, 0.26, 0.02, 2, r=0.05, seg=2), nue([(0, 0.44, 0.04, 0.30, 0.075, 0.25)], 0.030, 160, 3, 0.05), La([(0, 0), (0.46, 0), (0.49, 0.035), (0.46, 0.07), (0, 0.075)], 0, 0.92, -0.30, 0, OR, 32, M=Rx(90), glow=0.35)]
    ms += [m.transform(T(0, 0.92, -0.262) @ S(0.62)) for m in visage(0.52, False)] + [m.transform(T(0, 0.92, -0.32) @ S(0.88)) for m in rayons(0.55, 16, 0.24, 0.15, 0.085, 0.06)]
    return ms + [m for s in (-1, 1) for m in (B(0.12, 0.09, 0.46, s * 0.40, 0.56, 0.02, 2, r=0.035, seg=2), Tu([(s * 0.40, 0.38, 0.20), (s * 0.40, 0.58, 0.20)], 0.032, 2, None, 7, n=3), St(0.055, s * 0.40, 0.605, 0.262, 3, None, 0.02, glow=0.7))]


def globe_nuages():
    ms = [La([(0, 0), (0.17, 0), (0.18, 0.030), (0.14, 0.075), (0.12, 0.10), (0, 0.10)], 0, 0, 0, 2, None, 24), Sp(0.165, 0.040, 0.165, 0, 0.115, 0, 0, WHITE, 20, 7), nue([(cos(a) * 0.085, 0.145, sin(a) * 0.085, 0.052, 0.034, 0.050) for a in np.arange(7) * 2 * PI / 7] + [(0, 0.155, 0, 0.075, 0.034, 0.075)], 0.0135, 320, 1, 0.026)]
    ms += [Tu([(cos(a) * r, 0.165 + sin(a) * r, -0.035) for a in np.linspace(PI, 0, 13)], 0.0062, 0, ARC[i * 2], 5, n=12, glow=0.25) for i, r in enumerate((0.112, 0.100, 0.088, 0.076))]
    for a in np.arange(8) * PI / 4: ms.append(Tu([(cos(a) * 0.172 * sin(q), 0.255 - 0.172 * cos(q), sin(a) * 0.172 * sin(q)) for q in np.linspace(0.62, PI - 0.02, 9)], 0.0035, 0, PERLE, 4, n=8))
    return ms + petit_soleil(0.034, 0, 0.235, 0.0) + [Sp(0.020, 0.020, 0.020, 0, 0.430, 0, 3, None, 10, 7, glow=0.4)]


def statue_baleine():
    a, b = N_.baleine(0.46, True); ms = []
    for m in a + b: q = m.copy(); q.mat = "objet"; ms.append(q.transform(T(0, 1.02, 0.02) @ Rx(-16)))
    for m in ms:
        if m.uv is None or len(m.uv) != len(m.v): m.uv = np.zeros((len(m.v), 2), F32)
        if getattr(m, "uv2", None) is None or len(m.uv2) != len(m.v): m.uv2 = np.zeros((len(m.v), 2), F32)
    return ms + [La([(0, 0), (0.40, 0), (0.42, 0.05), (0.34, 0.12), (0.30, 0.13), (0, 0.13)], 0, 0, 0, 2, None, 26), nue(anneau(7, 0.17, 0.24, 0.13, 0.12) + [(0, 0.38, -0.02, 0.16, 0.18, 0.16), (0.02, 0.58, 0.0, 0.11, 0.16, 0.11)], 0.028, 520, 1, 0.07)] + [St(0.050, 0, 0.075, 0.415, 3, None, 0.016, glow=0.7)]


def arbre(k, etoiles):
    """L'arbre de lumiere : la meme silhouette que les cotonniers, couvert de petites lumieres."""
    t_, c_ = N_.cotonnier(9, True); ms = []
    for m in t_: q = m.copy(); q.mat = "objet"; ms.append(q)
    f = c_.copy(); f.mat = "objet"; f.uv = np.zeros((len(f.v), 2), F32); f.uv2 = np.zeros((len(f.v), 2), F32); f.uv2[:, 1] = 0.30 + 0.28 * k; y = f.v[:, 1]; t = np.clip((y - y.min()) / (y.max() - y.min()), 0, 1); f.c[:, :3] = mixc(H("#FFC9A8"), H("#FFF6D0"), t); ms.append(f); r = np.random.default_rng(12)
    for i in range(etoiles):
        j = r.integers(len(f.v)); p = f.v[j] + f.n[j] * 0.05; ms.append(St(0.085, *p, 0, OR if i % 3 else H("#FFFFFF"), 0.03, M=Ry(r.uniform(0, 360)), glow=1.0)) if i % 2 else ms.append(Sp(0.050, 0.058, 0.050, *p, 0, [H("#FFE08A"), AURORE, AZUR][i % 3], 9, 7, glow=1.0))
    for m in ms:
        if getattr(m, "uv2", None) is None or len(m.uv2) != len(m.v): m.uv2 = np.zeros((len(m.v), 2), F32)
        if m.uv is None or len(m.uv) != len(m.v): m.uv = np.zeros((len(m.v), 2), F32)
        m.transform(S(k))
    return ms


def arbre_lumiere(): return arbre(1.25, 46)
def jeune_lumiere(): return arbre(0.62, 16)
def pousse_lumiere(): return [Tu([(0, 0, 0), (0.02, 0.14, 0), (0, 0.27, 0.01)], [0.016, 0.012, 0.008], 0, PERLE, 7, n=9)] + [m.transform(T(0, 0.17, 0) @ Ry(a) @ Rz(38)) for a in (0, 180) for m in [Sp(0.080, 0.012, 0.036, 0.085, 0, 0, 0, H("#BFF2D2"), 12, 5)]] + [Sp(0.050, 0.058, 0.050, 0, 0.315, 0.01, 0, H("#FFE9A0"), 14, 10, glow=1.0), Sp(0.13, 0.030, 0.13, 0, 0.006, 0, 0, H("#C9B6E8"), 14, 5)]


def livre_or():
    """Le livre d'or de l'ile, ouvert sur son pupitre de nuage : une plume, un ruban, et la signature de chacun."""
    ms = [nue(anneau(6, 0.155, 0.075, 0.105, 0.075) + [(0, 0.10, 0, 0.16, 0.085, 0.15)], 0.024, 320, 1, 0.05, None, 0.0), Tu([(0, 0.10, 0), (0, 0.42, 0.01), (0, 0.66, 0)], [0.040, 0.026, 0.034], 2, None, 9, n=9)]
    p = lambda m: m.transform(T(0, 0.745, 0.0) @ Rx(28))
    pl = [B(0.62, 0.028, 0.44, 0, -0.014, 0, 2, r=0.012, seg=1), B(0.62, 0.030, 0.030, 0, 0.012, 0.215, 2, r=0.010, seg=1), B(0.56, 0.016, 0.38, 0, 0.012, -0.004, 3, r=0.006, seg=1)]
    for s in (1, -1):
        pl.append(Ex([(s * 0.004, 0.020), (s * 0.05, 0.052), (s * 0.14, 0.058), (s * 0.262, 0.040), (s * 0.262, 0.022)][::s], 0.350, 0, 0, -0.004, 0, H("#FFF8E6"), bevel=0.003))
        for i in range(6): w = (0.150, 0.110, 0.165, 0.090, 0.140, 0.120)[i]; pl.append(B(w, 0.0022, 0.0085, s * (0.056 + w / 2), 0.0600 - 0.013 * (w > 0.13), -0.130 + 0.047 * i, 0, H(("#8F7EE6", "#F2849A", "#5FB3C9", "#F2A33D", "#63B98D", "#C98AD8")[(i + (s > 0) * 2) % 6]), r=0.001, seg=1))
    pl += [St(0.036, 0.165, 0.0535, 0.118, 0, OR, 0.006, glow=0.7).transform(T(0.165, 0.0535, 0.118) @ Rx(-90) @ T(-0.165, -0.0535, -0.118)), Tu([(0.0, 0.052, 0.170), (0.004, 0.034, 0.215), (-0.010, -0.070, 0.236)], 0.0075, 3, None, 5, n=8)]
    pl += [Tu([(0.215, 0.050, 0.030), (0.245, 0.150, -0.030), (0.300, 0.270, -0.070)], [0.004, 0.005, 0.003], 0, H("#FFFFFF"), 5, n=9)] + [Sp(0.020 - 0.0016 * i, 0.030, 0.006, 0.250 + 0.0115 * i, 0.165 + 0.024 * i, -0.036 - 0.009 * i, 1, None, 7, 5) for i in range(5)]
    return ms + [p(m) for m in pl] + [St(0.045, 0, 0.300, 0.036, 3, None, 0.016, glow=0.7)]


VN = [["#FFFFFF", "#FFD36B", "#FFC4DA"], ["#FFDDEA", "#C3AEF5", "#FFE08A"], ["#D8E9FF", "#8FB4F2", "#FFF0B8"], ["#E6DAFF", "#9A84E4", "#FFD0E8"], ["#FFEBCB", "#F2A65A", "#FFFFFF"]]
#  id: (forme, nom, genre, categorie, lieu, prix, niveau, materiaux, couleurs, description, champs en plus)
MEUBLES = {
    "pouf_nuage": (pouf_nuage, "Pouf nuage", "m", "assise", "partout", 620, 18, {"coton_nuage": 5}, VN, "On s'y assoit, et il réfléchit à ta place.", dict(rond=True, rayon=0.34, assise=[[0, 0, 0, 0.045]])),
    "lanterne_nuage": (lanterne_nuage, "Lanterne nuage", "f", "lumiere", "partout", 560, 18, {"coton_nuage": 3, "eclat_soleil": 1}, VN, "Un morceau de ciel qui a peur du noir.", dict(petit=True, rond=True, lum=[0, 0.25, 0, 1.0, 4.4, "#fff0d0"])),
    "tapis_nuee": (tapis_nuage, "Tapis des nuées", "m", "tapis", "partout", 780, 18, {"coton_nuage": 6, "fil_lumiere": 1}, VN, "Il ne vole pas. Il y pense.", dict(plat=True)),
    "guirlande_aurore": (guirlande_aurore, "Guirlande d'aurore", "f", "mur", "mur", 820, 18, {"coton_nuage": 3, "fil_lumiere": 2}, VN, "Sept petits riens au bout d'un fil. C'est déjà beaucoup.", dict(lum=[0, 0.15, 0.2, 0.7, 3.4, "#ffe8c0"])),
    "fauteuil_nuee": (fauteuil_nuage, "Fauteuil des nuées", "m", "assise", "partout", 1250, 18, {"coton_nuage": 9, "plume_aurore": 1}, VN, "Prévois un peu de temps pour en sortir.", dict(assise=[[0, 0.06, 0, 0.185]])),
    "table_arc": (table_arc, "Table arc-en-ciel", "f", "table", "partout", 1480, 19, {"goutte_arc": 2, "bois": 6}, VN, "Trois pieds, sept couleurs, aucune miette.", dict(rond=True, surface=0.52)),
    "lampe_soleil": (lampe_soleil, "Lampe petit soleil", "f", "lumiere", "partout", 1360, 19, {"eclat_soleil": 4, "fil_lumiere": 1}, VN, "Elle se couche quand tu te couches. Elle a insisté.", dict(rond=True, rayon=0.24, lum=[0, 1.25, 0.2, 1.5, 6.0, "#ffe6a0"], jour=1)),
    "mobile_etoiles": (mobile_etoiles, "Mobile de nuit claire", "m", "deco", "partout", 1420, 19, {"fil_lumiere": 3, "eclat_soleil": 2}, VN, "Il tourne quand on ne regarde pas.", dict(rond=True, rayon=0.30, lum=[0.3, 1.2, 0, 0.6, 3.6, "#fff0c0"])),
    "etagere_nuage": (etagere_nuage, "Étagère nuage", "f", "rangement", "partout", 1560, 19, {"coton_nuage": 6, "bois": 6, "plume_aurore": 1}, VN, "Les livres y font des rêves de livres.", {}),
    "canape_nuage": (canape_nuage, "Canapé nuage", "m", "assise", "partout", 2100, 19, {"coton_nuage": 14, "plume_aurore": 2}, VN, "Deux places, et une troisième pour ce que tu as sur le cœur.", dict(assise=[[-0.37, 0.06, 0, 0.185], [0.37, 0.06, 0, 0.185]])),
    "lit_nuage": (lit_nuage, "Lit nuage", "m", "lit", "dedans", 2800, 20, {"coton_nuage": 18, "goutte_arc": 2, "plume_aurore": 2}, VN, "On y dort au-dessus de tout.", dict(action="lit", lit=0.47)),
    "balancelle_nuage": (balancelle_nuage, "Balancelle nuage", "f", "assise", "dehors", 2600, 20, {"coton_nuage": 12, "fil_lumiere": 4, "bois": 6}, VN, "Elle grince une fois sur deux, par politesse.", dict(assise=[[-0.28, 0.02, 0, 0.23], [0.28, 0.02, 0, 0.23]])),
    "arche_arc": (arche_arc, "Arche arc-en-ciel", "f", "deco", "dehors", 3200, 20, {"goutte_arc": 7, "coton_nuage": 8}, VN, "On en sort toujours un peu plus léger qu'on n'y est entré.", dict(arche=0.60, lum=[0, 1.2, 0.2, 0.6, 4.0, "#ffe8f0"])),
    "fontaine_lumiere": (fontaine_lumiere, "Fontaine de lumière", "f", "deco", "dehors", 3800, 21, {"eclat_soleil": 10, "goutte_arc": 3, "coton_nuage": 8}, VN, "On n'y remplit pas son arrosoir. On y remplit ses poches de matin.", dict(rond=True, rayon=1.0, son="riviere", lum=[0, 0.7, 0, 1.6, 6.2, "#ffe9a8"], jour=1)),
    "trone_soleil": (trone_soleil, "Trône du Grand Soleil", "m", "assise", "partout", 0, 18, {}, VN, "Il te réchauffe le dos et les idées.", dict(exclu=True, assise=[[0, 0.06, 0, 0.25]], lum=[0, 1.0, 0.1, 1.0, 4.6, "#ffe6a0"])),
    "globe_nuages": (globe_nuages, "Globe des nuages", "m", "deco", "partout", 0, 18, {}, VN, "Si tu le secoues, quelqu'un, là-haut, met son chapeau.", dict(exclu=True, petit=True, rond=True, lum=[0, 0.25, 0, 0.5, 2.6, "#fff0c0"])),
    "statue_baleine": (statue_baleine, "Statue de la Grande Dormeuse", "f", "deco", "dehors", 0, 18, {}, VN, "Elle chante les nuits où personne n'écoute. Alors, tu écoutes.", dict(exclu=True, rond=True, rayon=0.46)),
    "pousse_lumiere": (pousse_lumiere, "Pousse de lumière", "f", "deco", "dehors", 0, 18, {}, [["#FFFFFF", "#FFFFFF", "#FFFFFF"]], "Elle a tout le temps. Elle vient d'arriver.", dict(exclu=True, rond=True, rayon=0.14, lum=[0, 0.4, 0, 0.7, 2.6, "#ffeeb0"])),
    "jeune_lumiere": (jeune_lumiere, "Jeune arbre de lumière", "m", "deco", "dehors", 0, 18, {}, [["#FFFFFF", "#FFFFFF", "#FFFFFF"]], "Il a déjà des idées, et une demi-douzaine d'étoiles.", dict(exclu=True, rond=True, rayon=0.20, lum=[0, 1.4, 0, 1.2, 4.6, "#ffe9a8"])),
    "arbre_lumiere": (arbre_lumiere, "Arbre de lumière", "m", "deco", "dehors", 0, 18, {}, [["#FFFFFF", "#FFFFFF", "#FFFFFF"]], "La nuit s'arrête poliment au bord de ses branches.", dict(exclu=True, rond=True, rayon=0.36, action="grande_nuit", lum=[0, 2.9, 0, 2.2, 9.0, "#ffe9a8"], jour=1)),
    "livre_or": (livre_or, "Livre d'or de l'île", "m", "deco", "partout", 0, 18, {}, VN, "Tout le monde a signé. Quelqu'un a signé deux fois.", dict(exclu=True, action="livre_or")),
}
#  id: (forme, nom, genre, pluriel, type, valeur, description, effet, recette)
SAC = {
    "coton_nuage": (coton_nuage, "Coton de nuage", "m", False, "matiere", 42, "Il ne pèse rien, et pourtant on le sent.", None, None),
    "eclat_soleil": (eclat_soleil, "Éclat de soleil", "m", False, "matiere", 85, "Encore tiède. Il était là-haut ce matin.", None, None),
    "plume_aurore": (plume_aurore, "Plume d'aurore", "f", False, "magie", 95, "Elle tombe vers le haut, si on la laisse faire.", None, None),
    "goutte_arc": (goutte_arc, "Goutte d'arc-en-ciel", "f", False, "magie", 180, "Sept couleurs qui se tiennent la main.", None, None),
    "fil_lumiere": (fil_lumiere, "Fil de lumière", "m", False, "magie", 140, "Ce qu'une étoile filante laisse derrière elle quand elle est pressée.", None, None),
    "graine_lumiere": (graine_lumiere, "Graine de lumière", "f", False, "tresor", 0, "Elle bat doucement, comme un tout petit cœur. À planter dehors, chez toi.", None, None),
    "barbe_nuage": (barbe_nuage, "Barbe à nuage", "f", False, "plat", 210, "Ça disparaît sur la langue, et ça reste dans la mémoire.", ["pied_leger", 360], ({"coton_nuage": 2, "sucre": 1}, 18, 1, "cuisine")),
    "sorbet_arc": (sorbet_arc, "Sorbet arc-en-ciel", "m", False, "plat", 420, "Une couleur par bouchée. Garde le violet pour la fin.", ["bonne_etoile", 480], ({"goutte_arc": 1, "fraise": 2, "sucre": 1}, 19, 1, "cuisine")),
    "brioche_soleil": (brioche_soleil, "Brioche du matin", "f", False, "plat", 260, "Dorée d'un côté, dorée de l'autre. Pas de mauvais côté.", ["main_verte", 420], ({"farine": 2, "oeuf": 2, "sucre": 1}, 18, 1, "cuisine")),
    "the_nuages": (the_nuages, "Infusion d'altitude", "f", False, "plat", 240, "On souffle dessus, et c'est elle qui soupire.", ["pied_leger", 420], ({"coton_nuage": 1, "miel": 1}, 18, 1, "cuisine")),
}


def main(only=()):
    seuls = [a for a in only if a != "fiches"]; modeles = "fiches" not in only; D = os.path.join(ROOT, "data"); L_ = lambda n: json.load(open(os.path.join(D, n)))
    objets, recettes, meubles = L_("objets.json"), L_("recettes.json"), L_("meubles.json"); sac, pose = {}, {}; F = meubles["objets"]
    for k, (fn, nom, gen, plur, typ, val, desc, eff, rec) in SAC.items():
        for i in (rec[0] if rec else {}): assert i in objets or i in SAC, i
        o = {"nom": nom, "type": typ, "valeur": val, "mesh": k, "glb": "nuages_sac", "desc": desc, "genre": gen, "mangeable": typ == "plat", "nuee": True}
        if plur: o["pluriel"] = True
        if eff: o["effet"] = eff
        objets[k] = o
        if rec: recettes[k] = {"mat": rec[0], "niv": rec[1], "n": rec[2], "lieu": rec[3]}
        if modeles: semer_(k); sac[k] = cfinish(fn())
    for k, (fn, nom, gen, cat, lieu, prix, niv, mat, var, desc, ex) in MEUBLES.items():
        for i in mat: assert i in objets, i
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="nuages")
        if modeles: semer_(k); m = mfinish(fn(), wall=lieu == "mur") if lieu == "mur" else mfinish(fn()); pose[k] = m; d["taille"], d["h"] = measure(m)
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=prix, niv=niv, recette=mat, desc=desc, var=var, nuee=True); d.update(ex); F[k] = d
    if modeles:
        for f, ms in (("nuages_sac", sac), ("meubles_nuages", pose)): st = save_static(os.path.join(ROOT, "assets/models/%s.glb" % f), ms); print(f, len(st), "modeles :", st)
    J_.ecrire(os.path.join(D, "objets.json"), objets); J_.ecrire(os.path.join(D, "recettes.json"), recettes); J_.ecrire(os.path.join(D, "meubles.json"), meubles); print(len(SAC), "objets de sac,", len(MEUBLES), "objets a poser")


if __name__ == "__main__":
    main(sys.argv[1:])
