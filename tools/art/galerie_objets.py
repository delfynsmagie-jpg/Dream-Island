"""Les meubles et les objets de collection de la Galerie des Merveilles.

python3 tools/art/galerie_objets.py            tout refaire (modeles et fiches)
python3 tools/art/galerie_objets.py fiches     noms et textes seulement
Sorties : assets/models/meubles_galerie.glb, data/meubles.json
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import jardin as J_  # noqa: E402
from jardin import *  # noqa: E402,F403
from jardin import B, Cy, Sp, Tu, Ex, St, La, H, mfinish, measure, semer_, PI, ROOT, WHITE, GOLD  # noqa: E402
from meshlib import T, S, Rx, Ry, Rz, save_static  # noqa: E402

OR, OR2, PERLE, BOIS, BOIS_F = H("#E9B44C"), H("#FFE08A"), H("#FFF4EC"), H("#C08A5E"), H("#7E5238")
NUIT_, VERT, VERT2, ROSE_ = H("#2A2C66"), H("#5FA552"), H("#7CC069"), H("#F58FA8")
sin, cos = np.sin, np.cos
_Tu = Tu


def Tu(path, r, zone=2, c=None, seg=6, n=None, **k):
    """Un tube toujours bien rond : entre peu de points, la courbe s'arrondit d'elle-meme."""
    if n is None and 3 <= len(path) <= 7: n = 6 * (len(path) - 1) + 1
    return _Tu(path, r, zone, c, seg, n=n, **k)


def lue(m, g): m.uv2[:, 1] = g; return m


def tous(ms, M): [m.transform(M) for m in ms]; return ms


def gemme(r, x, y, z, c, glow=0.7, M=None, n=8, zone=0): return lue(La([(0, -r * 1.15), (r, 0), (r * 0.60, r * 0.45), (0, r * 0.45)], 0, 0, 0, zone, H(c) if isinstance(c, str) else c, n, M=T(x, y, z) @ (M if M is not None else np.eye(4))), glow)


def cristal(r, h, x, y, z, zone=1, c=None, a=0.0, d=0.0, glow=0.55): return lue(La([(0, 0), (r * 0.8, 0), (r, h * 0.62), (0, h)], 0, 0, 0, zone, c, 6, M=T(x, y, z) @ Ry(np.degrees(d)) @ Rz(np.degrees(a))), glow)


# --- classiques ----------------------------------------------------------------------------------------------------------------------------

def canape_coquille():
    """Un canape dont le dossier est une coquille Saint-Jacques."""
    ms = [La([(0, 0), (0.92, 0), (0.98, 0.06), (0.98, 0.16), (0.90, 0.22), (0, 0.23)], 0, 0.10, 0.02, 1, None, 40, rz=0.52)]
    ms += [Sp(0.055, 0.055, 0.055, cos(a) * 0.80, 0.055, 0.02 + sin(a) * 0.42, 0, OR, 12, 8) for a in (0.5, PI - 0.5, PI + 0.5, -0.5)]
    n = 11
    for k in range(n):
        a = -1.12 + 2.24 * k / (n - 1); L = 0.80 - 0.13 * abs(a) ** 1.6; P = [(sin(a) * r * 1.22, 0.24 + cos(a) * r * 0.95, -0.24 - 0.20 * (r / 0.8) ** 1.4 + 0.07 * abs(sin(a))) for r in np.linspace(0.05, L, 7)]
        ms.append(Tu(P, [0.045 + 0.075 * t for t in np.linspace(0, 1, 7)], 1 if k % 2 == 0 else 2, None, 10))
    ms += [Sp(0.20, 0.10, 0.10, 0, 0.30, -0.24, 0, OR, 16, 10)]
    for s in (-1, 1): ms += [Tu([(s * 0.70, 0.30, -0.26), (s * 0.90, 0.42, -0.02), (s * 0.88, 0.40, 0.26), (s * 0.80, 0.32, 0.36)], [0.08, 0.10, 0.10, 0.07], 1, None, 11), Sp(0.055, 0.055, 0.055, s * 0.79, 0.33, 0.40, 0, PERLE, 12, 9)]
    return ms + [Sp(0.115, 0.115, 0.085, -0.46, 0.42, -0.06, 0, PERLE, 16, 12), Sp(0.115, 0.115, 0.085, 0.46, 0.42, -0.06, 3, None, 16, 12)]


def table_rosace():
    """Le plateau est une marqueterie : douze petales de bois, et une etoile de laiton."""
    ms = [La([(0, 0), (0.30, 0), (0.31, 0.025), (0.13, 0.07), (0.055, 0.15), (0.05, 0.34), (0.10, 0.42), (0.24, 0.45), (0, 0.45)], 0, 0, 0, 0, BOIS_F, 26), La([(0, 0.45), (0.52, 0.45), (0.54, 0.465), (0.54, 0.495), (0.52, 0.505), (0, 0.505)], 0, 0, 0, 0, BOIS, 44), La([(0.525, 0.455), (0.552, 0.47), (0.552, 0.49), (0.525, 0.505)], 0, 0, 0, 0, OR, 44)]
    for k in range(12): a = 2 * PI * k / 12; ms.append(La([(0, 0), (0.155, 0), (0.15, 0.006), (0, 0.007)], 0, 0, 0, 1 + k % 3, None, 18, rz=0.42, M=T(cos(a) * 0.30, 0.505, sin(a) * 0.30) @ Ry(-np.degrees(a))))
    return ms + [St(0.12, 0, 0, 0, 0, OR2, 0.010, M=T(0, 0.512, 0) @ Rx(-90))]


def chaise_papillon():
    """Deux ailes pour dossier. On se sent plus leger."""
    ms = [La([(0, 0), (0.215, 0), (0.225, 0.025), (0.20, 0.055), (0, 0.06)], 0, 0.40, 0.02, 1, None, 28)]
    for s in (-1, 1):
        for z in (-0.13, 0.17): ms.append(Tu([(s * 0.14, 0.41, z), (s * 0.165, 0.20, z * 1.1), (s * 0.19, 0.0, z * 1.25)], 0.018, 0, OR, 8))
        haut = [(0.015, 0.0), (0.05, 0.16), (0.16, 0.33), (0.27, 0.36), (0.32, 0.27), (0.27, 0.13), (0.14, 0.03)]; bas = [(0.015, 0.0), (0.12, 0.01), (0.22, -0.04), (0.23, -0.15), (0.14, -0.20), (0.04, -0.12)]
        for P, zz in ((haut, 1), (bas, 2)): ms.append(Ex([(x * s, y) for x, y in P][::s], 0.030, 0, 0.70, -0.185, zz, None, 0.010))
        ms += [Sp(0.040, 0.040, 0.012, s * 0.215, 0.955, -0.165, 3, None, 12, 8), Sp(0.026, 0.026, 0.012, s * 0.16, 0.63, -0.165, 3, None, 10, 7), Tu([(s * 0.02, 0.98, -0.18), (s * 0.055, 1.08, -0.18), (s * 0.10, 1.11, -0.17)], 0.008, 0, OR, 6), Sp(0.016, 0.016, 0.016, s * 0.10, 1.11, -0.17, 0, OR2, 8, 6)]
    return ms + [Tu([(0, 0.42, -0.17), (0, 0.70, -0.185), (0, 1.0, -0.18)], [0.022, 0.028, 0.018], 0, OR, 9)]


def etagere_lune():
    """Un croissant de lune, trois planches, et de quoi rever dessus."""
    P = [(cos(a) * 0.62, 0.70 + sin(a) * 0.62) for a in np.linspace(0.95, 2 * PI - 0.95, 30)] + [(0.16 + cos(a) * 0.47, 0.70 + sin(a) * 0.47) for a in np.linspace(2 * PI - 1.35, 1.35, 26)]
    ms = [Ex(P, 0.26, 0, 0, 0, 1, None, 0.03), La([(0, 0), (0.30, 0), (0.30, 0.035), (0, 0.05)], -0.05, 0, 0, 0, OR, 26, rz=0.55)]
    for y, x0, x1 in ((0.46, -0.30, 0.52), (0.76, -0.33, 0.58), (1.04, -0.26, 0.42)): ms.append(B(x1 - x0, 0.030, 0.24, (x0 + x1) / 2, y, 0, 2, None, r=0.008))
    ms += [St(0.075, 0.46, 1.23, 0.02, 0, OR2, 0.03), Tu([(0.46, 1.31, 0.02), (0.46, 1.36, 0.02), (0.30, 1.35, 0.02), (0.22, 1.27, 0.02)], 0.006, 0, OR, 5)]
    for k, (h, c) in enumerate(((0.19, "#C73E6B"), (0.16, "#5B9BE0"), (0.20, "#6CC29A"), (0.15, "#FFC94D"))): ms.append(B(0.045, h, 0.15, -0.12 + 0.052 * k, 0.49, 0, 0, H(c), r=0.006))
    ms += [Sp(0.075, 0.075, 0.075, 0.30, 0.565, 0, 3, None, 16, 12), La([(0, 0), (0.06, 0), (0.07, 0.07), (0.04, 0.12), (0, 0.12)], -0.10, 0.79, 0, 3, None, 16)] + [Sp(0.045, 0.04, 0.045, -0.10 + sin(k * 2.1) * 0.05, 0.95 + 0.03 * (k % 2), cos(k * 2.1) * 0.05, 0, VERT if k % 2 else VERT2, 9, 7) for k in range(5)]
    return ms + [B(0.16, 0.11, 0.13, 0.30, 0.79, 0, 0, H("#8F7EE6"), r=0.02), St(0.035, 0.30, 0.845, 0.07, 0, OR2, 0.01)]


def jardiniere_cygne():
    """Un cygne de pierre claire, le dos plein de fleurs."""
    ms = [La([(0, 0), (0.24, 0), (0.42, 0.08), (0.50, 0.24), (0.47, 0.36), (0.42, 0.36), (0.40, 0.28), (0, 0.27)], 0, 0, 0, 0, PERLE, 36, rx=1.25, rz=0.78), Tu([(0.50, 0.24, 0), (0.70, 0.42, 0), (0.70, 0.68, 0), (0.55, 0.86, 0), (0.62, 1.02, 0), (0.76, 1.00, 0)], [0.13, 0.10, 0.075, 0.066, 0.070, 0.066], 0, PERLE, 13), Sp(0.095, 0.085, 0.080, 0.755, 1.005, 0, 0, PERLE, 16, 12), Ex([(0, -0.028), (0.11, -0.012), (0, 0.030)], 0.05, 0.825, 0.99, 0, 0, H("#F0953E"), 0.010), Sp(0.030, 0.026, 0.040, 0.825, 1.018, 0, 0, NUIT_, 9, 7)]
    for s in (-1, 1):
        ms.append(Sp(0.014, 0.014, 0.010, 0.785, 1.035, s * 0.073, 0, NUIT_, 8, 6))
        for k in range(5): ms.append(Tu([(0.28 - 0.10 * k, 0.24 + 0.02 * k, s * 0.35), (0.02 - 0.13 * k, 0.36 + 0.035 * k, s * 0.40), (-0.26 - 0.10 * k, 0.40 + 0.055 * k, s * 0.33)], [0.050, 0.062, 0.018], 0, PERLE if k % 2 == 0 else H("#F2E4EA"), 9))
    ms += [Sp(0.47, 0.10, 0.27, -0.02, 0.32, 0, 0, H("#7A5A44"), 20, 8)]; rng = np.random.default_rng(4)
    for k in range(26):
        a, r = rng.random() * 2 * PI, np.sqrt(rng.random()); x, z = -0.04 + cos(a) * r * 0.42, sin(a) * r * 0.22; y = 0.46 + 0.10 * (1 - r) + 0.05 * rng.random(); ms.append(Tu([(x * 0.9, 0.34, z * 0.9), (x, y, z)], 0.008, 0, VERT, 5, n=2)); z_ = 1 + k % 3
        ms += [Sp(0.034, 0.018, 0.034, x + cos(t) * 0.034, y, z + sin(t) * 0.034, z_, None, 7, 5) for t in np.arange(5) * 2 * PI / 5 + k] + [Sp(0.020, 0.018, 0.020, x, y + 0.010, z, 0, OR2, 7, 5)]
    return ms + [Sp(0.075, 0.045, 0.075, -0.04 + cos(k * 1.3) * 0.36, 0.38, sin(k * 1.3) * 0.20, 0, VERT2 if k % 2 else VERT, 9, 6) for k in range(10)]


# --- rares ----------------------------------------------------------------------------------------------------------------------------------

def lampe_meduse():
    """Une meduse de verre au bout d'un fil d'or. Ses tentacules eclairent."""
    ms = [La([(0, 0), (0.22, 0), (0.225, 0.02), (0.18, 0.04), (0.03, 0.06), (0, 0.06)], -0.10, 0, 0, 0, OR, 28), Tu([(-0.10, 0.05, 0), (-0.26, 0.60, 0), (-0.24, 1.20, 0), (-0.02, 1.46, 0), (0.10, 1.34, 0), (0.10, 1.24, 0)], 0.016, 0, OR, 9)]
    ms += [lue(La([(0.0, 0.0), (0.12, 0.01), (0.205, 0.05), (0.225, 0.10), (0.19, 0.19), (0.11, 0.245), (0, 0.26)], 0.10, 0.99, 0, 1, None, 30), 0.85)] + [lue(Sp(0.034, 0.030, 0.034, 0.10 + sin(a) * 0.208, 1.035, cos(a) * 0.208, 2, None, 9, 7), 0.9) for a in np.arange(12) * PI / 6]
    for k in range(9):
        a, r, L = 2 * PI * k / 9, 0.14 if k % 2 else 0.08, 0.52 if k % 2 else 0.68; P = [(0.10 + sin(a + 0.5 * t) * r * (1 - 0.25 * t) + 0.028 * sin(7 * t + k), 1.0 - L * t, cos(a + 0.5 * t) * r * (1 - 0.25 * t) + 0.028 * cos(6 * t + k)) for t in np.linspace(0, 1, 9)]; ms.append(lue(Tu(P, np.linspace(0.016, 0.006, 9), 2 if k % 2 else 3, None, 7), 0.8))
    return ms


def vitrail_colibri():
    """Un vitrail rond : un colibri, une fleur, le soleil derriere."""
    ms = [La([(0.40, 0), (0.47, 0), (0.47, 0.05), (0.40, 0.05)], 0, 0, 0, 0, OR, 44, M=T(0, 0.47, -0.025) @ Rx(90)), lue(La([(0, 0), (0.41, 0), (0.41, 0.018), (0, 0.018)], 0, 0, 0, 1, None, 44, M=T(0, 0.47, -0.01) @ Rx(90)), 0.75)]
    for k in range(12): a = 2 * PI * k / 12; ms.append(lue(Ex([(0.13, -0.016), (0.40, -0.075), (0.40, 0.075), (0.13, 0.016)], 0.014, 0, 0, 0, 2 if k % 2 else 0, None if k % 2 else H("#FFE9A8"), 0.0, M=T(0, 0.47, 0.012) @ Rz(np.degrees(a))), 0.75))
    def plaque(P, zone, c=None, z=0.024): return [lue(Ex(P, 0.014, 0, 0, z, zone, c, 0.0), 0.7), Tu([(x, y, z + 0.008) for x, y in P + P[:1]], 0.0075, 0, H("#3A3448"), 5, n=len(P) * 4)]
    ms += plaque([(-0.10, 0.50), (0.04, 0.58), (0.14, 0.60), (0.16, 0.54), (0.08, 0.46), (-0.06, 0.40)], 0, H("#2FA98C")) + plaque([(0.14, 0.60), (0.20, 0.63), (0.23, 0.58), (0.16, 0.54)], 0, H("#F0567A"), 0.030) + plaque([(0.225, 0.605), (0.37, 0.60), (0.225, 0.59)], 0, H("#3A3448"), 0.028)
    ms += plaque([(-0.02, 0.55), (-0.20, 0.76), (-0.30, 0.79), (-0.22, 0.66), (-0.10, 0.51)], 0, H("#4FC3E8"), 0.034) + plaque([(-0.06, 0.40), (-0.24, 0.30), (-0.20, 0.27), (-0.02, 0.37)], 0, H("#1F7F78"), 0.030)
    ms += [Sp(0.011, 0.011, 0.006, 0.195, 0.595, 0.050, 0, NUIT_, 8, 6)]
    for t in np.arange(6) * PI / 3: ms.append(lue(Sp(0.055, 0.032, 0.010, 0.27 + cos(t) * 0.052, 0.30 + sin(t) * 0.052, 0.034, 3, None, 12, 8), 0.7))
    return ms + [lue(Sp(0.028, 0.028, 0.014, 0.27, 0.30, 0.040, 0, OR2, 10, 7), 0.8), Tu([(0.27, 0.27, 0.030), (0.22, 0.16, 0.030), (0.14, 0.09, 0.028)], 0.010, 0, H("#4F9A55"), 6)]


def plante_cristal():
    """Elle ne boit que la lumiere. Ses feuilles tintent quand on passe."""
    ms = [La([(0, 0), (0.14, 0), (0.19, 0.05), (0.21, 0.20), (0.18, 0.26), (0.20, 0.29), (0, 0.27)], 0, 0, 0, 2, None, 26), La([(0.185, 0.0), (0.216, 0.015), (0.216, 0.04), (0.185, 0.055)], 0, 0.225, 0, 0, OR, 26), Sp(0.17, 0.05, 0.17, 0, 0.27, 0, 0, H("#6A4E7E"), 16, 8)]
    rng = np.random.default_rng(12)
    for k in range(19): a = 2 * PI * k * 0.382; t = k / 18; ms.append(cristal(0.034 + 0.030 * (1 - t), 0.30 + 0.42 * (1 - t) ** 0.7, cos(a) * 0.10 * t, 0.27, sin(a) * 0.10 * t, 1 if k % 3 else 3, None, a=-(0.12 + 0.85 * t), d=-a, glow=0.55 + 0.25 * rng.random()))
    return ms + [gemme(0.032, cos(k * 2.0) * 0.13, 0.31, sin(k * 2.0) * 0.13, OR2, 0.8) for k in range(4)]


def lit_carrosse():
    """Un lit dans un carrosse. Les roues ne roulent que la nuit."""
    ms = [B(1.16, 0.20, 1.94, 0, 0.24, 0, 1, None, r=0.07), B(1.20, 0.06, 1.98, 0, 0.22, 0, 0, OR, r=0.02), B(1.02, 0.15, 1.72, 0, 0.42, 0.02, 0, PERLE, r=0.06), B(1.08, 0.10, 1.10, 0, 0.51, 0.34, 2, None, r=0.05), B(1.08, 0.05, 0.18, 0, 0.60, -0.16, 0, PERLE, r=0.02)]
    ms += [Sp(0.23, 0.10, 0.15, s * 0.25, 0.62, -0.66, 0, PERLE, 18, 12) for s in (-1, 1)]
    for s in (-1, 1):
        for z, r in ((-0.66, 0.30), (0.68, 0.24)):
            M = T(s * 0.66, r, z) @ Ry(90); ms += tous([Tu([(cos(a) * r * 0.93, sin(a) * r * 0.93, 0) for a in np.linspace(0, 2 * PI, 33)], 0.028, 0, OR, 8, caps=False), Sp(0.055, 0.055, 0.045, 0, 0, 0, 0, OR2, 12, 8)] + [Tu([(0, 0, 0), (cos(a) * r * 0.9, sin(a) * r * 0.9, 0)], 0.013, 0, OR, 6, n=2) for a in np.arange(8) * PI / 4], M)
    # la capote : des cotes de citrouille, ouverte devant
    n = 9
    for k in range(n):
        a = -1.42 + 2.84 * k / (n - 1); P = [(sin(a) * 0.62 * sin(t) ** 0.55, 0.44 + 1.20 * sin(t * 0.5), -0.98 + 0.98 * (1 - cos(t * 0.86)) * cos(a) ** 0.35 * 0.72) for t in np.linspace(0.10, PI * 0.93, 13)]; ms.append(Tu(P, [0.06 + 0.075 * sin(PI * t) for t in np.linspace(0.05, 0.98, 13)], 1 if k % 2 == 0 else 2, None, 10))
    ms += [B(1.10, 0.86, 0.08, 0, 0.36, -0.98, 1, None, r=0.05), Tu([(-0.62, 0.46, -0.10), (-0.60, 1.10, -0.12), (0, 1.62, -0.14), (0.60, 1.10, -0.12), (0.62, 0.46, -0.10)], 0.040, 0, OR, 9, n=26)]
    ms += [Tu([(0, 1.62, -0.30), (0.03, 1.74, -0.32), (0.10, 1.80, -0.34)], [0.035, 0.028, 0.015], 0, VERT, 8), lue(Sp(0.07, 0.085, 0.07, 0.70, 1.10, -0.08, 0, H("#FFE7A6"), 12, 9), 0.9), lue(Sp(0.07, 0.085, 0.07, -0.70, 1.10, -0.08, 0, H("#FFE7A6"), 12, 9), 0.9)]
    return ms + [Sp(0.045, 0.045, 0.045, s * 0.70, 1.21, -0.08, 0, OR, 10, 7) for s in (-1, 1)] + [St(0.13, 0, 0.30, 1.0, 0, OR2, 0.04)]


# --- epiques ----------------------------------------------------------------------------------------------------------------------------------

def bocal_galaxie():
    """Une galaxie dans un bocal. Elle tourne ; on ne sait pas ce qu'elle mange."""
    ms = [La([(0, 0), (0.24, 0), (0.25, 0.03), (0.17, 0.06), (0.13, 0.12), (0.20, 0.17), (0, 0.17)], 0, 0, 0, 0, NUIT_, 30), La([(0.195, 0), (0.225, 0.012), (0.225, 0.034), (0.195, 0.045)], 0, 0.145, 0, 0, OR, 30), La([(0.13, 0), (0.175, 0.0), (0.18, 0.035), (0.13, 0.05)], 0, 0.72, 0, 0, OR, 26), La([(0, 0), (0.14, 0), (0.14, 0.05), (0.05, 0.085), (0, 0.085)], 0, 0.745, 0, 0, H("#B98A5E"), 22)]
    return ms + [gemme(0.030, sin(a) * 0.235, 0.028, cos(a) * 0.235, c, 0.7, Ry(np.degrees(a)) @ Rx(90)) for a, c in zip(np.arange(6) * PI / 3, ("#F0567A", "#4FC3E8", "#8F7EE6", "#5FD0A8", "#FFB23F", "#F58FD0"))]


def coeur_galaxie():
    """Le tourbillon : deux bras d'etoiles autour d'un coeur de lumiere."""
    ms = [lue(Sp(0.070, 0.050, 0.070, 0, 0, 0, 0, H("#FFF0C4"), 14, 10), 1.0)]; rng = np.random.default_rng(3); C = ("#FFFFFF", "#9FE0FF", "#F7A8E0", "#FFE08A", "#B9A2FF")
    for s in (0, PI):
        for k in range(34): t = k / 33; a = s + t * 4.6; r = 0.045 + 0.150 * t; j = 0.020 * t; ms.append(lue(Sp(0.0165 * (1.15 - 0.55 * t), 0.0165 * (1.15 - 0.55 * t), 0.0165 * (1.15 - 0.55 * t), cos(a) * r + rng.normal() * j, rng.normal() * 0.010 * (1 - 0.4 * t), sin(a) * r + rng.normal() * j, 1 if k % 4 == 1 else 0, None if k % 4 == 1 else H(C[k % 5]), 6, 5), 1.0))
    return ms


def cheminee_dragon():
    """Un dragon endormi garde le feu. C'est lui qui l'allume."""
    pierre, p2 = H("#8D86A6"), H("#A8A1C0"); ms = [B(1.36, 0.08, 0.62, 0, 0, 0.02, 0, H("#6E678A"), r=0.03)] + [B(0.26, 0.92, 0.42, s * 0.52, 0.08, 0, 0, pierre, r=0.05) for s in (-1, 1)] + [B(1.34, 0.12, 0.54, 0, 1.0, 0.0, 0, p2, r=0.04), B(1.06, 0.92, 0.06, 0, 0.08, -0.18, 0, H("#4A4460"), r=0.0)]
    for s in (-1, 1): ms += [B(0.27, 0.13, 0.43, s * 0.52, 0.12 + 0.30 * k, 0, 0, p2, r=0.04) for k in range(3)]
    # la tete, au-dessus du foyer : museau, cornes, paupieres closes
    ms += [Sp(0.30, 0.20, 0.20, 0, 0.92, 0.16, 1, None, 24, 16), Sp(0.20, 0.13, 0.17, 0, 0.83, 0.33, 1, None, 22, 14), Sp(0.15, 0.045, 0.12, 0, 0.76, 0.35, 2, None, 18, 10)]
    for s in (-1, 1):
        ms += [Tu([(s * 0.17, 1.02, 0.10), (s * 0.30, 1.18, 0.02), (s * 0.28, 1.36, 0.06), (s * 0.20, 1.44, 0.12)], [0.055, 0.045, 0.026, 0.008], 3, None, 10), Sp(0.034, 0.030, 0.026, s * 0.075, 0.875, 0.475, 1, None, 11, 8), Sp(0.014, 0.012, 0.012, s * 0.080, 0.880, 0.497, 0, H("#4A2A3A"), 8, 6)]
        ms += [Tu([(s * 0.115 + cos(a) * 0.055 * s, 0.965 + sin(a) * 0.030, 0.332 - 0.02 * cos(a)) for a in np.linspace(PI, 2 * PI, 9)], 0.010, 0, H("#4A2A3A"), 6)]
        ms += [Ex([(0, 0), (0.17 * s, 0.05), (0.13 * s, -0.09)][::s], 0.03, s * 0.26, 0.95, 0.12, 2, None, 0.01)] + [Ex([(-0.018, 0), (0.018, 0), (0, -0.045)], 0.02, s * x, 0.775, 0.45 - x * 0.3, 0, PERLE, 0.004) for x in (0.05, 0.11)]
        # une aile repliee sur chaque pilier
        ms += [Tu([(s * 0.60, 1.06, 0.12), (s * 0.70, 1.36, 0.06), (s * 0.62, 1.52, 0.02)], [0.036, 0.028, 0.012], 1, None, 8), Ex([(0, 0), (0.09 * s, 0.32), (0.02 * s, 0.46), (-0.16 * s, 0.24), (-0.20 * s, 0.02)][::s], 0.030, s * 0.61, 1.07, 0.10, 2, None, 0.008)]
    ms += [Ex([(-0.045, 0), (0.045, 0), (0, 0.11)], 0.04, 0, 1.07 + 0.02 * k, 0.17 - 0.10 * k, 3, None, 0.01) for k in range(3)]
    # les buches et la braise
    return ms + [Cy(0.055, 0.055, 0.62, 0, 0, 0, 0, BOIS_F, 11, M=T(-0.30, 0.17, y) @ Rz(-90)) for y in (-0.02, 0.10)] + [lue(Sp(0.24, 0.045, 0.13, 0, 0.10, 0.04, 0, H("#FF8A3A"), 16, 8), 1.0)]


def arbre_lanternes():
    """Un vieil arbre tout tordu, avec des lanternes a la place des fruits."""
    ms = [Tu([(0, 0, 0), (0.06, 0.45, 0.02), (-0.10, 0.95, 0.0), (0.05, 1.42, -0.02)], [0.24, 0.155, 0.135, 0.10], 0, BOIS_F, 14)] + [Tu([(0, 0.10, 0), (cos(a) * 0.24, 0.05, sin(a) * 0.24), (cos(a) * 0.46, -0.01, sin(a) * 0.46)], [0.09, 0.062, 0.02], 0, BOIS_F, 9) for a in np.arange(6) * PI / 3 + 0.3]
    BR = []
    for k in range(6): a = PI / 3 * k + 0.2; h = 1.05 + 0.12 * (k % 3); e = (cos(a) * 0.86, h + 0.62, sin(a) * 0.86); ms.append(Tu([(0.0, h, 0.0), (cos(a) * 0.36, h + 0.34, sin(a) * 0.36), e], [0.085, 0.056, 0.026], 0, BOIS_F, 9)); BR.append(e)
    for k, (x, y, z) in enumerate(BR + [(0.0, 2.05, 0.0)]):
        for q in range(4): t = 2 * PI * q / 4 + k; r = 0.26 + 0.06 * ((k + q) % 2); ms.append(Sp(r, r * 0.74, r, x + cos(t) * 0.20, y + 0.12 + 0.07 * (q % 2), z + sin(t) * 0.20, 1 if (k + q) % 3 else 2, None, 14, 10))
    for k, (x, y, z) in enumerate(BR):
        for q, (d, L) in enumerate(((0.05, 0.42), (-0.24, 0.62))):
            px, pz = x * (1 + d), z * (1 + d); py = y - 0.02 - L; ms += [Tu([(px, y + 0.02, pz), (px, py + 0.16, pz)], 0.006, 0, OR, 5, n=2), lue(Sp(0.095, 0.115, 0.095, px, py + 0.04, pz, 0, H(("#FFD98A", "#FFB48A", "#FFE7A6", "#F7A8C4")[(k + q) % 4]), 14, 10), 0.95), La([(0, 0), (0.055, 0), (0.055, 0.02), (0, 0.03)], px, py + 0.145, pz, 0, OR, 12), La([(0, 0), (0.050, 0), (0.050, 0.02), (0, 0.02)], px, py - 0.085, pz, 0, OR, 12)]
    return ms + [Sp(0.10, 0.06, 0.10, 0.14, 0.62, 0.10, 0, VERT2, 10, 7), Sp(0.03, 0.045, 0.03, -0.17, 0.98, 0.06, 0, H("#C73E6B"), 8, 6)]


def automate_lune():
    """Le socle de l'automate : on le remonte une fois par siecle."""
    ms = [La([(0, 0), (0.30, 0), (0.31, 0.03), (0.26, 0.06), (0.25, 0.20), (0.29, 0.24), (0.29, 0.27), (0, 0.27)], 0, 0, 0, 1, None, 34), La([(0.245, 0), (0.275, 0.01), (0.275, 0.03), (0.245, 0.04)], 0, 0.055, 0, 0, OR, 34), La([(0.285, 0), (0.31, 0.01), (0.31, 0.025), (0.285, 0.035)], 0, 0.238, 0, 0, OR, 34), Cy(0.022, 0.026, 0.56, 0, 0.27, 0, 0, OR, 12)]
    ms += [St(0.030, sin(a) * 0.262, 0.13, cos(a) * 0.262, 0, OR2, 0.010, M=Ry(0)) for a in (0.0,)] + [lue(Sp(0.020, 0.020, 0.012, sin(a) * 0.256, 0.13, cos(a) * 0.256, 0, H("#FFF0C4"), 9, 7), 0.8) for a in np.arange(8) * PI / 4 + 0.39]
    return ms + tous([Tu([(-0.045, 0, 0), (0.045, 0, 0)], 0.010, 0, OR, 7, n=2), Tu([(0, 0, 0), (0, 0, -0.06)], 0.010, 0, OR, 7, n=2), Sp(0.026, 0.026, 0.012, -0.055, 0, 0, 0, OR, 10, 7), Sp(0.026, 0.026, 0.012, 0.055, 0, 0, 0, OR, 10, 7)], T(0.33, 0.13, 0) @ Ry(90))


def ronde_lune():
    """Ce qui tourne : la lune, le soleil, et trois planetes au bout de leurs tiges."""
    P = [(cos(a) * 0.150, sin(a) * 0.150) for a in np.linspace(0.9, 2 * PI - 0.9, 24)] + [(0.045 + cos(a) * 0.118, sin(a) * 0.118) for a in np.linspace(2 * PI - 1.25, 1.25, 20)]
    ms = [lue(Ex(P, 0.055, 0, 0.17, 0, 0, OR2, 0.012), 0.35), Sp(0.036, 0.036, 0.036, 0, 0, 0, 0, OR, 12, 9), Cy(0.012, 0.012, 0.06, 0, 0, 0, 0, OR, 8), Sp(0.010, 0.010, 0.006, -0.105, 0.20, 0.030, 0, NUIT_, 7, 5)]
    for a, L, y, r, c in ((0.0, 0.34, 0.02, 0.066, "#F7A24B"), (2.1, 0.27, 0.06, 0.040, "#5B9BE0"), (4.2, 0.30, -0.03, 0.048, "#C73E6B")):
        x, z = cos(a) * L, sin(a) * L; ms += [Tu([(0, 0, 0), (x * 0.5, y - 0.035, z * 0.5), (x, y, z)], 0.009, 0, OR, 6), Sp(r, r, r, x, y + 0.03, z, 0, H(c), 16, 12)]
        if r > 0.06: ms += [Ex([(-0.016, r * 0.9), (0.016, r * 0.9), (0, r * 1.5)], 0.012, 0, 0, 0, 0, OR2, 0.002, M=T(x, y + 0.03, z) @ Ry(-np.degrees(a)) @ Rz(np.degrees(t))) for t in np.arange(10) * PI / 5]
        if 0.045 < r < 0.05: ms.append(La([(r * 1.25, 0), (r * 1.75, 0), (r * 1.75, 0.006), (r * 1.25, 0.006)], 0, 0, 0, 0, OR2, 26, M=T(x, y + 0.03, z) @ Rz(22)))
    return ms


# --- legendaires --------------------------------------------------------------------------------------------------------------------------------

def fontaine_etoiles():
    """Il n'y coule pas de l'eau, mais de la lumiere."""
    ms = [La([(0, 0), (0.98, 0), (1.02, 0.06), (0.98, 0.26), (1.04, 0.32), (1.02, 0.39), (0.90, 0.39), (0.86, 0.30), (0, 0.29)], 0, 0, 0, 0, PERLE, 48), La([(0.985, 0), (1.035, 0.015), (1.035, 0.045), (0.985, 0.06)], 0, 0.30, 0, 0, OR, 48), lue(La([(0, 0), (0.875, 0), (0.875, 0.012), (0, 0.016)], 0, 0.325, 0, 1, None, 44), 0.9)]
    ms += [La([(0, 0.29), (0.20, 0.29), (0.15, 0.40), (0.10, 0.62), (0.12, 0.74), (0.44, 0.86), (0.50, 0.92), (0.47, 0.95), (0.40, 0.90), (0, 0.88)], 0, 0, 0, 0, PERLE, 40), La([(0.475, 0), (0.515, 0.012), (0.515, 0.032), (0.475, 0.045)], 0, 0.905, 0, 0, OR, 40), lue(La([(0, 0), (0.43, 0), (0.43, 0.010), (0, 0.014)], 0, 0.915, 0, 1, None, 36), 0.95)]
    ms += [La([(0, 0.88), (0.09, 0.88), (0.06, 1.02), (0.05, 1.22), (0.10, 1.30), (0, 1.33)], 0, 0, 0, 0, OR, 24), lue(St(0.27, 0, 1.54, 0, 0, OR2, 0.09), 1.0)]
    for k in range(8):
        a = PI / 4 * k; ms.append(gemme(0.070, sin(a) * 1.005, 0.165, cos(a) * 1.005, ("#F0567A", "#4FC3E8", "#8F7EE6", "#5FD0A8")[k % 4], 0.7, Ry(np.degrees(a)) @ Rx(90)))
        ms.append(lue(Tu([(sin(a) * (0.46 + 0.20 * t), 0.93 + 0.16 * t * (1 - t) * 4 * 0.4 - 0.60 * t ** 2, cos(a) * (0.46 + 0.20 * t)) for t in np.linspace(0, 1, 9)], np.linspace(0.020, 0.030, 9), 2, None, 7), 0.95))
    for a in np.arange(4) * PI / 2 + PI / 4: ms += [Sp(0.10, 0.075, 0.13, sin(a) * 0.62, 0.36, cos(a) * 0.62, 0, H("#6DB35C"), 12, 7)] + [lue(Sp(0.040, 0.070, 0.022, sin(a) * 0.62 + sin(t) * 0.045, 0.43, cos(a) * 0.62 + cos(t) * 0.045, 3, None, 9, 7), 0.55) for t in np.arange(6) * PI / 3]
    return ms


def piano_aurore():
    """Un piano de cristal. Chaque touche a une couleur, et chaque couleur a une note."""
    P = [(-0.78, -0.42), (0.78, -0.42), (0.78, 0.02), (0.62, 0.34), (0.40, 0.46), (0.22, 0.72), (-0.06, 0.92), (-0.46, 0.92), (-0.78, 0.66)]
    ms = [lue(Ex([(x, y) for x, y in P], 0.22, 0, 0, 0, 1, None, 0.03, M=T(0, 0.72, 0) @ Rx(-90)), 0.18), Ex([(x * 1.03, y * 1.03 + 0.004) for x, y in P], 0.035, 0, 0, 0, 0, OR, 0.010, M=T(0, 0.60, 0) @ Rx(-90)), Ex([(x * 0.93, y * 0.90 + 0.03) for x, y in P], 0.020, 0, 0, 0, 0, OR2, 0.0, M=T(0, 0.835, 0) @ Rx(-90))]
    # le couvercle ouvert, comme une aile
    ms += tous([lue(Ex([(x, y) for x, y in P[2:]] + [(-0.78, 0.0)], 0.030, 0, 0, 0, 2, None, 0.008, M=Rx(-90)), 0.35)], T(-0.78, 0.86, 0) @ Rz(38) @ T(0.78, 0, 0)) + [Tu([(0.42, 0.84, -0.26), (0.28, 1.50, -0.26)], 0.014, 0, OR, 7, n=2)]
    ms += [La([(0, 0), (0.05, 0), (0.035, 0.06), (0.045, 0.34), (0.075, 0.56), (0, 0.58)], x, 0, z, 0, OR, 14) for x, z in ((-0.62, 0.26), (0.62, 0.26), (-0.36, -0.72))]
    # le clavier arc-en-ciel et son pupitre
    ms += [B(1.44, 0.07, 0.24, 0, 0.70, 0.52, 1, None, r=0.02), B(1.48, 0.03, 0.27, 0, 0.67, 0.52, 0, OR, r=0.01)]; C = ("#F0567A", "#F7954B", "#FFD45E", "#6CD08F", "#4FC3E8", "#6F86F0", "#B07CF0")
    ms += [lue(B(0.085, 0.030, 0.19, -0.63 + 0.090 * k, 0.765, 0.535, 0, H(C[k % 7]), r=0.006), 0.75) for k in range(15)] + [B(0.045, 0.030, 0.11, -0.585 + 0.090 * k, 0.792, 0.49, 0, NUIT_, r=0.006) for k in range(14) if k % 7 not in (2, 6)]
    ms += tous([lue(Ex([(-0.30, 0), (0.30, 0), (0.34, 0.24), (0.0, 0.30), (-0.34, 0.24)], 0.018, 0, 0, 0, 2, None, 0.004), 0.4), St(0.06, 0, 0.14, 0.014, 0, OR2, 0.012)], T(0, 0.86, 0.34) @ Rx(-14))
    # le tabouret
    return ms + [La([(0, 0), (0.17, 0), (0.18, 0.02), (0.05, 0.05), (0.04, 0.36), (0.10, 0.42), (0, 0.42)], 0, 0, 1.02, 0, OR, 20), La([(0, 0), (0.20, 0), (0.215, 0.03), (0.19, 0.075), (0, 0.085)], 0, 0.42, 1.02, 3, None, 24)] + [gemme(0.035, x, 0.835, 0.10 - 0.45 * k, "#FFFFFF", 0.9) for k, x in enumerate((0.3, -0.1, -0.4))]


# --- objets de collection -------------------------------------------------------------------------------------------------------------------------

def boule_ile():
    """L'ile entiere, sous la neige, dans une boule de verre."""
    ms = [La([(0, 0), (0.235, 0), (0.245, 0.03), (0.205, 0.075), (0.20, 0.13), (0.215, 0.155), (0, 0.155)], 0, 0, 0, 1, None, 34), La([(0.195, 0), (0.225, 0.01), (0.225, 0.03), (0.195, 0.04)], 0, 0.125, 0, 0, OR, 34), La([(0, 0), (0.185, 0), (0.16, 0.035), (0, 0.06)], 0, 0.155, 0, 0, WHITE, 28), St(0.030, 0, 0.085, 0.212, 0, OR2, 0.010)]
    ms += [B(0.085, 0.060, 0.070, -0.045, 0.205, 0.02, 0, H("#FFF1D6"), r=0.006), La([(0, 0), (0.075, 0), (0.045, 0.055), (0, 0.085)], -0.045, 0.262, 0.02, 0, H("#E8566A"), 16), lue(B(0.018, 0.022, 0.006, -0.030, 0.222, 0.056, 0, H("#FFE7A6"), r=0.0), 0.9), B(0.020, 0.036, 0.006, -0.058, 0.206, 0.056, 0, BOIS_F, r=0.0)]
    for x, z, s in ((0.075, -0.02, 1.0), (0.045, 0.085, 0.72), (-0.115, -0.045, 0.8), (0.01, -0.095, 0.9)): ms += [Cy(0.008 * s, 0.010 * s, 0.03 * s, x, 0.195, z, 0, BOIS_F, 7)] + [La([(0, 0), (r * s, 0), (0, h * s)], x, 0.195 + (0.022 + 0.034 * k) * s, z, 0, H("#4F9A6A") if k < 2 else WHITE, 12) for k, (r, h) in enumerate(((0.042, 0.06), (0.032, 0.055), (0.020, 0.045)))]
    return ms


def oeuf_dragon():
    """Il est tiede. Personne ne sait ce qu'il attend."""
    ms = [La([(0, 0), (0.20, 0), (0.24, 0.05), (0.22, 0.13), (0.17, 0.10), (0, 0.08)], 0, 0, 0, 0, OR, 28)] + [Tu([(cos(a) * 0.20, 0.06, sin(a) * 0.20), (cos(a + 0.25) * 0.26, 0.15, sin(a + 0.25) * 0.26), (cos(a + 0.4) * 0.22, 0.24, sin(a + 0.4) * 0.22)], [0.030, 0.022, 0.006], 0, OR, 8) for a in np.arange(5) * 2 * PI / 5]
    ms += [La([(0, 0), (0.115, 0.03), (0.175, 0.13), (0.180, 0.22), (0.145, 0.34), (0.08, 0.42), (0, 0.45)], 0, 0.085, 0, 1, None, 34)]
    for r in range(7):
        y = 0.16 + 0.047 * r; R = np.interp(y - 0.085, [0.03, 0.13, 0.22, 0.34, 0.42, 0.45], [0.115, 0.175, 0.180, 0.145, 0.08, 0.0]); n = max(5, int(R * 70)); tilt = np.interp(y - 0.085, [0.03, 0.18, 0.45], [-32, 0, 62])
        for k in range(n): a = 2 * PI * (k + 0.5 * (r % 2)) / n; ms.append(lue(La([(0, 0), (0.030, 0.0), (0.020, 0.010), (0, 0.014)], 0, 0, 0, 2 if (r + k) % 3 else 3, None, 6, M=T(sin(a) * R, y, cos(a) * R) @ Ry(np.degrees(a)) @ Rx(90 - tilt)), 0.55 if (r + k) % 3 == 0 else 0.0))
    return ms


TROIS = lambda *l: [list(x) for x in l]
#  id: (forme, nom, genre, categorie, lieu, couleurs, description, champs en plus)
MEUBLES = {
    "canape_coquille": (canape_coquille, "Canapé coquillage", "m", "assise", "partout", TROIS(("#F7B7C6", "#FFE3DC", "#8FD0E8"), ("#8FD0E8", "#E3F5FB", "#F7B7C6"), ("#C9B2F2", "#F0E6FC", "#FFD98A"), ("#FFF1E0", "#F7D9B4", "#F0805E")), "On s'y assoit comme une perle. On en ressort un peu plus précieux.", dict(assise=[[-0.36, 0.05, 0, 0.068], [0.36, 0.05, 0, 0.068]])),
    "table_rosace": (table_rosace, "Table en rosace", "f", "table", "partout", TROIS(("#C73E6B", "#F6C9A0", "#5B4A9A"), ("#3E8E7E", "#F6E3A0", "#C8703C"), ("#5B7BE0", "#F7E9D0", "#E9B44C")), "Douze pétales de bois, posés à la main. Interdiction d'y couper le pain.", dict(rond=True, surface=0.51)),
    "chaise_papillon": (chaise_papillon, "Chaise papillon", "f", "assise", "partout", TROIS(("#F7A24B", "#FFD98A", "#5B4A9A"), ("#6FB4EE", "#BFE3F7", "#FFFFFF"), ("#F58FD0", "#FAD0EC", "#C73E6B"), ("#7CC069", "#CFEBB0", "#FFD45E")), "Deux ailes dans le dos. Tiens-toi droit, elle te regarde.", dict(assise=[[0, 0.05, 0, 0.198]])),
    "etagere_lune": (etagere_lune, "Étagère croissant de lune", "f", "rangement", "partout", TROIS(("#FFE9B0", "#C08A5E", "#8F7EE6"), ("#CFC6F2", "#8A6FD0", "#FFD45E"), ("#BFE3F7", "#5B7BE0", "#F58FA8")), "Trois planches dans un quartier de lune. Le reste de la lune est ailleurs.", dict()),
    "jardiniere_cygne": (jardiniere_cygne, "Jardinière cygne", "f", "nature", "dehors", TROIS(("#F58FA8", "#FFF4EC", "#C9A2F5"), ("#FFD45E", "#FF9F7A", "#FFF4EC"), ("#8FB6F5", "#C9B2F2", "#FFFFFF")), "Il ne vole pas, il ne nage pas : il jardine.", dict(boite=[0.72, 0.42])),
    "lampe_meduse": (lampe_meduse, "Lampe méduse", "f", "lumiere", "partout", TROIS(("#F7A8E0", "#9FE0FF", "#C9B2F2"), ("#7FD8F0", "#F7C6E8", "#9FF0D0"), ("#B9A2FF", "#FFD0F0", "#7FD8F0"), ("#9FF0C0", "#E8FFD0", "#7FD8F0")), "Elle ne pique pas. Elle éclaire, et elle danse un peu quand on ne regarde pas.", dict(rond=True, rayon=0.30, lum=[0.10, 1.05, 0, 1.5, 4.6, "#d8c8ff"], neon=0.7, magie=[["bulles", 0.10, 0.55, 0, 0.55, "#bfeaff", "#f7c6ff", 10]])),
    "vitrail_colibri": (vitrail_colibri, "Vitrail au colibri", "m", "mur", "mur", TROIS(("#FFC97A", "#F7A24B", "#F0567A"), ("#9FD8F5", "#5FA8E8", "#F58FD0"), ("#D9C2F7", "#A88BE8", "#FFD45E")), "Le soleil y passe toute la journée. La nuit, il en reste.", dict(lum=[0, 0.47, 0.25, 0.7, 3.0, "#ffd9a0"], neon=0.75)),
    "plante_cristal": (plante_cristal, "Plante de cristal", "f", "nature", "partout", TROIS(("#7FE0F0", "#5B4A9A", "#C9F5FF"), ("#F7A8E0", "#3E6F8E", "#FFE0F5"), ("#9FF0B0", "#8A5A9A", "#F0FFD0")), "Elle ne boit que la lumière. Ses feuilles tintent quand on passe.", dict(rond=True, rayon=0.24, lum=[0, 0.55, 0, 0.8, 2.8, "#c8f5ff"], neon=0.6, magie=[["etincelles", 0, 0.55, 0, 0.42, "#ffffff", "#bff5ff", 9]])),
    "lit_carrosse": (lit_carrosse, "Lit carrosse", "m", "lit", "partout", TROIS(("#F0954B", "#FFC27A", "#FFF4EC"), ("#F58FB4", "#FFD0DE", "#FFF4EC"), ("#6F86F0", "#B9C6FA", "#FFF4EC"), ("#8A6FD0", "#D0C2F5", "#FFF4EC")), "À minuit, il redevient un lit. C'est déjà un lit. Tout va bien.", dict(action="lit", lit=0.57, lum=[0, 1.05, 0.05, 0.8, 3.0, "#ffe0a0"])),
    "bocal_galaxie": (bocal_galaxie, "Bocal à galaxie", "m", "lumiere", "partout", TROIS(("#B9A2FF", "#FFFFFF", "#FFE08A"), ("#7FD8F0", "#FFFFFF", "#F7A8E0"), ("#F7A8C4", "#FFFFFF", "#9FE0FF")), "Une vraie galaxie, format salon. À remuer une fois par an, pas plus.", dict(rond=True, rayon=0.26, petit=True, lum=[0, 0.45, 0, 1.1, 3.4, "#c0b0ff"], neon=1.0, tourne=["coeur_galaxie", 0, 0.445, 0, "y", 0.7], magie=[["orbite", 0, 0.45, 0, 0.215, "#ffffff", "#ffd8ff", 12], ["bocal", 0, 0.45, 0, 0.285, "#8f7ee6", "#4fc3e8", 1]])),
    "cheminee_dragon": (cheminee_dragon, "Cheminée au dragon", "f", "lumiere", "partout", TROIS(("#4E9A7E", "#BFE0A0", "#E9B44C"), ("#C0485E", "#F7B78A", "#FFE08A"), ("#5B7BE0", "#BFD6FA", "#E9B44C"), ("#7A55B8", "#DCC2F7", "#FFE08A")), "Un dragon endormi garde le feu. C'est lui qui l'allume, quand il éternue.", dict(lum=[0, 0.42, 0.35, 1.9, 5.4, "#ffb060"], jour=0.8, flamme=[0, 0.12, 0.05, 0.62], son="feu", magie=[["braises", 0, 0.30, 0.12, 0.42, "#ffc24a", "#ff6a3a", 12]])),
    "arbre_lanternes": (arbre_lanternes, "Arbre aux lanternes", "m", "nature", "dehors", TROIS(("#7CC069", "#A8D67E", "#FFFFFF"), ("#F7A8C4", "#FFD0DE", "#FFFFFF"), ("#F0954B", "#FFC27A", "#FFFFFF"), ("#6FA8D8", "#B4DCF2", "#FFFFFF")), "Ses fruits s'allument le soir. On ne les mange pas, on les remercie.", dict(rond=True, rayon=0.34, lum=[0, 1.35, 0, 2.2, 7.0, "#ffd08a"], neon=0.9, magie=[["lucioles", 0, 1.25, 0, 1.25, "#ffe9a0", "#c8ffb0", 16]])),
    "automate_lune": (automate_lune, "Automate de la lune", "m", "deco", "partout", TROIS(("#2F3A7E", "#FFFFFF", "#FFE08A"), ("#7E2F4E", "#FFFFFF", "#FFE08A"), ("#2F6A5E", "#FFFFFF", "#FFE08A")), "La lune, le soleil et trois planètes tournent sans jamais se cogner. On le remonte une fois par siècle.", dict(rond=True, rayon=0.34, tourne=["ronde_lune", 0, 0.83, 0, "y", 0.55], magie=[["etincelles", 0, 0.90, 0, 0.40, "#fff0c0", "#ffd45e", 7]])),
    "fontaine_etoiles": (fontaine_etoiles, "Fontaine des étoiles", "f", "nature", "dehors", TROIS(("#7FD8FF", "#D8F5FF", "#F7A8E0"), ("#C9A2FF", "#F0E0FF", "#FFD45E"), ("#FFD87A", "#FFF4C8", "#F58FA8"), ("#8FF0C0", "#E0FFE8", "#9FD8FF")), "Il n'y coule pas de l'eau, mais de la lumière. La nuit, on la voit depuis la plage.", dict(rond=True, rayon=1.06, action="boire", son="riviere", lum=[0, 1.25, 0, 3.0, 9.0, "#cfeaff"], neon=1.0, magie=[["gerbe", 0, 1.02, 0, 0.95, "#ffffff", "#ffe08a", 26], ["etincelles", 0, 0.55, 0, 1.05, "#ffffff", "#bfeaff", 18], ["halo", 0, 1.54, 0, 0.85, "#fff0b0", "#ffd45e", 1]])),
    "piano_aurore": (piano_aurore, "Piano de l'aurore", "m", "deco", "partout", TROIS(("#BFE6FF", "#F7D0F5", "#C73E6B"), ("#FFD8E6", "#FFF0C0", "#5B4A9A"), ("#D0C6FF", "#C0F5E8", "#F0805E"), ("#3A3C86", "#8A6FD0", "#FFD45E")), "Un piano de cristal : chaque touche a sa couleur, chaque couleur a sa note. Quand il joue, elles s'envolent.", dict(action="musique", lum=[0, 1.15, 0, 1.6, 5.0, "#e8d8ff"], neon=0.85, magie=[["notes", 0.0, 1.05, 0.10, 0.80, "#ffd45e", "#8fd8ff", 9], ["aurore", 0, 0.95, -0.20, 0.95, "#7fe8c8", "#c08cff", 1]])),
    "boule_ile": (boule_ile, "Boule à neige « Mon île »", "f", "deco", "partout", TROIS(("#5B4A9A", "#FFFFFF", "#FFE08A"), ("#C73E6B", "#FFFFFF", "#FFE08A"), ("#2F7F7A", "#FFFFFF", "#FFE08A")), "Toute ton île, sous la neige. Si tu regardes bien, tu te fais coucou.", dict(rond=True, rayon=0.25, petit=True, neon=0.8, magie=[["neige", 0, 0.34, 0, 0.17, "#ffffff", "#e8f5ff", 16], ["bocal", 0, 0.32, 0, 0.205, "#dff2ff", "#ffffff", 1]])),
    "oeuf_dragon": (oeuf_dragon, "Œuf de dragon", "m", "deco", "partout", TROIS(("#7A2F4E", "#C0485E", "#FF9F4A"), ("#2F4E7A", "#4F7FC0", "#7FE8FF"), ("#3A6A3E", "#6CB06A", "#E8FF8A"), ("#4E2F7A", "#8A5FC8", "#FF9FF0")), "Il est tiède. Personne ne sait ce qu'il attend. Toi peut-être ?", dict(rond=True, rayon=0.24, petit=True, lum=[0, 0.35, 0, 0.6, 2.2, "#ffc08a"], neon=0.9, magie=[["braises", 0, 0.20, 0, 0.30, "#ffd08a", "#ff8a5a", 7]])),
}
PIECES = {"coeur_galaxie": coeur_galaxie, "ronde_lune": ronde_lune}


def main(only=()):
    modeles = "fiches" not in only; D = os.path.join(ROOT, "data"); meubles = json.load(open(os.path.join(D, "meubles.json"))); F, pose = meubles["objets"], {}
    for k, (fn, nom, gen, cat, lieu, var, desc, ex) in MEUBLES.items():
        d = dict(nom=nom, genre=gen, cat=cat, lieu=lieu, style="", glb="galerie")
        if modeles: semer_(k); m = mfinish(fn()); pose[k] = m; d["taille"], d["h"] = measure(m)
        else: d["taille"], d["h"] = F[k]["taille"], F[k]["h"]
        d.update(prix=0, niv=1, recette={}, desc=desc, var=var, exclu=True, galerie=True); d.update(ex); F[k] = d
    if modeles:
        for k, fn in PIECES.items(): pose[k] = mfinish(fn())
        print("meubles_galerie", save_static(os.path.join(ROOT, "assets/models/meubles_galerie.glb"), pose))
    J_.ecrire(os.path.join(D, "meubles.json"), meubles); print(len(MEUBLES), "meubles de la galerie", {k: (F[k]["taille"], F[k]["h"]) for k in MEUBLES})


if __name__ == "__main__":
    main(sys.argv[1:])
